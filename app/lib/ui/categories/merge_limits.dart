import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Asks what holds where two categories that become one have a limit each, and
/// whether they do. Null for a no.
Future<Map<LineKey, JoinedLimit>?> askJoinedLimits(
  BuildContext context, {
  required String from,
  required String into,
  required List<LimitClash> clashes,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<Map<LineKey, JoinedLimit>>(
    fullscreenDialog: true,
    builder: (_) => MergeLimitsForm(from: from, into: into, clashes: clashes),
  ),
);

class MergeLimitsForm extends ConsumerStatefulWidget {
  const new({
    required this.from,
    required this.into,
    required this.clashes,
    super.key,
  });

  /// The names of the category that goes and of the one that stays.
  final String from;
  final String into;
  final List<LimitClash> clashes;

  @override
  ConsumerState<MergeLimitsForm> createState() => _MergeLimitsFormState();
}

enum _Choice { sum, stays, other }

class _MergeLimitsFormState extends ConsumerState<MergeLimitsForm> {
  late final List<(_Choice, TypedAmount)> _chosen = [
    for (final _ in widget.clashes) (_Choice.sum, const TypedAmount()),
  ];

  Future<void> _choose(int index, _Choice choice) async {
    final (before, amount) = _chosen[index];
    setState(() => _chosen[index] = (choice, amount));
    if (choice != _Choice.other) return;
    final typed = await askAmount(
      context,
      title: context.texts.limitAmount,
      currency: widget.clashes[index].key.currency,
      start: amount,
    );
    if (!mounted) return;
    setState(
      () => _chosen[index] = typed == null && amount.isEmpty
          ? (before, amount)
          : (choice, typed ?? amount),
    );
  }

  /// Null while an amount is missing.
  Map<LineKey, JoinedLimit>? get _answer {
    final answer = <LineKey, JoinedLimit>{};
    for (final (index, clash) in widget.clashes.indexed) {
      final (choice, typed) = _chosen[index];
      final amount = typed.money(clash.key.currency);
      if (choice == _Choice.other && amount.isZero) return null;
      answer[clash.key] = switch (choice) {
        _Choice.sum => const SumOfLimits(),
        _Choice.stays => const FirstLimit(),
        _Choice.other => OtherLimit(amount),
      };
    }
    return answer;
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final MergeLimitsForm(:from, :into, :clashes) = widget;
    final today = ref.watch(todayProvider);
    final answer = _answer;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.mergeTitle(from, into)),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Text(texts.categoryMergeBody(from, into)),
                  const SizedBox(height: 8),
                  Text(texts.mergeLimitsBody),
                  for (final (index, clash) in clashes.indexed) ...[
                    FormTitle(_nameOf(context, clash, today)),
                    _amounts(context, index, clash),
                    if (clash.changesLater &&
                        _chosen[index].$1 == _Choice.other)
                      Text(texts.limitReplaces),
                    if (clash.hasOtherRules) Text(texts.mergeLimitRules(into)),
                  ],
                ],
              ),
            ),
            SaveBar(
              label: answer == null ? texts.limitAmountNone : texts.merge,
              onSave: answer == null
                  ? null
                  : () => Navigator.of(context).pop(answer),
            ),
          ],
        ),
      ),
    );
  }

  /// "Euro, chaque mois", and from when if it is not now.
  String _nameOf(BuildContext context, LimitClash clash, Day today) {
    final texts = context.texts;
    final day = clash.from;
    final currency = context.currencyName(clash.key.currency);
    return clash.key.span == LimitSpan.year
        ? texts.mergeLimitYear(
            currency,
            '${day > today ? day.year : today.year}',
          )
        : day > today
        ? texts.mergeLimitLater(currency, context.dayInside(day, today: today))
        : texts.mergeLimitPeriod(currency);
  }

  Widget _amounts(BuildContext context, int index, LimitClash clash) {
    final texts = context.texts;
    final (choice, typed) = _chosen[index];
    final other = typed.money(clash.key.currency);
    return RadioGroup<_Choice>(
      groupValue: choice,
      onChanged: (value) => _choose(index, value ?? _Choice.other),
      child: Column(
        children: [
          for (final (value, name, amount) in [
            (_Choice.sum, texts.mergeLimitSum, clash.stays + clash.goes),
            (_Choice.stays, texts.mergeLimitStays(widget.into), clash.stays),
            (_Choice.other, texts.mergeLimitOther, other),
          ])
            RadioListTile(
              contentPadding: EdgeInsets.zero,
              value: value,
              // Said again, the amount can be given again.
              toggleable: value == _Choice.other,
              title: Text(name),
              subtitle: amount.isZero
                  ? null
                  : Text(
                      context.money(amount, isTyped: value == _Choice.other),
                    ),
            ),
        ],
      ),
    );
  }
}
