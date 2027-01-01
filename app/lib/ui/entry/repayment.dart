import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What the form shows of a repayment (`LED-011`), and what it saves.
sealed class Repayment {
  const new();
}

/// A purchase, and what the income is worth in its currency: null while that
/// is not known yet.
typedef Offer = ({Owed owed, Returned? worth});

/// On an income: the purchase it repays when there is one, and those it could
/// repay instead.
final class Repays extends Repayment {
  const new({required this.linked, required this.others});

  final Offer? linked;
  final List<Offer> others;

  bool get isEmpty => linked == null && others.isEmpty;
}

/// On a purchase: what repaid it, and what could.
final class RepaidBy extends Repayment {
  const new({
    required this.linked,
    required this.others,
    required this.sum,
    required this.sumToday,
    required this.isAwaited,
  });

  final List<CameIn> linked;
  final List<CameIn> others;

  /// Null while nobody knows what the purchase cost.
  final CameBack? sum;

  /// The same without what comes after today, which no limit counts yet.
  final CameBack? sumToday;
  final bool isAwaited;

  /// Those that are linked, or no longer are, once the form is saved.
  Iterable<CameIn> get taken => linked.where((one) => !one.isLinked);
  Iterable<CameIn> get freed => others.where((one) => one.isLinked);
}

/// Null when the form has nothing to say of it, and nothing to save. [total] is
/// what the account gets or gives; [day] is the one of the form.
Repayment? repaymentIn(
  WidgetRef ref,
  EntryForm form, {
  required Returned? total,
  required Day day,
}) => switch (form.kind) {
  EntryKind.transfer || EntryKind.loan => null,
  EntryKind.expense => _repaidBy(ref, form, total),
  EntryKind.income => _repays(ref, form, total, day),
};

Money? _known(Returned? total) => switch (total?.value) {
  Converted(:final money) => money,
  _ => null,
};

RepaidBy? _repaidBy(WidgetRef ref, EntryForm form, Returned? total) {
  // Before it is saved, nothing can have come back for it.
  final saved = form.saved;
  if (saved is! Payment) return null;
  final came = ref.watch(cameInProvider(saved.id!)).value ?? const [];
  bool isLinked(CameIn one) => form.repaid[one.payment.id] ?? one.isLinked;
  final linked = [...came.where(isLinked)];
  // What is taken off stays in view until it is saved.
  if (!form.isExpectedBack &&
      linked.isEmpty &&
      !came.any((one) => one.isLinked)) {
    return null;
  }
  final cost = _known(total);
  // What came back was compared in the currency the purchase has until now.
  final isKnown = cost?.currency.code == saved.amount.currency.code;
  CameBack? sumOf(Iterable<CameIn> all) => isKnown
      ? CameBack.of(-cost!, [
          for (final one in all) one.returned,
        ], isEstimated: total!.isEstimated)
      : null;
  final today = ref.watch(todayProvider);
  return RepaidBy(
    linked: linked,
    others: [...came.where((one) => !isLinked(one))],
    sum: sumOf(linked),
    sumToday: sumOf(linked.where((one) => one.payment.day <= today)),
    isAwaited: form.isExpectedBack,
  );
}

Repays _repays(WidgetRef ref, EntryForm form, Returned? total, Day day) {
  final money = _known(total);
  Offer offer(Owed owed) {
    final into = owed.purchase.amount.currency;
    return (
      owed: owed,
      worth: money == null || money.currency.code == into.code
          ? total
          : ref
                .watch(worthProvider((money: money, day: day, into: into)))
                .value,
    );
  }

  final id = form.saved?.id;
  final held = id == null ? null : ref.watch(repaidProvider(id)).value;
  final equal = [
    if (money != null && form.currency == null)
      for (final one
          in ref.watch(repaidByProvider((money: money, day: day))).value ??
              const <Owed>[])
        // A purchase that is turned into an income does not repay itself.
        if (one.purchase.id != id && one.purchase.id != held?.purchase.id) one,
  ];
  final linked = switch (form.link) {
    null => held,
    (id: null) => null,
    (id: final id?) when id == held?.purchase.id => held,
    (id: final id?) =>
      equal.where((one) => one.purchase.id == id).firstOrNull ??
          ref.watch(awaitedProvider(id)).value,
  };
  return Repays(
    linked: linked == null ? null : offer(linked),
    // What was unticked can be ticked again.
    others: linked != null
        ? const []
        : [
            for (final one in [?held, ...equal.take(3)]) offer(one),
          ],
  );
}

