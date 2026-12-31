import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/budget/cycle_form.dart';
import 'package:expense_manager/ui/budget/limit_form.dart';
import 'package:expense_manager/ui/budget/limit_view.dart';
import 'package:expense_manager/ui/budget/past_screen.dart';
import 'package:expense_manager/ui/budget/total_over.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/rate_field.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Where each limit stands, period by period (`SCR-013`).
class BudgetScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  /// Null for the period that runs, whichever it is.
  Day? _on;

  /// Null until the switch of this screen is moved: it starts as the settings
  /// say, and changes this view only.
  bool? _isWithout;

  /// Whether every currency is seen in one.
  bool _isTogether = false;

  /// What is shown until the figures that were asked for come: the page, and
  /// where one is in it, stay.
  Budget? _shown;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final isWithout =
        _isWithout ?? ref.watch<bool>(budgetsLeaveOccasionalOutProvider);
    final common = ref.watch(ownerProvider).value?.reportingCurrency;
    final read = ref.watch(
      budgetProvider((
        on: _on ?? today,
        isWithoutOccasional: isWithout,
        into: _isTogether ? common : null,
      )),
    );
    final budget = _shown = read.value ?? _shown;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.budgetTitle),
        actions: [
          const AmountsEye(),
          IconButton(
            tooltip: texts.budgetAdd,
            icon: const Icon(Icons.add),
            onPressed: () => openLimitForm(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : budget == null
            ? const SizedBox.shrink()
            : ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  if (budget.since == null)
                    ..._start(context, budget)
                  else
                    ..._lines(
                      context,
                      budget,
                      today,
                      common: common,
                      isWithout: isWithout,
                    ),
                  const SizedBox(height: 16),
                  if (budget.since case final since?
                      when since < budget.calendar.holding(today).first)
                    LedgerTile(
                      leading: const Icon(Icons.history),
                      title: texts.budgetPast,
                      onTap: () => openPage(context, const PastBudgetsScreen()),
                    ),
                  LedgerTile(
                    leading: const Icon(Icons.date_range),
                    title: texts.budgetPeriods,
                    subtitle: [
                      context.cycleName(budget.calendar.on(today)),
                      if (budget.calendar.nextAfter(today) case final next?)
                        texts.budgetPeriodsNext(
                          context.dayInside(next.from, today: today),
                          context.cycleInside(next.cycle),
                        ),
                    ].join('\n'),
                    onTap: () => openCycleForm(context, budget),
                  ),
                ],
              ),
      ),
    );
  }

  List<Widget> _start(BuildContext context, Budget budget) {
    final texts = context.texts;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Headline(texts.budgetStart),
            if (budget.costliest.isEmpty) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => openLimitForm(context),
                child: Text(texts.budgetAdd),
              ),
            ] else
              FormTitle(texts.budgetCostliest),
          ],
        ),
      ),
      for (final (:categoryId, :spent) in budget.costliest)
        if (categoryOf(ref, categoryId) case final category?)
          LedgerTile(
            leading: LookBadge(
              icon: LookIcon.of(category.icon),
              colour: LookColour.of(category.colour),
            ),
            title: category.nameIn(context.language),
            money: spent,
            onTap: () => openLimitForm(
              context,
              categoryId: categoryId,
              currency: spent.currency,
            ),
          ),
    ];
  }

  List<Widget> _lines(
    BuildContext context,
    Budget budget,
    Day today, {
    required Currency? common,
    required bool isWithout,
  }) {
    final texts = context.texts;
    final Budget(:calendar, :period, :lines, :coming, :since) = budget;
    final running = calendar.holding(today);
    List<BudgetLine> of(LimitSpan span, {String? code}) => [
      for (final line in lines)
        if (line.key.span == span &&
            (code == null || line.key.currency.code == code))
          line,
    ];
    final codes = {
      for (final line in of(LimitSpan.period)) line.key.currency.code,
    }.toList()..sort();
    final canJoin = codes.any((code) => code != common?.code);
    final years = of(LimitSpan.year);
    return [
      _PeriodPicker(
        context.periodName(period, today: today),
        onPrevious: since != null && since < period.first
            ? () => setState(() => _on = calendar.before(period).first)
            : null,
        onNext: period.first < running.first
            ? () => setState(() {
                final next = calendar.after(period);
                _on = next == running ? null : next.first;
              })
            : null,
      ),
      if (lines.isEmpty)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(texts.budgetNone),
        ),
      if (!_isTogether || !canJoin)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TotalOver(budget.over),
        ),
      if (lines.any((line) => line.state.hasOccasional))
        SwitchListTile(
          title: WholeWords(texts.monthWithout),
          value: isWithout,
          onChanged: (isOn) => setState(() => _isWithout = isOn),
        ),
      if (common != null && canJoin)
        SwitchListTile(
          title: WholeWords(
            texts.budgetTogether(context.currencyInside(common)),
          ),
          value: _isTogether,
          onChanged: (isOn) => setState(() => _isTogether = isOn),
        ),
      if (budget.together case final together? when canJoin) ...[
        _Rates(together),
        for (final line in together.lines)
          JointView(
            line,
            limits: [
              for (final one in of(LimitSpan.period))
                if (one.key.categoryId == line.categoryId) one,
            ],
          ),
      ] else
        for (final code in codes) ...[
          _Title(context.currencyName(Currency.of(code))),
          for (final line in of(LimitSpan.period, code: code))
            _tile(context, line, isWithout: isWithout),
        ],
      if (years.isNotEmpty) ...[
        _Title(texts.budgetYear('${years.first.state.period.first.year}')),
        for (final line in years) _tile(context, line, isWithout: isWithout),
      ],
      // They begin after the running period: none of the past ones has them.
      if (period == running && coming.isNotEmpty) ...[
        _Title(texts.budgetLater),
        for (final (:key, :limits, :from) in coming)
          LedgerTile(
            title:
                categoryOf(ref, key.categoryId)?.nameIn(context.language) ?? '',
            subtitle: texts.budgetFrom(
              context.dayInside(from, today: today),
              context.money(limits.on(from)!.amount!),
            ),
            onTap: () => openLimitForm(context, line: key, from: from),
          ),
      ],
    ];
  }

  Widget _tile(
    BuildContext context,
    BudgetLine line, {
    required bool isWithout,
  }) => LimitView(
    line,
    onTap: () => unawaited(
      openPage(
        context,
        LimitScreen(line: line.key, on: _on, isWithoutOccasional: isWithout),
      ),
    ),
  );
}

