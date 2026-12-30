import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Opens the choice of the periods of a [budget] (`BUD-002`).
Future<void> openCycleForm(BuildContext context, Budget budget) =>
    openPage(context, CycleForm(budget), isForm: true);

enum _Kind {
  month,
  week,
  payday;

  static _Kind of(BudgetCycle cycle) => cycle.paydays != null
      ? payday
      : cycle.isWeekly
      ? week
      : month;
}

class CycleForm extends ConsumerStatefulWidget {
  const new(this.budget, {super.key});

  final Budget budget;

  @override
  ConsumerState<CycleForm> createState() => _CycleFormState();
}

class _CycleFormState extends ConsumerState<CycleForm> with SavingForm {
  /// The kind that runs, and the one that is to begin when there is one.
  late final BudgetCycle _running = widget.budget.calendar.on(
    ref.read(todayProvider),
  );
  late final CycleChange? _planned = widget.budget.calendar.nextAfter(
    ref.read(todayProvider),
  );
  late final BudgetCycle _before = _planned?.cycle ?? _running;
  late _Kind _kind = _Kind.of(_before);
  late int _startDay = _before.startDay;

  /// The income whose days begin the periods. The first one until the user
  /// says which.
  late String? _incomeId = _before.paydays?.incomeId;

  /// What was typed in the place of an amount that is proposed.
  final Map<(LineKey, Day), TypedAmount> _typed = {};

  /// The incomes that can begin the periods, the one that does included.
  List<Followed> _incomes() => [
    for (final of in ref.watch(seriesProvider).value ?? const <Followed>[])
      if (of.isIncome)
        if (of.id == _incomeId || (of.endedOn ?? of.today) >= of.today) of,
  ];

  /// Null as long as no income is there for it.
  BudgetCycle? _cycleOf(List<Followed> incomes) {
    switch (_kind) {
      case .month:
        return .monthly(startDay: _startDay);
      case .week:
        return .weekly(startDay: _startDay);
      case .payday:
        final of = _incomeId == null
            ? incomes.firstOrNull
            : incomes.where((of) => of.id == _incomeId).firstOrNull;
        if (of != null) {
          return .payday(Paydays(incomeId: of.id, terms: of.series.terms));
        }
        // A deleted one still says when.
        for (final cycle in [_before, _running]) {
          if (cycle.paydays case final days? when days.incomeId == _incomeId) {
            return cycle;
          }
        }
        return null;
    }
  }

  String _dayName(BuildContext context, int day) =>
      _kind == .week ? toBeginningOfSentenceCase(context.weekday(day)) : '$day';

  void _choose(_Kind kind, {int startDay = 1, String? incomeId}) {
    if (kind == _kind && startDay == _startDay && incomeId == _incomeId) return;
    touch(() {
      _kind = kind;
      _startDay = startDay;
      _incomeId = incomeId;
      _typed.clear();
    });
  }

  void _keepRunning() => _choose(
    .of(_running),
    startDay: _running.startDay,
    incomeId: _running.paydays?.incomeId,
  );

  Money _amountOf(ProposedLimit one) =>
      _typed[(one.key, one.from)]?.money(one.key.currency) ?? one.amount;

  Future<void> _correct(ProposedLimit one) async {
    final typed = await askAmount(
      context,
      title: context.texts.limitAmount,
      currency: one.key.currency,
      start: _typed[(one.key, one.from)] ?? TypedAmount.of(one.amount),
    );
    if (typed != null) touch(() => _typed[(one.key, one.from)] = typed);
  }

  Future<void> _save(BudgetCycle cycle, CyclePlan? plan) async {
    final (budgets, change) = (
      ref.read(storeProvider).budgets,
      ref.read(changeProvider),
    );
    final isDone = await saveAndClose(
      () async => switch (plan) {
        _ when widget.budget.isCycleFree => await budgets.chooseCycle(
          cycle,
          change(),
        ),
        final plan? => await budgets.changeCycle(
          plan,
          cycle,
          change(),
          others: {
            for (final one in plan.amounts) (one.key, one.from): _amountOf(one),
          },
        ),
        // Nothing else was chosen.
        null => null,
      },
    );
    // What it refused is no more what holds.
    if (!isDone && mounted) ref.invalidate(cyclePlanProvider);
  }

  Future<void> _pickDay() async {
    final picked = await showSheet<int>(
      context,
      ListView(
        shrinkWrap: true,
        children: [
          for (var day = 1; day <= (_kind == .week ? 7 : 28); day++)
            Builder(
              builder: (context) => ListTile(
                title: Text(_dayName(context, day)),
                selected: day == _startDay,
                trailing: day == _startDay ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(context).pop(day),
              ),
            ),
        ],
      ),
    );
    if (picked != null) _choose(_kind, startDay: picked);
  }

