import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What the form shows of a repayment (`LED-011`), and what it saves: the other
/// side when there is one, and what it could be instead.
typedef Repayment = ({Payment? linked, List<Payment> others});

/// Null when the form has nothing to say of it. [total] is what the account
/// gets or gives, when it is known; [day] is the one of the form.
Repayment? repaymentIn(
  WidgetRef ref,
  EntryForm form, {
  required Money? total,
  required Day day,
}) {
  final saved = form.saved;
  final before = saved?.id == null
      ? null
      : ref.watch(repaymentLinkProvider(saved!.id!)).value;
  final link = form.link;
  switch (form.kind) {
    case EntryKind.transfer:
      return null;
    case EntryKind.expense:
      // Before it is saved, nothing can have come back for it.
      if (saved == null || !form.isExpectedBack) return null;
      final came = ref.watch(cameInProvider(saved.id!)).value ?? const [];
      // An income that is turned into a purchase was the other side.
      final held = before != null && !before.amount.isNegative ? before : null;
      final linked = link == null ? held : _among(came, link.id);
      return (linked: linked, others: came);
    case EntryKind.income:
      final held = before != null && before.amount.isNegative ? before : null;
      final equal = [
        if (total != null && form.currency == null)
          for (final one
              in ref.watch(repaidByProvider((money: total, day: day))).value ??
                  const <Payment>[])
            // A purchase that is turned into an income does not repay itself.
            if (one.id != saved?.id) one,
      ];
      final linked = switch (link) {
        null => held,
        (id: null) => null,
        (id: final id?) when id == held?.id => held,
        (id: final id?) =>
          _among(equal, id) ?? ref.watch(awaitedProvider(id)).value,
      };
      return (
        linked: linked,
        // What was unticked can be ticked again.
        others: linked != null ? const [] : [?held, ...equal.take(3)],
      );
  }
}

Payment? _among(List<Payment> all, String? id) =>
    all.where((one) => one.id == id).firstOrNull;

/// Says what repaid a purchase, or which purchase an income repays, and lets
/// the user say otherwise.
class RepaymentTile extends ConsumerWidget {
  const new({
    required this.repayment,
    required this.isIncome,
    required this.total,
    required this.onChanged,
    super.key,
  });

  final Repayment repayment;
  final bool isIncome;
  final Money? total;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      isIncome ? _ofIncome(context, ref) : _ofPurchase(context, ref);

  Widget _ofIncome(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final (:linked, :others) = repayment;
    return Column(
      children: [
        for (final purchase in linked == null ? others : [linked])
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            // It comes while the amount is typed: a screen reader says so.
            title: Semantics(
              liveRegion: true,
              child: Text(texts.repays(_nameOf(context, ref, purchase))),
            ),
            subtitle: Text(_details(context, ref, purchase)),
            value: linked != null,
            onChanged: (isOn) => onChanged(isOn! ? purchase.id : null),
          ),
      ],
    );
  }

  Widget _ofPurchase(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final (:linked, :others) = repayment;
    Future<void> choose() async {
      final picked = await pickRepayment(
        context,
        among: others,
        selected: linked?.id,
      );
      if (picked != null) onChanged(picked);
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      // With large text on a small phone, each word needs the room.
      horizontalTitleGap: 8,
      leading: Icon(linked == null ? Icons.hourglass_empty : Icons.task_alt),
      title: Text(linked == null ? texts.notRepaid : texts.repaid),
      subtitle: Text(
        linked != null
            ? [
                _nameOf(context, ref, linked),
                _details(context, ref, linked),
              ].join(' · ')
            : others.isEmpty
            ? texts.nothingCameIn
            : texts.repaymentChoose,
      ),
      trailing: linked != null
          ? IconButton(
              tooltip: texts.notItsRepayment,
              icon: const Icon(Icons.close),
              onPressed: () => onChanged(null),
            )
          : others.isEmpty
          ? null
          : const Icon(Icons.chevron_right),
      onTap: others.isEmpty ? null : choose,
    );
  }

  /// Its amount and its day, and what separates it from this entry.
  String _details(BuildContext context, WidgetRef ref, Payment other) {
    final texts = context.texts;
    final (total, foreign) = (this.total, other.foreign);
    final isWaiting = foreign?.status == FxStatus.unconverted;
    final gap =
        total == null ||
            isWaiting ||
            total.currency.code != other.amount.currency.code
        ? null
        : total + other.amount;
    return [
      context.money((isWaiting ? foreign!.original : other.amount).abs()),
      context.shortDay(other.day, today: ref.watch(todayProvider)),
      if (gap != null && gap.isNegative)
        texts.repaidLess(context.money(-gap))
      else if (gap != null && !gap.isZero)
        texts.repaidMore(context.money(gap)),
    ].join(' · ');
  }
}

String _nameOf(BuildContext context, WidgetRef ref, Payment entry) {
  final texts = context.texts;
  final splits = entry.splits;
  if (entry.payee case final payee?) return payee;
  if (splits.length > 1) return texts.partsCount(splits.length);
  final category = (ref.watch(categoriesProvider).value ?? const [])
      .where((category) => category.id == splits.single.categoryId)
      .firstOrNull;
  return category?.nameIn(context.language) ?? texts.noCategory;
}

/// The identifier of what came in, or null.
Future<String?> pickRepayment(
  BuildContext context, {
  required List<Payment> among,
  String? selected,
}) => showSheet(
  context,
  Builder(
    builder: (context) => Consumer(
      builder: (context, ref, _) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FormTitle(context.texts.repaymentPick),
          ),
          for (final entry in among)
            EntryTile(
              entry,
              first: [
                if (entry.id == selected) context.texts.repaid,
                context.shortDay(entry.day, today: ref.watch(todayProvider)),
              ],
              onTap: () => Navigator.of(context).pop(entry.id),
            ),
        ],
      ),
    ),
  ),
);