/// Which purchase an income repays, to tick or untick.
class RepaysTile extends ConsumerWidget {
  const new({
    required this.repays,
    required this.onChanged,
    this.isTyped = false,
    super.key,
  });

  final Repays repays;

  /// Whether what comes back was typed now, and is no secret.
  final bool isTyped;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final Repays(:linked, :others) = repays;
    return Column(
      children: [
        for (final offer in linked == null ? others : [linked])
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            // It comes while the amount is typed: a screen reader says so.
            title: Semantics(
              liveRegion: true,
              child: Text(
                texts.repays(_nameOf(context, ref, offer.owed.purchase)),
              ),
            ),
            subtitle: Text(_details(context, ref, offer)),
            value: linked != null,
            onChanged: (isOn) =>
                onChanged(isOn! ? offer.owed.purchase.id : null),
          ),
      ],
    );
  }

  /// What the purchase cost, what came back before, and what this one leaves.
  String _details(BuildContext context, WidgetRef ref, Offer offer) {
    final texts = context.texts;
    final (owed: (:purchase, :sum), :worth) = offer;
    final (counted, isConverted) = switch (worth?.value) {
      Converted(:final money, :final rate) => (money, rate != null),
      _ => (null, false),
    };
    final isBefore = sum != null && !sum.back.isZero;
    final gap = sum == null || counted == null ? null : sum.missing - counted;
    final isSaid = gap != null && !gap.isZero;
    return [
      _amountAndDay(context, ref, purchase),
      if (isBefore) texts.repaidBefore(context.money(sum.back)),
      if (sum == null) texts.missingUnknown,
      if (worth?.value is Unconverted) texts.countsNotYet,
      if (isConverted)
        texts.countsFor(context.money(counted!, isTyped: isTyped)),
      if (isSaid && gap.isNegative)
        texts.repaidMore(context.money(sum!.beyond - gap))
      else if (isSaid)
        texts.missingAfter(context.money(gap)),
      if (sum != null && sum.unconverted > 0) texts.anotherCountsNotYet,
      // Also when it is just what is missing: a rate may still move either.
      if (isConverted ||
          (worth?.isEstimated ?? false) ||
          (sum?.isEstimated ?? false))
        texts.estimated,
    ].join(' · ');
  }
}

/// What repaid a purchase, one line for each, and what is missing of it.
class RepaidTile extends ConsumerWidget {
  const new({required this.repaid, required this.onChanged, super.key});

  final RepaidBy repaid;

