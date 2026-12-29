import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Opens the choice of the periods of a [budget] (`BUD-002`).
Future<void> openCycleForm(BuildContext context, Budget budget) =>
    openPage(context, CycleForm(budget), isForm: true);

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
  late BudgetCycle _cycle = _before;

  /// What was typed in the place of an amount that is proposed.
  final Map<(LineKey, Day), TypedAmount> _typed = {};

  static BudgetCycle _of({required bool isWeekly, int startDay = 1}) => isWeekly
      ? BudgetCycle.weekly(startDay: startDay)
      : BudgetCycle.monthly(startDay: startDay);

  String _dayName(BuildContext context, int day) => _cycle.isWeekly
      ? toBeginningOfSentenceCase(context.weekday(day))
      : '$day';

  void _choose(BudgetCycle cycle) {
    if (cycle == _cycle) return;
    touch(() {
      _cycle = cycle;
      _typed.clear();
    });
  }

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

  Future<void> _save(CyclePlan? plan) async {
    final (budgets, change) = (
      ref.read(storeProvider).budgets,
      ref.read(changeProvider),
    );
    final isDone = await saveAndClose(
      () async => switch (plan) {
        _ when widget.budget.isCycleFree => await budgets.chooseCycle(
          _cycle,
          change(),
        ),
        final plan? => await budgets.changeCycle(
          (
            calendar: plan.calendar,
            amounts: [
              for (final one in plan.amounts)
                (
                  key: one.key,
                  from: one.from,
                  before: one.before,
                  amount: _amountOf(one),
                ),
            ],
          ),
          _cycle,
          change(),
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
          for (var day = 1; day <= (_cycle.isWeekly ? 7 : 28); day++)
            Builder(
              builder: (context) => ListTile(
                title: Text(_dayName(context, day)),
                selected: day == _cycle.startDay,
                trailing: day == _cycle.startDay
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.of(context).pop(day),
              ),
            ),
        ],
      ),
    );
    if (picked == null) return;
    _choose(_of(isWeekly: _cycle.isWeekly, startDay: picked));
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final isFree = widget.budget.isCycleFree;
    final read = isFree || _cycle == _before
        ? null
        : ref.watch(cyclePlanProvider(_cycle));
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
                        for (final (isWeekly, name) in [
                          (false, texts.everyMonth),
                          (true, texts.everyWeek),
                        ])
                          ChoiceChip(
                            showCheckmark: false,
                            label: ChipText(name),
                            selected: isWeekly == _cycle.isWeekly,
                            // The 25th is not a day of the week.
                            onSelected: (_) => isWeekly == _cycle.isWeekly
                                ? null
                                : _choose(_of(isWeekly: isWeekly)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(texts.budgetStartDay),
                      subtitle: Text(_dayName(context, _cycle.startDay)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _pickDay,
                    ),
                    Text(context.cycleName(_cycle)),
                    if (_planned case final planned?
                        when !isFree && _cycle != _running) ...[
                      if (_cycle == _before)
                        Text(
                          texts.cyclePlanned(
                            context.dayInside(planned.from, today: today),
                          ),
                        ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: () => _choose(_running),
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
                label: lacksAmount ? texts.limitAmountNone : null,
                onSave:
                    isSaving || lacksAmount || (read != null && plan == null)
                    ? null
                    : () => _save(plan),
              ),
            ],
          ),
        ),
      ),
    );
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
