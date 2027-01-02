import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/hijri.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/reminders/reminders_screen.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What is due, week by week, then all that comes back (`SCR-014`). [above]
/// is what the page shows before.
class UpcomingView extends ConsumerStatefulWidget {
  const new({this.above = const [], super.key});

  final List<Widget> above;

  @override
  ConsumerState<UpcomingView> createState() => _UpcomingViewState();
}

class _UpcomingViewState extends ConsumerState<UpcomingView> {
  /// How many weeks are shown after this one, at first and at most.
  static const _few = 3;
  static const int _all = daysAhead ~/ 7;

  int _weeks = _few;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final read = ref.watch(seriesProvider);
    final all = read.value;
    if (all == null || all.isEmpty) {
      return Column(
        children: [
          ...widget.above,
          Expanded(
            child: read.hasError
                ? Message(sentence: texts.notRead)
                : all == null
                ? const SizedBox.shrink()
                : Message(
                    sentence: texts.planEmpty,
                    actions: [
                      FilledButton(
                        onPressed: () => openSeriesForm(context),
                        child: Text(texts.seriesAdd),
                      ),
                    ],
                  ),
          ),
        ],
      );
    }
    final today = ref.watch(todayProvider);
    final weekStart = ref.watch(firstWeekdayProvider);
    List<ComingWeek> next(int weeks) =>
        weeksOf(all, today: today, weeks: weeks, weekStart: weekStart);
    final weeks = next(_weeks);
    final hasMore = _weeks == _few && next(_all).length > weeks.length;
    bool isOver(Followed of) => of.next == null;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        ...widget.above,
        if (!(ref.watch(remindersAllowedProvider).value?.toShow ?? true) &&
            (ref.watch(comingRemindersProvider).value ?? const []).isNotEmpty)
          LedgerTile(
            leading: const Icon(Icons.notifications_off_outlined),
            title: texts.remindersRefused,
            onTap: () => openPage(context, const RemindersScreen()),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(header: true, child: Headline(texts.seriesUpcoming)),
              TextButton.icon(
                icon: const Icon(Icons.add),
                label: Text(texts.seriesAdd),
                onPressed: () => openSeriesForm(context),
              ),
            ],
          ),
        ),
        if (weeks.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(texts.seriesNothingDue),
          ),
        for (final week in weeks) ...[
          _WeekTitle(week, today: today),
          for (final coming in week.rows)
            ComingTile(coming, today: today, key: ValueKey(keyOf(coming))),
        ],
        if (hasMore)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton.icon(
                icon: const Icon(Icons.expand_more),
                label: Text(texts.seriesMoreWeeks),
                onPressed: () => setState(() => _weeks = _all),
              ),
            ),
          ),
        for (final kind in SeriesKind.values)
          if ([
                for (final of in all)
                  if (of.facts.kind == kind && !isOver(of)) of,
              ]
              case final rows when rows.isNotEmpty) ...[
            _ListTitle(switch (kind) {
              .bill => texts.seriesBills,
              .subscription => texts.seriesSubscriptions,
              .income => texts.kindIncomes,
              .transfer => texts.kindTransfers,
            }),
            for (final of in rows) SeriesTile(of),
          ],
        if ([
              for (final of in all)
                if (isOver(of)) of,
            ]
            case final over when over.isNotEmpty) ...[
          _ListTitle(texts.seriesOver),
          for (final of in over) SeriesTile(of),
        ],
      ],
    );
  }
}

class _ListTitle extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

/// The name of a week, with what goes out and what comes in, each currency on
/// its own.
class _WeekTitle extends StatelessWidget {
  const new(this.week, {required this.today});

  final ComingWeek week;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final name = switch (week.start) {
      null => texts.seriesWaiting,
      final start when start <= today => texts.seriesThisWeek,
      final start when start <= today.addDays(7) => texts.seriesNextWeek,
      final start => texts.seriesWeekOf(context.dayInside(start, today: today)),
    };
    final (toPay, toGet) = (week.toPay, week.toGet);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: MergeSemantics(
        child: Semantics(
          header: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              if (toPay.isNotEmpty)
                Text(texts.seriesToPay(context.allOf(toPay))),
              if (toGet.isNotEmpty)
                Text(texts.seriesToGet(context.allOf(toGet))),
            ],
          ),
        ),
      ),
    );
  }
}