  /// Says that some money repaid the purchase, or that it did not.
  final void Function(String id, {required bool isLinked}) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final RepaidBy(:linked, :others, :sum, :isAwaited) = repaid;
    final isWhole = sum != null && sum.missing.isZero;
    final isBegun = sum != null && !sum.back.isZero;
    Future<void> choose() async {
      final picked = await pickRepayment(
        context,
        among: [for (final one in others) one.payment],
      );
      if (picked != null) onChanged(picked, isLinked: true);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          // With large text on a small phone, each word needs the room.
          horizontalTitleGap: 8,
          leading: Icon(isWhole ? Icons.task_alt : Icons.hourglass_empty),
          title: Text(
            isWhole
                ? texts.repaid
                : isBegun
                ? texts.repaidInPart
                // Nobody knows what the purchase cost, so not how much is left.
                : sum == null && linked.isNotEmpty
                ? texts.cameBackSoFar
                : texts.notRepaid,
          ),
          subtitle: switch (_rest(context)) {
            final rest? => Text(rest),
            null when linked.isNotEmpty => null,
            null => Text(
              others.isEmpty ? texts.nothingCameIn : texts.repaymentChoose,
            ),
          },
          trailing: linked.isNotEmpty || others.isEmpty
              ? null
              : const Icon(Icons.chevron_right),
          onTap: linked.isNotEmpty || others.isEmpty ? null : choose,
        ),
        for (final one in linked)
          ListTile(
            contentPadding: const EdgeInsetsDirectional.only(start: 16),
            title: Text(_nameOf(context, ref, one.payment)),
            subtitle: Text(_came(context, ref, one)),
            trailing: IconButton(
              // One of several: a screen reader says which.
              tooltip: texts.notItsRepayment(
                _nameOf(context, ref, one.payment),
                context.money(_typed(one.payment)),
              ),
              icon: const Icon(Icons.close),
              onPressed: () => onChanged(one.payment.id!, isLinked: false),
            ),
          ),
        if (linked.isNotEmpty && others.isNotEmpty)
          TextButton.icon(
            onPressed: choose,
            icon: const Icon(Icons.add),
            label: Text(texts.repaymentAdd),
          ),
      ],
    );
  }

  /// What is missing once something came back, or what is too much.
  String? _rest(BuildContext context) {
    final texts = context.texts;
    final RepaidBy(:linked, :sum, :isAwaited) = repaid;
    if (linked.isEmpty || sum == null) return null;
    final CameBack(:missing, :beyond, :isEstimated) = sum;
    if (missing.isZero && beyond.isZero && !isEstimated) return null;
    return [
      if (!missing.isZero)
        if (isAwaited)
          texts.missingBack(context.money(missing))
        else
          texts.missingKept(context.money(missing)),
      if (!beyond.isZero) texts.repaidMore(context.money(beyond)),
      if (isEstimated) texts.estimated,
    ].join(' · ');
  }

  /// What came in, and what it is worth when it is in another currency.
  String _came(BuildContext context, WidgetRef ref, CameIn one) {
    final (:value, :isEstimated) = one.returned;
    return [
      _amountAndDay(context, ref, one.payment),
      ...switch (value) {
        Converted(rate: null) => const <String>[],
        Converted(:final money) => [
          context.texts.repaymentWorth(context.money(money)),
        ],
        Unconverted() => [context.texts.repaymentUnknown],
      },
      if (isEstimated) context.texts.estimated,
    ].join(' · ');
  }
}

/// What it is in its account, or what was typed while it waits for a rate.
Money _typed(Payment entry) => switch (entry.foreign) {
  ForeignAmount(:final original, status: FxStatus.unconverted) =>
    original.abs(),
  _ => entry.amount.abs(),
};

String _amountAndDay(BuildContext context, WidgetRef ref, Payment entry) => [
  context.money(_typed(entry)),
  context.shortDay(entry.day, today: ref.watch(todayProvider)),
].join(' · ');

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

/// The identifier of what came in, or null. With a [title] of its own it asks
/// for another kind of entry.
Future<String?> pickRepayment(
  BuildContext context, {
  required List<Payment> among,
  String? title,
}) => showSheet(
  context,
  Builder(
    builder: (context) => Consumer(
      builder: (context, ref, _) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
            child: Row(
              children: [
                Expanded(
                  child: FormTitle(title ?? context.texts.repaymentPick),
                ),
                const AmountsEye(),
              ],
            ),
          ),
          for (final entry in among)
            EntryTile(
              entry,
              first: [
                context.shortDay(entry.day, today: ref.watch(todayProvider)),
              ],
              onTap: () => Navigator.of(context).pop(entry.id),
            ),
        ],
      ),
    ),
  ),
);
