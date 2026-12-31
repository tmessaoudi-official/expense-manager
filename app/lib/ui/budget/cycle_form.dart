import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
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
  late String? _incomeId = _followed.firstOrNull?.incomeId;

  /// What was typed in the place of an amount that is proposed.
  final Map<(LineKey, Day), TypedAmount> _typed = {};

  /// The days of the incomes that begin the periods, or are to. One of them can
  /// be over or deleted.
  Iterable<Paydays> get _followed =>
      [_before, _running].map((cycle) => cycle.paydays).nonNulls;

  /// The incomes that can begin the periods: those that still come, and those
  /// that do it already.
  List<Followed> _incomes() => [
    for (final of in ref.watch(seriesProvider).value ?? const <Followed>[])
      if (of.isIncome)
        if (of.dates.any(
              (date) => date.day > of.today && date.state != .skipped,
            ) ||
            _followed.any((days) => days.incomeId == of.id))
          of,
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
        final days = _followed
            .where((days) => days.incomeId == _incomeId)
            .firstOrNull;
        return days == null ? null : .payday(days);
    }
  }

  String _dayName(BuildContext context, int day) =>
      _kind == .week ? toBeginningOfSentenceCase(context.weekday(day)) : '$day';

  /// The income stays when nothing is said of it: the user can come back.
  void _choose(_Kind kind, {int startDay = 1, String? incomeId}) {
    final income = incomeId ?? _incomeId;
    if (kind == _kind && startDay == _startDay && income == _incomeId) return;
    touch(() {
      _kind = kind;
      _startDay = startDay;
      _incomeId = income;
      _typed.clear();
    });
  }

  /// Going back to the kind that is planned, or to the one that runs, finds its
  /// day again.
  int _firstDayOf(_Kind kind) =>
      [
        _before,
        _running,
      ].where((cycle) => kind == .of(cycle)).firstOrNull?.startDay ??
      (kind == .week ? ref.read(firstWeekdayProvider) : 1);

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

  /// The incomes that are followed and not there any more.
  Set<String> _deleted(List<Followed> incomes) => {
    for (final days in _followed)
      if (incomes.every((of) => of.id != days.incomeId)) days.incomeId,
  };

  Future<void> _pickIncome(List<Followed> incomes, String? selected) async {
    final accounts = ref.read(accountsProvider).value ?? const [];
    final picked = await showSheet<String>(
      context,
      ListView(
        shrinkWrap: true,
        children: [
          for (final (id, of) in [
            for (final of in incomes) (of.id, of),
            for (final id in _deleted(incomes)) (id, null),
          ])
            Builder(
              builder: (context) => ListTile(
                title: Text(
                  of == null
                      ? context.texts.paydayGone
                      : context.seriesName(of, accounts),
                ),
                subtitle: of == null
                    ? null
                    : Text(context.scheduleName(of.terms.recurrence)),
                selected: id == selected,
                trailing: id == selected ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(context).pop(id),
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
        appBar: AppBar(
          title: PageTitle(texts.budgetPeriods),
          actions: const [AmountsEye()],
        ),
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
                            onSelected: (_) => kind == _kind
                                ? null
                                : _choose(kind, startDay: _firstDayOf(kind)),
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
    final add = Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        icon: const Icon(Icons.add),
        label: Text(texts.paydayAdd),
        onPressed: () => openSeriesForm(context, kind: .income),
      ),
    );
    if (cycle == null) return [Text(texts.paydayNone), add];
    final id = cycle.paydays!.incomeId;
    final of = incomes.where((of) => of.id == id).firstOrNull;
    final hasChoice = incomes.length + _deleted(incomes).length > 1;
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
        trailing: hasChoice ? const Icon(Icons.chevron_right) : null,
        onTap: hasChoice ? () => _pickIncome(incomes, id) : null,
      ),
      Text(switch (of?.terms.recurrence) {
        Weekly() || Monthly(every: 1) || null => texts.paydayHelp,
        _ => texts.paydayHelpRare,
      }),
      add,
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
    final said = context.money(
      amount,
      isTyped: !(_typed[(one.key, one.from)]?.isKept ?? true),
    );
    return amount.isZero
        ? texts.limitAmountNone
        : one.from != from
        ? texts.budgetFrom(context.dayInside(one.from, today: today), said)
        : one.before == null
        ? said
        : texts.cycleInstead(said, context.money(one.before!));
  }
}
