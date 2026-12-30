import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/months.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/month/month_bars.dart';
import 'package:expense_manager/ui/month/month_entries_screen.dart';
import 'package:expense_manager/ui/month/year_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The result of a month in each currency, and the months before it
/// (`SCR-025`, `FOR-006`).
class MonthScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<MonthScreen> createState() => _MonthScreenState();
}

class _MonthScreenState extends ConsumerState<MonthScreen> {
  static const _months = 12;

  final _scroll = ScrollController();

  /// Null for the month that runs, whichever it is.
  Month? _chosen;

  /// Null until the switch of this screen is moved: it starts as the settings
  /// say, and changes this view only.
  bool? _isWithout;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show(Month month, Month running) {
    setState(() => _chosen = month == running ? null : month);
    // What was chosen is told at the top.
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final running = Month.of(ref.watch(todayProvider));
    final month = _chosen ?? running;
    // Twelve months until this one, or the twelve before: one step back never
    // reads them all again.
    final last = running.plus(
      -(running.monthsSince(month) ~/ _months) * _months,
    );
    final range = (first: last.plus(1 - _months), last: last);
    // The month by itself is there at once, before its neighbours.
    final own = ref.watch(monthsProvider((first: month, last: month)));
    final year = ref.watch(monthsProvider(range));
    final shown = own.value ?? year.value;
    final isWithout =
        _isWithout ?? ref.watch<bool>(leavesOccasionalOutProvider);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.monthTitle),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: own.hasError || year.hasError
            ? Message(sentence: texts.notRead)
            : ListView(
                controller: _scroll,
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _MonthPicker(
                    month,
                    onPrevious: () => _show(month.previous, running),
                    onNext: month < running
                        ? () => _show(month.next, running)
                        : null,
                  ),
                  if (shown != null)
                    ..._figures(
                      context,
                      shown,
                      month,
                      isOver: month < running,
                      isWithout: isWithout,
                    ),
                  if (year.value case final months?)
                    ..._year(
                      context,
                      months,
                      range,
                      month,
                      running,
                      isWithout: isWithout,
                    ),
                ],
              ),
      ),
    );
  }

  List<Widget> _figures(
    BuildContext context,
    Months months,
    Month month, {
    required bool isOver,
    required bool isWithout,
  }) {
    final texts = context.texts;
    final results = months.of(month);
    return [
      if (results.isEmpty)
        Padding(
          padding: const EdgeInsets.all(16),
          child: months.recorded.contains(month)
              ? Text(texts.monthOnlyMoves(context.monthInside(month)))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Headline(
                      (isOver ? texts.monthEmpty : texts.monthEmptySoFar)(
                        context.monthInside(month),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      // What was forgotten in a month belongs in that month.
                      onPressed: () =>
                          addEntry(context, day: isOver ? month.last : null),
                      child: Text(texts.transactionsEmptyAction),
                    ),
                  ],
                ),
        ),
      for (final result in results) ...[
        _Result(result, isOver: isOver, isWithoutOccasional: isWithout),
        if (!isOver) ?_estimate(result.currency),
      ],
      // Nothing yet this month, but it ends as well.
      if (!isOver)
        for (final currency in _currenciesAhead())
          if (!results.any((one) => one.currency.code == currency.code)) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FormTitle(context.currencyName(currency)),
            ),
            ?_estimate(currency),
          ],
    ];
  }

  /// What the end of the month and of the year may bring in [currency].
  Widget? _estimate(Currency currency) {
    final ahead = ref
        .watch(aheadProvider)
        .value
        ?.where((one) => one.safe.balance.currency.code == currency.code)
        .firstOrNull;
    final year = ref
        .watch(yearProvider)
        .value
        ?.where((one) => one.currency.code == currency.code)
        .firstOrNull;
    return ahead == null && year == null
        ? null
        : EstimateTiles(ahead: ahead, year: year);
  }

  List<Currency> _currenciesAhead() {
    final all = {
      for (final one in ref.watch(aheadProvider).value ?? const <PocketAhead>[])
        one.safe.balance.currency.code: one.safe.balance.currency,
      for (final one in ref.watch(yearProvider).value ?? const <YearAhead>[])
        one.currency.code: one.currency,
    };
    return [for (final code in all.keys.toList()..sort()) all[code]!];
  }

  List<Widget> _year(
    BuildContext context,
    Months months,
    MonthRange range,
    Month chosen,
    Month running, {
    required bool isWithout,
  }) {
    final currencies = {
      for (final result in months.results.values)
        result.currency.code: result.currency,
    };
    return [
      const SizedBox(height: 16),
      if (months.results.values.any((result) => result.hasOccasional))
        SwitchListTile(
          title: WholeWords(context.texts.monthWithout),
          value: isWithout,
          onChanged: (isOn) => setState(() => _isWithout = isOn),
        ),
      for (final code in currencies.keys.toList()..sort())
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: MonthBars(
            currency: currencies[code]!,
            isAlone: currencies.length == 1,
            // The newest first, and none from before anything was written.
            months: [
              for (
                var one = range.last;
                !(one < range.first) && !(one < (months.since ?? one));
                one = one.previous
              )
                (month: one, result: months.results[(one, code)]),
            ],
            chosen: chosen,
            isWithoutOccasional: isWithout,
            onChosen: (one) => _show(one, running),
          ),
        ),
    ];
  }
}

