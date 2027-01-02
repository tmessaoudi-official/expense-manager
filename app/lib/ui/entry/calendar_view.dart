import 'dart:async';

import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/months.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/entry/month_grid.dart';
import 'package:expense_manager/ui/foresight/flow_tile.dart';
import 'package:expense_manager/ui/foresight/horizon_words.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/month/month_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A month day by day, then its figures and its entries, or those of the day
/// that was touched (`FOR-008`).
class CalendarView extends ConsumerStatefulWidget {
  const new({required this.above, super.key});

  /// Over the month, and gone with it when the page is moved.
  final Widget above;

  @override
  ConsumerState<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends ConsumerState<CalendarView> {
  /// Null for the month that runs, whichever it is.
  Month? _month;

  /// Null shows the whole month.
  Day? _day;

  /// The code of the currency that was asked for.
  String? _currency;

  void _show(Month month, Month running) => setState(() {
    _month = month == running ? null : month;
    _day = null;
  });

  /// The one asked for, or the user's own, or the first that has a figure.
  Currency? _shown(Set<String> codes) {
    final own = ref.watch(ownerProvider).value?.homeCurrency;
    final code = codes.contains(_currency)
        ? _currency
        : codes.isEmpty || codes.contains(own?.code)
        ? own?.code
        : (codes.toList()..sort()).first;
    return code == null ? null : Currency.of(code);
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final running = Month.of(today);
    final lastPlanned = MonthDays.lastPlanned(today);
    // The clock can be set back: a month that is out of reach is left.
    final month = switch (_month) {
      final chosen? when chosen.first <= lastPlanned => chosen,
      _ => running,
    };
    final chosen = switch (_day) {
      final day? when Month.of(day) == month => day,
      _ => null,
    };
    final read = ref.watch(monthDaysProvider(month));
    final days = read.value;
    final codes = days?.currencies ?? const <String>{};
    final currency = _shown(codes);
    final own = ref.watch(ownerProvider).value?.homeCurrency.code;
    final picker = MonthPicker(
      month,
      onPrevious: () => _show(month.previous, running),
      onNext: month.next.first <= lastPlanned
          ? () => _show(month.next, running)
          : null,
    );
    if (read.hasError) {
      // The list and the other months may be readable.
      return ListView(
        children: [
          widget.above,
          picker,
          Message(sentence: texts.notRead),
        ],
      );
    }
    return EntryListView(
      showsTotals: false,
      filter: EntryFilter(
        from: chosen ?? month.first,
        to: chosen ?? month.last,
      ),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.above,
          picker,
          if (codes.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Chips(
                children: [
                  for (final code in [
                    if (codes.contains(own)) own!,
                    ...codes.where((one) => one != own).toList()..sort(),
                  ])
                    ChoiceChip(
                      label: ChipText(context.currencyName(Currency.of(code))),
                      showCheckmark: false,
                      selected: code == currency?.code,
                      onSelected: (_) => setState(() => _currency = code),
                    ),
                ],
              ),
            ),
          MonthGrid(
            month,
            days: days,
            currency: currency,
            today: today,
            chosen: chosen,
            onDay: (day) => setState(() => _day = day == chosen ? null : day),
          ),
          if (month.last > lastPlanned)
            _Padded(
              child: Text(
                texts.calendarUntil(
                  context.dayInside(lastPlanned, today: today),
                ),
              ),
            ),
          if (days != null && currency != null)
            if (chosen == null)
              _Figures(month, days: days, currency: currency, today: today)
            else
              _Planned(chosen, days: days, currency: currency, today: today),
          if (chosen != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(texts.calendarAdd),
                  onPressed: () => unawaited(addEntryOn(context, chosen)),
                ),
              ),
            ),
        ],
      ),
      // Of what is to come, what is planned was told already.
      whenNoneFound: (chosen ?? month.first) > today
          ? days != null && days.isEmpty && chosen == null
                ? _Padded(
                    child: Text(
                      // Its end may be too far to be known.
                      month.last > lastPlanned
                          ? texts.calendarNothingUntil(
                              context.dayInside(lastPlanned, today: today),
                            )
                          : texts.calendarNothingAhead(
                              context.monthInside(month),
                            ),
                    ),
                  )
                : const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  chosen != null
                      ? texts.calendarNoneThen
                      : (month < running
                            ? texts.monthEmpty
                            : texts.monthEmptySoFar)(
                          context.monthInside(month),
                        ),
                ),
              ),
            ),
    );
  }
}

