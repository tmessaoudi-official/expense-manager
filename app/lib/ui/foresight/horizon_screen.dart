import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/foresight/flow_tile.dart';
import 'package:expense_manager/ui/foresight/horizon_chart.dart';
import 'package:expense_manager/ui/foresight/horizon_words.dart';
import 'package:expense_manager/ui/foresight/shortfall_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/month/month_bars.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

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
        title: PageTitle(texts.horizonTitle(context.currencyName(currency))),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : ahead == null
            ? const SizedBox.shrink()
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
  static String _expected(BuildContext context, HorizonDay of) {
    final amount = context.money(of.expected);
    return of.low == of.high
        ? context.texts.horizonExpected(amount)
        : context.texts.horizonExpectedBetween(
            amount,
            context.money(of.low),
            context.money(of.high),
          );
  }

  /// The day that was touched. Null shows all those on which money moves.
  Day? _touched;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final horizon = widget.ahead.horizon;
    final reserve = widget.ahead.safe.buffer;
    final today = horizon.days.first.day;
    // Midnight may have passed over the day that was touched.
    final chosen = switch (_touched) {
      final day? when day >= today => day,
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
            context.horizonLow(
              horizon,
              ref.watch(seriesProvider).value ?? const [],
              ref.watch(accountsProvider).value ?? const [],
            ),
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 4),
        _Padded(child: _State(widget.ahead)),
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
                    _Key(texts.horizonTypical, _Mark.range),
                  if (!reserve.isZero)
                    _Key(
                      '${texts.safeReserve} · ${context.money(reserve)}',
                      _Mark.reserve,
                    ),
                  if (horizon.flows.any(
                    (one) => one.kind == FlowKind.otherIncome,
                  ))
                    _Key(texts.horizonOther, _Mark.other),
                ],
              ),
              const SizedBox(height: 8),
              Text(context.horizonWeek(horizon.week)),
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
        if (days.isEmpty) _Padded(child: Text(texts.horizonNothing)),
        for (final day in days) ...[
          FlowsTitle(
            context.shortDay(day, today: today),
            under: _expected(context, horizon.days[day.daysSince(today)]),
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
class _State extends StatelessWidget {
  const new(this.ahead);

  final PocketAhead ahead;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final horizon = ahead.horizon;
    final lowest = horizon.lowPoint.expected;
    final buffer = ahead.safe.buffer;
    if (horizon.state == .shortfall) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShortfallWarning(texts.horizonShort(context.money(-lowest))),
          const SizedBox(height: 8),
          ShortfallButton(lowest.currency),
        ],
      );
    }
    final (icon, text) = switch (horizon.state) {
      .atRisk => (
        Icons.warning_amber,
        lowest < buffer
            ? texts.horizonUnderReserve(context.money(buffer))
            : texts.horizonDearWeek,
      ),
      .clear || .shortfall => (Icons.check, texts.horizonClear),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: MediaQuery.textScalerOf(context).scale(20)),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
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
    final lowest = context.horizonLow(
      horizon,
      ref.watch(seriesProvider).value ?? const [],
      ref.watch(accountsProvider).value ?? const [],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          button: true,
          onTapHint: context.texts.horizonSee,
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

enum _Mark { range, reserve, other }

/// What a mark of the chart stands for.
class _Key extends StatelessWidget {
  const new(this.text, this.mark);

  final String text;
  final _Mark mark;

  @override
  Widget build(BuildContext context) {
    final grey = Theme.of(context).colorScheme.onSurfaceVariant;
    Widget dash(double width, double height) => SizedBox(
      width: width,
      height: height,
      child: ColoredBox(color: grey),
    );
    return ExcludeSemantics(
      excluding: mark == _Mark.range,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 12,
            child: switch (mark) {
              .range => DecoratedBox(
                decoration: BoxDecoration(
                  color: barColour(context, isIn: true).withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              .reserve => Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [dash(6, 1.5), dash(6, 1.5)],
              ),
              .other => Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [dash(1.5, 3), dash(1.5, 3)],
              ),
            },
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(text)),
        ],
      ),
    );
  }
}