class _MonthPicker extends StatelessWidget {
  const new(this.month, {required this.onPrevious, required this.onNext});

  final Month month;
  final VoidCallback onPrevious;

  /// Null in the month that runs: no month comes after it.
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: texts.monthPrevious,
            icon: const Icon(Icons.chevron_left),
            onPressed: onPrevious,
          ),
          Expanded(
            child: Semantics(
              header: true,
              liveRegion: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  context.month(month),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ),
          if (onNext case final onNext?)
            IconButton(
              tooltip: texts.monthNext,
              icon: const Icon(Icons.chevron_right),
              onPressed: onNext,
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

/// One currency of the month: what it comes to in words, then its figures,
/// each onto its entries.
class _Result extends ConsumerWidget {
  const new(
    this.result, {
    required this.isOver,
    required this.isWithoutOccasional,
  });

  final MonthResult result;
  final bool isOver;
  final bool isWithoutOccasional;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final figures = isWithoutOccasional ? result.withoutOccasional : result.all;
    final until = ref.watch(todayProvider);
    final apart = context.money(figures.difference.abs());
    final words = !isOver
        ? null
        : switch (figures.verdict) {
            MonthVerdict.saved => texts.monthSaved(apart),
            MonthVerdict.aboutEven => texts.monthEven,
            MonthVerdict.moreOut => texts.monthMoreOut(apart),
            MonthVerdict.nothingCameIn => texts.monthNothingIn,
            null => null,
          };

    Widget figure(
      String title,
      Money money,
      MonthSide side, {
      Currency? other,
      String? subtitle,
    }) => LedgerTile(
      title: title,
      subtitle: subtitle,
      money: money,
      onTap: () => unawaited(
        openPage(
          context,
          MonthEntriesScreen(
            title: title,
            figure: MonthFigure(
              month: result.month,
              until: until,
              currency: result.currency,
              side: side,
              other: other,
              isWithoutOccasional: isWithoutOccasional,
            ),
          ),
        ),
      ),
    );

    final paidBack = result.paidBackIn(
      isWithoutOccasional: isWithoutOccasional,
    );
    final estimated = result.estimatedIn(
      isWithoutOccasional: isWithoutOccasional,
    );
    final notes = [
      if (!paidBack.isZero) texts.monthPaidBack(context.money(paidBack)),
      if (estimated > 0) texts.holdsEstimates(estimated),
    ];
    final unknown = result.unknown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FormTitle(context.currencyName(result.currency)),
              if (words != null)
                Headline(words)
              else ...[
                Text(
                  isOver ? texts.monthDifference : texts.monthSoFarLabel,
                  style: theme.textTheme.bodyMedium,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MoneyText(
                    figures.difference,
                    withSign: true,
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
        figure(texts.moneyIn, figures.moneyIn, MonthSide.moneyIn),
        figure(
          texts.moneyOut,
          figures.moneyOut,
          MonthSide.moneyOut,
          subtitle: isWithoutOccasional && result.hasOccasional
              ? texts.monthLeftOut(context.money(result.occasional))
              : null,
        ),
        if (words != null)
          LedgerTile(
            title: texts.monthDifference,
            money: figures.difference,
            withSign: true,
            onTap: null,
          ),
        if (!isWithoutOccasional && result.hasOccasional)
          figure(
            texts.monthOccasional,
            result.occasional,
            MonthSide.occasional,
          ),
        for (final (moved, side) in [
          for (final one in result.wentTo) (one, MonthSide.wentTo),
          for (final one in result.cameFrom) (one, MonthSide.cameFrom),
        ])
          figure(
            (side == MonthSide.wentTo
                ? texts.monthWentTo
                : texts.monthCameFrom)(context.currencyInside(moved.other)),
            moved.money,
            side,
            other: moved.other,
          ),
        if (unknown > 0)
          LedgerTile(
            title: texts.holdsUnconverted(unknown),
            onTap: () => unawaited(
              openPage(
                context,
                MonthEntriesScreen(
                  title: texts.monthWithoutRate,
                  figure: MonthFigure(
                    month: result.month,
                    until: until,
                    currency: result.currency,
                    side: MonthSide.unknown,
                  ),
                ),
              ),
            ),
          ),
        if (notes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final note in notes) Text(note)],
            ),
          ),
      ],
    );
  }
}
