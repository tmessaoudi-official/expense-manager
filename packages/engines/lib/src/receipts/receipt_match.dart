import 'package:engines/src/imports/bank_label.dart';
import 'package:engines/src/ledger/entry.dart';
import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// How far, in days, the bank may date a purchase before and after its receipt.
const ({int before, int after}) receiptReach = (before: 1, after: 3);

/// A payment of the ledger that may be the purchase of a receipt, and what it
/// paid when it is not all of it: another account paid the rest.
typedef PaidAlready = ({Payment entry, Money? part});

/// Those of [known] that may be the purchase of [total] that a receipt of [day]
/// shows, the likeliest first (`ENG-006` rule 9): what names the [shop] of the
/// receipt, then what paid all of it, then the nearest in days. Only the user
/// can say which.
///
/// [ways] is what each way to pay that is printed paid, as
/// `ReceiptDraft.paidWith` gives it: with two that make the total, the bank
/// shows one of them only.
List<PaidAlready> paidAlready(
  Iterable<Payment> known, {
  required Day day,
  required Money total,
  String? shop,
  List<Money> ways = const [],
}) {
  final parts = switch (ways) {
    [final one, final other]
        when one + other == total && one.minor > 0 && other.minor > 0 =>
      {one, other},
    _ => const <Money>{},
  };
  final spent = -total;
  final shopWords = placeWords(shop ?? '');
  bool isOfShop(Payment one) => [
    ?one.payee,
    ?one.rawText,
  ].any((name) => isSamePlace(shopWords, placeWords(name)));
  int gap(Payment one) => one.day.daysSince(day);
  bool isAll(Payment one) =>
      one.amount == spent || one.foreign?.original == spent;
  // One that is shared, or that waits for its rate, is a purchase of its own.
  bool isPart(Payment one) =>
      one.cover == null && one.foreign == null && parts.contains(-one.amount);
  final fits = [
    for (final one in known)
      if (one.feeOfId == null &&
          (isAll(one) || isPart(one)) &&
          gap(one) >= -receiptReach.before &&
          gap(one) <= receiptReach.after)
        (
          entry: one,
          part: isAll(one) ? null : -one.amount,
          isOfShop: isOfShop(one),
        ),
  ];
  return [
    for (final fit
        in fits..sort((a, b) {
          if (a.isOfShop != b.isOfShop) return a.isOfShop ? -1 : 1;
          final isWhole = a.part == null;
          if (isWhole != (b.part == null)) return isWhole ? -1 : 1;
          final days = gap(a.entry).abs() - gap(b.entry).abs();
          return days != 0
              ? days
              : (a.entry.id ?? '').compareTo(b.entry.id ?? '');
        }))
      (entry: fit.entry, part: fit.part),
  ];
}

final _notLetters = RegExp(r'[^\p{L}]+', unicode: true);

/// The name under which a way to pay is remembered, as receipts print it:
/// "Titres-Restaurant 1234" and "TITRESRESTAURANT" are one (`CAP-007`
/// acceptance 11), for a reader loses spaces. Empty when no letter is in it.
String paymentNameKey(String label) =>
    foldName(label).toUpperCase().replaceAll(_notLetters, '');