/// What the days until today come to, and what is still to come.
class _Figures extends StatelessWidget {
  const new(
    this.month, {
    required this.days,
    required this.currency,
    required this.today,
  });

  final Month month;
  final MonthDays days;
  final Currency currency;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    Money sum(
      Money Function(MonthDay) of, {
      required bool Function(Day) where,
    }) => Money.sum([
      for (var day = month.first; day <= month.last; day = day.addDays(1))
        if (where(day)) of(days.on(day, currency)),
    ], currency);
    bool isPast(Day day) => day <= today;
    bool isLater(Day day) => day > today;
    final toPay = sum((day) => day.plannedOut, where: (_) => true);
    final toCome = sum((day) => day.plannedIn, where: (_) => true);
    final laterOut = sum((day) => day.moneyOut, where: isLater);
    final laterIn = sum((day) => day.moneyIn, where: isLater);
    final (:unknown, :unplanned, :estimated) = days.doubtsOf(currency);
    final doubts = [
      if (unknown > 0) texts.holdsUnconverted(unknown),
      if (unplanned > 0) texts.calendarWithoutRate(unplanned),
      if (estimated > 0) texts.holdsEstimates(estimated),
    ];
    return Column(
      children: [
        if (month.first <= today) ...[
          LedgerTile(
            title: texts.moneyIn,
            money: sum((day) => day.moneyIn, where: isPast),
            onTap: null,
          ),
          LedgerTile(
            title: texts.moneyOut,
            money: sum((day) => day.moneyOut, where: isPast),
            onTap: null,
          ),
        ],
        if (!laterIn.isZero)
          LedgerTile(title: texts.calendarLaterIn, money: laterIn, onTap: null),
        if (!laterOut.isZero)
          LedgerTile(
            title: texts.calendarLaterOut,
            money: laterOut,
            onTap: null,
          ),
        if (!toCome.isZero)
          LedgerTile(title: texts.calendarToCome, money: toCome, onTap: null),
        if (!toPay.isZero)
          LedgerTile(title: texts.calendarToPay, money: toPay, onTap: null),
        for (final one in doubts)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Padded(child: Text(one)),
          ),
      ],
    );
  }
}

/// What is expected on a day, and what its evening may leave.
class _Planned extends ConsumerWidget {
  const new(
    this.day, {
    required this.days,
    required this.currency,
    required this.today,
  });

  final Day day;
  final MonthDays days;
  final Currency currency;
  final Day today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (day < today) return const SizedBox.shrink();
    final texts = context.texts;
    final flows = days.plannedOn(day);
    final evening = ref
        .watch(aheadProvider)
        .value
        ?.where((one) => one.safe.balance.currency.code == currency.code)
        .firstOrNull
        ?.horizon
        .days
        .where((one) => one.day == day)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FlowsTitle(
          texts.calendarPlanned(context.shortDayAndDate(day, today: today)),
          under: evening == null ? null : context.horizonExpected(evening),
        ),
        if (flows.isEmpty)
          _Padded(
            child: Text(
              day > MonthDays.lastPlanned(today)
                  ? texts.calendarNotKnown
                  : texts.horizonNothingThen,
            ),
          ),
        for (final one in flows)
          FlowTile(one, today: today, isUnderItsDay: true),
      ],
    );
  }
}

class _Padded extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: child,
  );
}
