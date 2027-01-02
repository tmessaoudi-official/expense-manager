import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:store/store.dart';

/// Words that stay small in a name, but at its start.
const _small = {
  'a', 'au', 'aux', 'chez', 'd', 'de', 'des', 'du', 'en', 'et', 'la', 'le', //
  'les', 'l', 'of', 'the', 'and', 'sur',
};

/// The name of a shop as people write it: a receipt prints it all in capitals.
/// One that has small letters is left as it is.
String asShopName(String printed) {
  if (printed != printed.toUpperCase()) return printed;
  var isFirst = true;
  return printed.replaceAllMapped(RegExp(r'\p{L}+', unicode: true), (match) {
    final word = match[0]!.toLowerCase();
    if (!isFirst && _small.contains(word)) return word;
    isFirst = false;
    return '${word[0].toUpperCase()}${word.substring(1)}';
  });
}

/// The account a receipt was paid with, as far as anyone can say: the one that
/// the user gave to the printed name before, or the only purse for cash; else
/// [last], the one of the last entry. It is one in the currency of the receipt
/// when there is one.
Account? accountFor(
  ReceiptDraft? draft, {
  required List<Account> accounts,
  required Map<String, String> known,
  required String? last,
}) {
  Account? named(String? id) =>
      accounts.where((one) => one.id == id).firstOrNull;
  if (draft != null) {
    for (final way in draft.paidWith) {
      if (accountOf(way, accounts: accounts, known: known) case final id?) {
        return named(id);
      }
    }
  }
  final before = named(last) ?? accounts.firstOrNull;
  final code = draft?.currency.code;
  if (code == null || before?.currency.code == code) return before;
  return accounts.where((one) => one.currency.code == code).firstOrNull ??
      before;
}

/// The account that a [way] to pay stands for. Null when only the user can say.
String? accountOf(
  ReceiptPayment way, {
  required List<Account> accounts,
  required Map<String, String> known,
}) {
  final code = way.amount.currency.code;
  bool fits(Account one) => one.currency.code == code;
  if (known[way.label] case final id?
      when accounts.any((one) => one.id == id && fits(one))) {
    return id;
  }
  if (!isCash(way)) return null;
  final purses = [
    for (final one in accounts)
      if (one.type == AccountType.cash && fits(one)) one,
  ];
  return purses.length == 1 ? purses.single.id : null;
}

/// What each of two ways to pay paid, when the receipt prints two that make its
/// total (`CAP-007` acceptance 11). Empty otherwise.
List<ReceiptPayment> twoWays(ReceiptDraft? draft) => switch (draft?.paidWith) {
  [final one, final other]
      when one.amount.minor > 0 &&
          other.amount.minor > 0 &&
          one.amount + other.amount == draft!.total?.abs() =>
    [one, other],
  _ => const [],
};

/// What was read of a receipt, as the form of an entry (`SCR-005`). What was
/// not read stays empty.
EntryForm formOfReceipt(
  ReceiptDraft? draft, {
  required Account? account,
  required List<Payee> payees,
}) {
  final form = EntryForm(
    kind: EntryKind.expense,
    accountId: account?.id,
    amount: switch (draft?.total) {
      // The user holds the paper: it is no amount of the ledger to hide.
      final total? => TypedAmount.of(total, isKept: false),
      null => const TypedAmount(),
    },
    payee:
        switch (draft) {
          ReceiptDraft(payeeId: final id?) =>
            payees.where((payee) => payee.id == id).firstOrNull?.name,
          ReceiptDraft(shop: final shop?) => asShopName(shop),
          _ => null,
        } ??
        '',
    // Even that of today: it is what is printed, whenever it is saved.
    day: draft?.day,
  );
  if (draft == null || account == null) return form;
  return form.withCurrency(draft.currency, account);
}

/// The line of [order] with the discounts that are of it (`ENG-025` rule 15).
Set<int> withDiscounts(List<ReceiptItem> items, int order) => {
  order,
  for (final (at, item) in items.indexed)
    if (item.discountOf == order) at,
};

/// What the lines of [moved] take out of the main category (`CAP-011`): the sum
/// of each category they were moved to. A line is named by its order.
Map<String, Money> movedSums(
  List<ReceiptItem> items,
  Map<int, String> moved, {
  required Currency currency,
}) {
  final sums = <String, Money>{};
  for (final MapEntry(key: order, value: id) in moved.entries) {
    sums[id] = (sums[id] ?? Money.zero(currency)) + items[order].amount;
  }
  return sums;
}

/// The form with [sums] in other categories, and the rest in its own. Null when
/// they are worth more than the total, or a discount was moved without what it
/// was given on.
EntryForm? withMoved(
  EntryForm form,
  Map<String, Money> sums, {
  required Currency currency,
}) {
  final taken = sums.values.fold(Money.zero(currency), (a, b) => a + b);
  final rest = form.amount.money(currency) - taken;
  if (rest.isNegative || sums.values.any((sum) => sum.minor <= 0)) return null;
  final own = FormPart(
    amount: TypedAmount.of(rest, isKept: false),
    categoryId: form.categoryId,
    isGuess: form.isGuess,
    proposal: form.proposal,
    person: form.person,
  );
  // What was moved to the category of the rest is not another part.
  final same = sums[form.categoryId];
  return form.withParts([
    if (same != null)
      own.withAmount(TypedAmount.of(rest + same, isKept: false))
    else if (!rest.isZero)
      own,
    for (final MapEntry(key: id, value: sum) in sums.entries)
      if (id != form.categoryId)
        FormPart(
          amount: TypedAmount.of(sum, isKept: false),
          categoryId: id,
          person: form.person,
        ),
  ]);
}
