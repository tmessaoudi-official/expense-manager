/// ENG-016: what is usual, and what is not.
library;

import 'package:engines/src/money/money.dart';

/// What the earlier amounts of one payee say (`ENG-016` rules 4 to 6).
sealed class Usual {
  const new(this.count);

  /// How many amounts it rests on.
  final int count;

  /// [earlier] are amounts of one currency, without the one that is judged.
  /// Below [enough] of them there is no typical value, and no guess.
  static Usual of(Iterable<Money> earlier, {int enough = enoughPayments}) {
    final amounts = [...earlier]..sort();
    return amounts.length < enough || amounts.isEmpty
        ? NotEnough(amounts.length, enough)
        : Typical._(amounts);
  }

  /// The payments that one payee needs.
  static const enoughPayments = 6;

  /// How many of the last ones count, at most: what was usual years ago says
  /// little of a price today.
  static const mostPayments = 50;
}

final class NotEnough extends Usual {
  const new(super.count, this.needed);

  final int needed;
}

/// The median and the median absolute deviation, in whole numbers all along:
/// the first is kept twice as large, the second four times.
final class Typical extends Usual {
  factory _(List<Money> amounts) {
    final twice = _middles([for (final one in amounts) one.minor]);
    final spread = _middles(
      [
        for (final one in amounts)
          (2 * one.minor - twice).abs(), // one currency: they were sorted
      ]..sort(),
    );
    return ._of(
      amounts.length,
      Money((twice + twice.sign) ~/ 2, amounts.first.currency),
      twice,
      spread,
    );
  }

  const new _of(super.count, this.median, this._twice, this._spread);

  /// Rounded to a whole minor unit, for the eye only.
  final Money median;
  final int _twice;
  final int _spread;

  /// The sum of the two in the middle, or twice the one that is.
  static int _middles(List<int> sorted) =>
      sorted[(sorted.length - 1) ~/ 2] + sorted[sorted.length ~/ 2];

  /// Rule 2: more than 3,5 scaled deviations away, `|x − median| × 0,6745 ÷
  /// MAD > 3,5`; when all the others are alike, more than half of the median.
  bool isUnusual(Money amount) {
    final compared = amount - Money.zero(median.currency);
    final away = BigInt.from(
      2 * compared.minor - _twice, // one currency: refused just before
    ).abs();
    return _spread == 0
        ? away * BigInt.two > BigInt.from(_twice).abs()
        : away * BigInt.from(1349) > BigInt.from(_spread) * BigInt.from(3500);
  }

  /// The same, and it cost at least a quarter more. Where prices hardly move, a
  /// few cents are already unusual, and nobody wants to hear of them.
  bool isMuchMore(Money amount) =>
      isUnusual(amount) &&
      BigInt.from(8) * BigInt.from(amount.minor) >=
          BigInt.from(5) * BigInt.from(_twice);
}
