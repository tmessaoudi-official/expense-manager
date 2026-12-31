import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Opens the form of a new limit, for a category or not, or of the limits of a
/// [line], [from] a day on (`BUD-001`).
Future<void> openLimitForm(
  BuildContext context, {
  LineKey? line,
  Day? from,
  String? categoryId,
  Currency? currency,
}) => openPage(
  context,
  LimitForm(line: line, from: from, categoryId: categoryId, currency: currency),
  isForm: true,
);

class LimitForm extends ConsumerStatefulWidget {
  const new({this.line, this.from, this.categoryId, this.currency, super.key});

  /// Null for a new one.
  final LineKey? line;
  final Day? from;
  final String? categoryId;
  final Currency? currency;

  @override
  ConsumerState<LimitForm> createState() => _LimitFormState();
}

class _LimitFormState extends ConsumerState<LimitForm> with SavingForm {
  late String? _categoryId = widget.line?.categoryId ?? widget.categoryId;
  late Currency? _currency = widget.line?.currency ?? widget.currency;
  late LimitSpan _span = widget.line?.span ?? LimitSpan.period;
  late Day? _from = widget.from;

  /// Null for what the line says already.
  TypedAmount? _amount;
  CarryOver? _carry;
  CountBasis? _basis;

  bool _showsMore = false;

  /// The currency of the first account, until another one is picked.
  Currency get _money =>
      _currency ??
      ref.watch(accountsProvider).value?.firstOrNull?.account.currency ??
      currencyOfPhone(context.phoneCountry);

  LineKey? get _key => switch (_categoryId) {
    final id? => (categoryId: id, currency: _money, span: _span),
    null => null,
  };

  /// The first days of the running period and of the two after it.
  List<Period> _choices(BudgetCalendar calendar, Day today) {
    Period after(Period one) => switch (_span) {
      LimitSpan.period => calendar.after(one),
      LimitSpan.year => Period.year(one.first.year + 1),
    };
    final running = switch (_span) {
      LimitSpan.period => calendar.holding(today),
      LimitSpan.year => Period.year(today.year),
    };
    final next = after(running);
    return [running, next, if (_span == LimitSpan.period) after(next)];
  }

  Future<void> _pickCategory() async {
    final picked = await pickCategory(
      context,
      kinds: const [CategoryKind.expense],
      selected: _categoryId,
    );
    if (picked != null) touch(() => _categoryId = picked);
  }

  Future<void> _pickCurrency() async {
    final picked = await pickCurrency(context, selected: _money);
    if (picked == null) return;
    touch(() {
      // "14,500" dinars are not "14,500" yen.
      if (picked.storageExponent != _money.storageExponent) _amount = null;
      _currency = picked;
    });
  }

  Future<void> _typeAmount(TypedAmount start) async {
    final typed = await askAmount(
      context,
      title: context.texts.limitAmount,
      currency: _money,
      start: start,
    );
    if (typed != null) touch(() => _amount = typed);
  }

  Future<void> _stop(LineKey key, Limits held, Day from) async {
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final (budgets, change) = (
      ref.read(storeProvider).budgets,
      ref.read(changeProvider),
    );
    late final LimitsLeft left;
    final isDone = await saveAndClose(() async {
      left = await budgets.end(key, from: from, change: change());
    });
    if (!isDone) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.limitStopped,
      onUndo: () => budgets.putBack(key, held, change(), left: left),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final read = ref.watch(
      budgetProvider((on: today, isWithoutOccasional: false, into: null)),
    );
    final budget = read.value;
    final key = _key;
    final limits = key == null ? null : ref.watch(limitsProvider(key));
    final held = key == null ? Limits(const []) : limits?.value;
    return guarded(
      Scaffold(
        appBar: AppBar(
          title: PageTitle(
            widget.line == null ? texts.limitNew : texts.limitEdit,
          ),
          actions: const [AmountsEye()],
        ),
        body: SafeArea(
          child: read.hasError || (limits?.hasError ?? false)
              ? Message(sentence: texts.notRead)
              // What the line says is known before anything can be changed.
              : budget == null || held == null
              ? const SizedBox.shrink()
              : _form(context, budget, held, today),
        ),
      ),
    );
  }