  Future<void> _pickIncome(List<Followed> incomes, String? selected) async {
    final accounts = ref.read(accountsProvider).value ?? const [];
    final picked = await showSheet<String>(
      context,
      ListView(
        shrinkWrap: true,
        children: [
          for (final of in incomes)
            Builder(
              builder: (context) => ListTile(
                title: Text(context.seriesName(of, accounts)),
                subtitle: Text(context.scheduleName(of.terms.recurrence)),
                selected: of.id == selected,
                trailing: of.id == selected ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(context).pop(of.id),
              ),
            ),
        ],
      ),
    );
    if (picked != null) _choose(.payday, incomeId: picked);
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final isFree = widget.budget.isCycleFree;
    final incomes = _incomes();
    final series = ref.watch(seriesProvider);
    final cycle = _cycleOf(incomes);
    final read = isFree || cycle == null || cycle == _before
        ? null
        : ref.watch(cyclePlanProvider(cycle));
    final plan = read?.value;
    final lacksAmount =
        plan?.amounts.any((one) => _amountOf(one).isZero) ?? false;
    return guarded(
      Scaffold(
        appBar: AppBar(title: PageTitle(texts.budgetPeriods)),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  children: [
                    Chips(
                      children: [
                        for (final (kind, name) in [
                          (_Kind.month, texts.everyMonth),
                          (_Kind.week, texts.everyWeek),
                          (_Kind.payday, texts.budgetPayday),
                        ])
                          ChoiceChip(
                            showCheckmark: false,
                            label: ChipText(name),
                            selected: kind == _kind,
                            // The 25th is not a day of the week.
                            onSelected: (_) =>
                                kind == _kind ? null : _choose(kind),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_kind == .payday) ...[
                      if (series.hasError)
                        Text(texts.notRead)
                      else if (series.hasValue)
                        ..._payday(context, cycle, incomes),
                    ] else ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(texts.budgetStartDay),
                        subtitle: Text(_dayName(context, _startDay)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _pickDay,
                      ),
                      Text(context.cycleName(cycle!)),
                    ],
                    if (_planned case final planned?
                        when !isFree && cycle != _running) ...[
                      if (cycle == _before)
                        Text(
                          texts.cyclePlanned(
                            context.dayInside(planned.from, today: today),
                          ),
                        ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: _keepRunning,
                          child: Text(texts.cycleKeep),
                        ),
                      ),
                    ],
                    if (read?.hasError ?? false)
                      Text(texts.notRead)
                    else if (plan != null)
                      ..._plan(context, plan, today),
                  ],
                ),
              ),
              SaveBar(
                label: lacksAmount
                    ? texts.limitAmountNone
                    : cycle == null && series.hasValue
                    ? texts.paydayGap
                    : null,
                onSave:
                    isSaving ||
                        lacksAmount ||
                        cycle == null ||
                        (read != null && plan == null)
                    ? null
                    : () => _save(cycle, plan),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Which income begins the periods, or how to say one.
  List<Widget> _payday(
    BuildContext context,
    BudgetCycle? cycle,
    List<Followed> incomes,
  ) {
    final texts = context.texts;
    if (cycle == null) {
      return [
        Text(texts.paydayNone),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.add),
            label: Text(texts.paydayAdd),
            onPressed: () => openSeriesForm(context, kind: .income),
          ),
        ),
      ];
    }
    final id = cycle.paydays!.incomeId;
    final of = incomes.where((of) => of.id == id).firstOrNull;
    return [
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(texts.kindIncome),
        subtitle: Text(
          of == null
              ? texts.paydayGone
              : [
                  context.seriesName(
                    of,
                    ref.watch(accountsProvider).value ?? const [],
                  ),
                  context.scheduleName(of.terms.recurrence),
                ].join('\n'),
        ),
        trailing: incomes.length > 1 || (of == null && incomes.isNotEmpty)
            ? const Icon(Icons.chevron_right)
            : null,
        onTap: incomes.length > 1 || (of == null && incomes.isNotEmpty)
            ? () => _pickIncome(incomes, id)
            : null,
      ),
      Text(switch (of?.terms.recurrence) {
        Weekly() || Monthly(every: 1) || null => texts.paydayHelp,
        _ => texts.paydayHelpRare,
      }),
    ];
  }

  /// From when, and each amount that this brings.
  List<Widget> _plan(BuildContext context, CyclePlan plan, Day today) {
    final texts = context.texts;
    final from = plan.calendar.nextAfter(today)?.from;
    return [
      const SizedBox(height: 8),
      Text(
        from == null
            ? texts.cycleTakenBack
            : texts.cycleBegins(context.dayInside(from, today: today)),
      ),
      if (from != null) Text(texts.cycleBefore),
      if (plan.amounts.isEmpty) ...[
        if (from != null) Text(texts.cycleSameAmounts),
      ] else ...[
        FormTitle(texts.cycleAmounts),
        Text(texts.cycleAmountsHelp),
        for (final one in plan.amounts)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              categoryOf(ref, one.key.categoryId)?.nameIn(context.language) ??
                  '',
            ),
            subtitle: Text(_said(context, one, from: from, today: today)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _correct(one),
          ),
      ],
    ];
  }

  String _said(
    BuildContext context,
    ProposedLimit one, {
    required Day? from,
    required Day today,
  }) {
    final texts = context.texts;
    final amount = _amountOf(one);
    final said = context.money(amount);
    return amount.isZero
        ? texts.limitAmountNone
        : one.from != from
        ? texts.budgetFrom(context.dayInside(one.from, today: today), said)
        : one.before == null
        ? said
        : texts.cycleInstead(said, context.money(one.before!));
  }
}
