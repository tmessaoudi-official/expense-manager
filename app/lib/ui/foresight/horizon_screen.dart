import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/foresight/afford_screen.dart';
import 'package:expense_manager/ui/foresight/chart_key.dart';
import 'package:expense_manager/ui/foresight/flow_tile.dart';
import 'package:expense_manager/ui/foresight/horizon_chart.dart';
import 'package:expense_manager/ui/foresight/horizon_words.dart';
import 'package:expense_manager/ui/foresight/shortfall_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The 45 days ahead of a pocket: the line, its lowest point in words, and what
/// is due on each day (`FOR-002`, `FOR-003`).
class HorizonScreen extends ConsumerWidget {
  const new(this.currency, {super.key});

  final Currency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(aheadProvider);
    final ahead = read.value
        ?.where((one) => one.safe.balance.currency.code == currency.code)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(
          texts.horizonTitle(context.currencyName(currency), Horizon.daysShown),
        ),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : !read.hasValue
            ? const SizedBox.shrink()
            : ahead == null
            ? Message(sentence: texts.pocketGone)
            : _Days(ahead),
      ),
    );
  }
}

class _Days extends ConsumerStatefulWidget {
  const new(this.ahead);

  final PocketAhead ahead;

  @override
  ConsumerState<_Days> createState() => _DaysState();
}

class _DaysState extends ConsumerState<_Days> {
  /// The day that was touched. Null shows all those on which money moves.
  Day? _touched;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final horizon = widget.ahead.horizon;
    final reserve = widget.ahead.safe.buffer;
    final today = horizon.days.first.day;
    // The day that was touched may be outside by now: midnight passed, or the
    // clock was set back.
    final chosen = switch (_touched) {
      final day?
          when day >= today && day.daysSince(today) < horizon.days.length =>
        day,
      _ => null,
    };
    // What is late is still to be paid, today at the earliest.
    Day dayOf(PocketFlow flow) => flow.day < today ? today : flow.day;
    final days = chosen == null
        ? {for (final one in horizon.flows) dayOf(one)}
        : {chosen};
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
      children: [
        _Padded(
          child: Text(
            context.horizonLow(ref, horizon),
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 4),
        _Padded(child: HorizonEnough(widget.ahead)),
        const SizedBox(height: 16),
        _Padded(
          child: HorizonChart.large(
            horizon,
            reserve: reserve,
            chosen: chosen,
            onDay: (day) => setState(() => _touched = day),
          ),
        ),
        const SizedBox(height: 8),
        _Padded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  if (horizon.week is UsualWeek)
                    ChartKey(texts.horizonTypical, ChartMark.range),
                  if (!reserve.isZero)
                    ChartKey(
                      '${texts.safeReserve} · ${context.money(reserve)}',
                      ChartMark.reserve,
                    ),
                  if (horizon.flows.any(
                    (one) => one.kind == FlowKind.otherIncome,
                  ))
                    ChartKey(texts.horizonOther, ChartMark.other),
                ],
              ),
              const SizedBox(height: 8),
              Text(context.horizonWeek(horizon.week)),
              if (!horizon.week.occasional.isZero)
                Text(
                  texts.monthLeftOut(context.money(horizon.week.occasional)),
                ),
            ],
          ),
        ),
        if (chosen == null)
          _Padded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ExcludeSemantics(child: Text(texts.horizonTouch)),
            ),
          )
        else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: TextButton(
                onPressed: () => setState(() => _touched = null),
                child: Text(texts.horizonAllDays),
              ),
            ),
          ),
        if (chosen == null) AffordTile(widget.ahead.balance.currency),
        if (days.isEmpty)
          _Padded(child: Text(texts.horizonNothing(Horizon.daysShown))),
        for (final day in days) ...[
          FlowsTitle(
            context.shortDay(day, today: today),
            under: context.horizonExpected(horizon.days[day.daysSince(today)]),
          ),
          if (!horizon.flows.any((one) => dayOf(one) == day))
            _Padded(child: Text(texts.horizonNothingThen)),
          for (final one in horizon.flows)
            if (dayOf(one) == day)
              FlowTile(one, today: today, isUnderItsDay: true),
        ],
      ],
    );
  }
}

/// Whether there is enough, in words and with a picture.
class HorizonEnough extends StatelessWidget {
  const new(this.ahead, {this.isTried = false, super.key});

  final PocketAhead ahead;

  /// It holds a purchase that is only tried: no other page knows of it.
  final bool isTried;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final horizon = ahead.horizon;
    final lowest = horizon.lowPoint.expected;
    final buffer = ahead.safe.buffer;
    final unknown = ahead.withoutRate.isEmpty
        ? null
        : Text(texts.safeUnknown(ahead.withoutRate.length));
    if (horizon.state == .shortfall) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShortfallWarning(
            // The page of the 45 days has just named the day.
            isTried
                ? texts.shortfallMissing(
                    context.money(-lowest),
                    context.horizonDay(horizon, horizon.lowPoint.day),
                  )
                : texts.horizonShort(context.money(-lowest)),
          ),
          ?unknown,
          if (!isTried) ...[
            const SizedBox(height: 8),
            ShortfallButton(lowest.currency),
          ],
        ],
      );
    }
    final safe = ahead.safe;
    final (icon, text) = switch (horizon.state) {
      // The usual amounts suffice, and the worst of them do not.
      _ when safe.state == .short && !safe.missing.isZero => (
        Icons.warning_amber,
        texts.affordMayLack(
          context.money(safe.missing),
          context.dayInside(safe.lastDay, today: safe.today),
        ),
      ),
      .atRisk when lowest < buffer => (
        Icons.warning_amber,
        texts.horizonUnderReserve(context.money(buffer)),
      ),
      _ when safe.state == .short => (
        Icons.warning_amber,
        texts.affordMayReserve(
          context.money(buffer),
          context.dayInside(safe.lastDay, today: safe.today),
        ),
      ),
      .atRisk => (
        Icons.warning_amber,
        ahead.withoutRate.isEmpty
            ? texts.horizonDearWeek
            : texts.horizonDearWeekKnown,
      ),
      .clear || .shortfall => (
        Icons.check,
        ahead.withoutRate.isEmpty
            ? texts.horizonClear
            : texts.horizonClearKnown,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: MediaQuery.textScalerOf(context).scale(20)),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ],
        ),
        ?unknown,
      ],
    );
  }
}

/// On the first page: the line and its lowest point. A touch opens the page.
class HorizonGlance extends ConsumerWidget {
  const new(this.horizon, {super.key});

  final Horizon horizon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isShort = horizon.state == .shortfall;
    final currency = horizon.lowPoint.expected.currency;
    final lowest = context.horizonLow(ref, horizon);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          button: true,
          onTapHint: context.texts.horizonSee(Horizon.daysShown),
          child: InkWell(
            onTap: () => openPage(context, HorizonScreen(currency)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HorizonChart(horizon),
                  const SizedBox(height: 8),
                  if (isShort) ShortfallWarning(lowest) else Text(lowest),
                ],
              ),
            ),
          ),
        ),
        if (isShort)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: ShortfallButton(currency),
          ),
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