/// What the other currencies are seen at, and where that comes from.
class _Rates extends ConsumerWidget {
  const new(this.together);

  final BudgetTogether together;

  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    Currency from,
  ) async {
    final BudgetTogether(:into) = together;
    final today = ref.read(todayProvider);
    final rate = await askRate(
      context,
      from: from,
      to: into,
      day: today,
      isLargerOne: asSaid(from, into).base.code == from.code,
    );
    if (rate == null || !context.mounted) return;
    await _declare(context, ref, rate);
  }

  Future<void> _declare(BuildContext context, WidgetRef ref, FxRate? rate) =>
      tryToSave(
        context,
        () => ref
            .read(storeProvider)
            .budgets
            .declareRate(rate, ref.read(changeProvider)()),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final (:into, lines: _, :rates, :withoutRate) = together;
    String originOf(PlanningRate one) => one.isDeclared
        ? texts.planningOwn
        : texts.planningAverage(context.source(one.rate));
    Widget choose(Currency from) => TextButton(
      onPressed: () => _choose(context, ref, from),
      child: Text(texts.planningChoose),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final MapEntry(key: code, value: one) in rates.entries)
            if (Currency.of(code) case final from) ...[
              Text(
                texts.combinedAt(
                  '${context.rate(from, into, one.rate)} '
                  '(${originOf(one)})',
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  choose(from),
                  if (one.isDeclared)
                    TextButton(
                      onPressed: () => _declare(context, ref, null),
                      child: Text(texts.planningBack),
                    ),
                ],
              ),
            ],
          for (final code in withoutRate)
            if (Currency.of(code) case final from) ...[
              Text(texts.planningNone(context.currencyInside(from))),
              choose(from),
            ],
          if (rates.length + withoutRate.length > 1 &&
              rates.values.any((one) => one.isDeclared))
            Text(texts.planningOnlyOne),
          Text(texts.planningNote),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: FormTitle(text),
  );
}

class _PeriodPicker extends StatelessWidget {
  const new(this.name, {required this.onPrevious, required this.onNext});

  final String name;

  /// Null in the first period that has a limit.
  final VoidCallback? onPrevious;

  /// Null in the one that runs.
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    Widget button(String tooltip, IconData icon, VoidCallback? onPressed) =>
        onPressed == null
        ? const SizedBox(width: 48, height: 48)
        : IconButton(tooltip: tooltip, icon: Icon(icon), onPressed: onPressed);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          button(texts.budgetPrevious, Icons.chevron_left, onPrevious),
          Expanded(
            child: Semantics(
              header: true,
              liveRegion: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ),
          button(texts.budgetNext, Icons.chevron_right, onNext),
        ],
      ),
    );
  }
}

/// One limit in one period, over the entries it counts.
class LimitScreen extends ConsumerWidget {
  const new({
    required this.line,
    required this.on,
    required this.isWithoutOccasional,
    super.key,
  });

  final LineKey line;

  /// A day of the period. Null for the one that runs.
  final Day? on;
  final bool isWithoutOccasional;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final read = ref.watch(
      budgetProvider((
        on: on ?? today,
        isWithoutOccasional: isWithoutOccasional,
        into: null,
      )),
    );
    final budget = read.value;
    final held = budget?.lines.where((one) => one.key == line).firstOrNull;
    final name = categoryOf(ref, line.categoryId)?.nameIn(context.language);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(name ?? texts.budgetTitle),
        actions: [
          const AmountsEye(),
          // What is over stays as it was.
          if (held != null && held.state.period.last >= today)
            IconButton(
              tooltip: texts.limitEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => openLimitForm(context, line: line),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : budget == null
            ? const SizedBox.shrink()
            : held == null
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: Text(texts.budgetNone),
              )
            : _entries(context, held, today),
      ),
    );
  }

  Widget _entries(BuildContext context, BudgetLine held, Day today) {
    final texts = context.texts;
    final period = held.state.period;
    return EntryListView(
      filter: EntryFilter(
        line: (
          categoryId: line.categoryId,
          currency: line.currency,
          basis: held.limits.on(period.first)!.basis,
          period: period,
          until: today,
          isWithoutOccasional: isWithoutOccasional,
        ),
      ),
      showsTotals: false,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              line.span == LimitSpan.year
                  ? '${period.first.year}'
                  : context.periodName(period, today: today),
            ),
          ),
          LimitView(held),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(texts.budgetCounts),
          ),
        ],
      ),
      whenNoneFound: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Text(texts.budgetNoEntry),
      ),
    );
  }
}