  Widget _form(BuildContext context, Budget budget, Limits held, Day today) {
    final texts = context.texts;
    final key = _key;
    final isNew = widget.line == null;
    final Budget(:calendar, :isCycleFree) = budget;
    final choices = _choices(calendar, today);
    final from = choices.any((one) => one.first == _from)
        ? _from!
        : choices.first.first;
    final now = held.on(from);
    final amount =
        _amount ??
        switch (now?.amount) {
          final money? => TypedAmount.of(money),
          null => const TypedAmount(),
        };
    final money = amount.money(_money);
    // What is chosen is said of the end of that period.
    final next = choices.firstWhere((one) => one.first == from).last.addDays(1);
    final carry = _carry ?? held.carryInto(next);
    final basis = _basis ?? now?.basis ?? CountBasis.accountAmount;
    final category = categoryOf(ref, _categoryId);
    Limits holding(Money amount) => _span == LimitSpan.period
        ? held.withAmountIn(calendar, amount, from: from)
        : held.withAmount(amount, from: from);
    final chosen = _amount == null || money.isZero ? null : holding(money);
    // The amounts of later, an end too. What only follows the one of now was
    // not planned.
    List<(Day, Money?)> later(Limits limits) => [
      for (final (index, one) in limits.all.indexed)
        if (one.from > from &&
            one.amount != (index == 0 ? null : limits.all[index - 1].amount))
          (one.from, one.amount),
    ];
    final isReplaced =
        chosen != null &&
        !listEquals(
          later(held),
          later(switch (now?.amount) {
            final amount? => holding(amount),
            null => Limits(const []),
          }),
        );
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(texts.limitCategory),
                subtitle: Text(
                  category?.nameIn(context.language) ?? texts.limitCategoryNone,
                ),
                trailing: isNew ? const Icon(Icons.chevron_right) : null,
                onTap: isNew ? _pickCategory : null,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(texts.limitAmount),
                subtitle: Text(
                  money.isZero
                      ? texts.limitAmountNone
                      : context.money(money, isTyped: !amount.isKept),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _typeAmount(amount),
              ),
              for (final one
                  in chosen?.amountsAfter(from) ??
                      const <({Day from, Money amount})>[])
                Text(
                  texts.limitInProportion(
                    context.dayInside(one.from, today: today),
                    // From the amount typed above, and the days.
                    context.money(one.amount, isTyped: !amount.isKept),
                  ),
                ),
              if (isReplaced) Text(texts.limitReplaces),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(texts.accountCurrency),
                subtitle: Text(context.currencyName(_money)),
                trailing: isNew ? const Icon(Icons.chevron_right) : null,
                onTap: isNew ? _pickCurrency : null,
              ),
              if (isNew) ...[
                FormTitle(texts.limitFor),
                Chips(
                  children: [
                    for (final (span, name) in [
                      (
                        LimitSpan.period,
                        switch (calendar.on(from)) {
                          BudgetCycle(paydays: != null) => texts.everyPeriod,
                          BudgetCycle(isWeekly: true) => texts.everyWeek,
                          _ => texts.everyMonth,
                        },
                      ),
                      (LimitSpan.year, texts.wholeYear),
                    ])
                      ChoiceChip(
                        showCheckmark: false,
                        label: ChipText(name),
                        selected: span == _span,
                        onSelected: (_) => touch(() => _span = span),
                      ),
                  ],
                ),
              ],
              FormTitle(texts.limitFrom),
              Chips(
                children: [
                  for (final one in choices)
                    ChoiceChip(
                      showCheckmark: false,
                      label: ChipText(
                        _span == LimitSpan.year
                            ? '${one.first.year}'
                            : context.periodName(one, today: today),
                      ),
                      selected: one.first == from,
                      onSelected: (_) => touch(() => _from = one.first),
                    ),
                ],
              ),
              if (_span == LimitSpan.period) ...[
                if (isCycleFree) ...[
                  const SizedBox(height: 8),
                  Text(texts.limitFirst(context.cycleName(calendar.on(from)))),
                ],
                FormTitle(texts.limitCarry),
                RadioGroup<CarryOver>(
                  groupValue: carry,
                  onChanged: (value) => touch(() => _carry = value),
                  child: Column(
                    children: [
                      for (final value in CarryOver.values)
                        RadioListTile(
                          contentPadding: EdgeInsets.zero,
                          value: value,
                          title: Text(switch (value) {
                            CarryOver.none => texts.carryNone,
                            CarryOver.carrySurplus => texts.carrySurplus,
                            CarryOver.carryBoth => texts.carryBoth,
                          }),
                        ),
                    ],
                  ),
                ),
                if (held.all.any(
                  (one) => one.from > next && one.carry != carry,
                ))
                  Text(_carry == null ? texts.limitLater : texts.limitReplaces),
                if (now?.amount != null) Text(texts.limitCarryNext),
              ],
              if (!_showsMore)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    icon: const Icon(Icons.expand_more),
                    label: Text(texts.moreFields),
                    onPressed: () => setState(() => _showsMore = true),
                  ),
                )
              else ...[
                FormTitle(texts.limitCounts),
                RadioGroup<CountBasis>(
                  groupValue: basis,
                  onChanged: (value) => touch(() => _basis = value),
                  child: Column(
                    children: [
                      for (final value in CountBasis.values)
                        RadioListTile(
                          contentPadding: EdgeInsets.zero,
                          value: value,
                          title: Text(
                            (value == CountBasis.accountAmount
                                ? texts.countsAccounts
                                : texts.countsPrices)(
                              context.currencyInside(_money),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (!isNew && now?.amount != null) ...[
                const SizedBox(height: 16),
                Text(texts.limitStopHelp),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: isSaving ? null : () => _stop(key!, held, from),
                    child: Text(texts.limitStop),
                  ),
                ),
              ],
            ],
          ),
        ),
        SaveBar(
          label: key == null
              ? texts.limitCategoryNone
              : money.isZero
              ? texts.limitAmountNone
              : null,
          onSave: key == null || money.isZero || isSaving
              ? null
              : () => saveAndClose(
                  () => ref
                      .read(storeProvider)
                      .budgets
                      .save(
                        key,
                        // Only what was said here: the rest stays.
                        amount: _amount == null ? null : money,
                        from: from,
                        carry: _carry,
                        basis: _basis,
                        change: ref.read(changeProvider)(),
                      ),
                ),
        ),
      ],
    );
  }
}