/// The same for a date as long as it is there.
String keyOf(Coming coming) => '${coming.of.id} ${coming.date.day}';

/// A date that is still to be paid: one swipe says that it was, the other one
/// that it will not be (`OBL-006` acceptance 1).
class ComingTile extends ConsumerWidget {
  const new(this.coming, {required this.today, super.key});

  final Coming coming;
  final Day today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final (:of, :date) = coming;
    final price = date.price;
    final isMove = of.facts.kind == SeriesKind.transfer;
    void pay() => payDate(context, ref, coming).ignore();
    void skip() => skipDate(context, ref, coming).ignore();
    return Dismissible(
      key: ValueKey(keyOf(coming)),
      background: _Swiped(
        icon: Icons.check,
        label: context.settleName(of),
        isStart: true,
      ),
      secondaryBackground: _Swiped(
        icon: Icons.redo,
        label: texts.seriesSkip,
        isStart: false,
      ),
      // The row leaves when the ledger says so: it can be refused, or ask for
      // a day first.
      confirmDismiss: (direction) async {
        direction == DismissDirection.startToEnd ? pay() : skip();
        return false;
      },
      child: Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(label: context.settleName(of)): pay,
          CustomSemanticsAction(label: texts.seriesSkip): skip,
        },
        child: LedgerTile(
          leading: pictureOfSeries(
            of,
            ref.watch(categoriesProvider).value ?? const [],
          ),
          title: context.seriesName(
            of,
            ref.watch(accountsProvider).value ?? const [],
          ),
          subtitle: [
            ?context.stateOf(of, date),
            if (hijriOf(context, ref, date.day) case final hijri?) ...[
              context.dayAndDate(date.day, today: today),
              hijri,
            ] else
              context.day(date.day, today: today),
            if (date.terms.isAmountVariable) texts.seriesVariableShort,
          ].join(' · '),
          money: of.isIncome || isMove ? price : -price,
          withSign: of.isIncome,
          moneyColour: of.isIncome
              ? LookColour.green.on(Theme.of(context).brightness)
              : null,
          onTap: () => openDate(context, ref, coming, withSeries: true),
        ),
      ),
    );
  }
}

class _Swiped extends StatelessWidget {
  const new({required this.icon, required this.label, required this.isStart});

  final IconData icon;
  final String label;
  final bool isStart;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (back, front) = isStart
        ? (colors.primaryContainer, colors.onPrimaryContainer)
        : (colors.secondaryContainer, colors.onSecondaryContainer);
    return ColoredBox(
      color: back,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          mainAxisAlignment: isStart
              ? MainAxisAlignment.start
              : MainAxisAlignment.end,
          children: [
            Icon(icon, color: front),
            const SizedBox(width: 8),
            Flexible(
              child: Text(label, style: TextStyle(color: front)),
            ),
          ],
        ),
      ),
    );
  }
}

/// One thing that comes back, with what matters of it.
class SeriesTile extends ConsumerWidget {
  const new(this.of, {super.key});

  final Followed of;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final of = this.of;
    final today = ref.watch(todayProvider);
    String said(Day day) => context.dayInside(day, today: today);
    final next = of.next;
    return LedgerTile(
      leading: pictureOfSeries(
        of,
        ref.watch(categoriesProvider).value ?? const [],
      ),
      title: context.seriesName(
        of,
        ref.watch(accountsProvider).value ?? const [],
      ),
      subtitle: [
        if (of.isAccountClosed)
          texts.seriesAccountClosed
        else if (of.endedOn case final day?)
          (of.isOver ? texts.seriesEnded : texts.seriesEnds)(said(day))
        else
          context.scheduleName(of.terms.recurrence),
        if (next != null) ...[
          texts.seriesNext(said(next.day)),
          if (of.isReminded) texts.seriesReminded,
          if (of.trialEnd case final day?) texts.seriesTrialUntil(said(day)),
          if (of.facts.plannedEndOn case final day?)
            texts.seriesPlanned(said(day))
          else if (of.cancelBefore case final day?)
            texts.seriesCancelBefore(said(day)),
        ],
      ].join(' · '),
      money: next?.price ?? of.terms.price,
      onTap: () => openPage(context, SeriesScreen(of.id)),
    );
  }
}
