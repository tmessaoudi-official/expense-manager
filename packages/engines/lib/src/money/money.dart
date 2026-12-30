import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/exact.dart';

/// Two amounts of different currencies met where only one may be.
final class CurrencyMismatch extends Error {
  new(this.first, this.second);

  final Currency first;
  final Currency second;

  @override
  String toString() =>
      '$first and $second cannot be added or compared: convert one first';
}

/// A whole number of minor units and its currency (`FND-002`).
///
/// It has no way to become a floating-point number, on purpose.
final class Money implements Comparable<Money> {
  const new(this.minor, this.currency);

  const new zero(this.currency) : minor = 0;

  /// The sum of [amounts], all in [currency]. An empty list gives zero.
  factory sum(Iterable<Money> amounts, Currency currency) =>
      amounts.fold(Money.zero(currency), (total, amount) => total + amount);

  final int minor;
  final Currency currency;

  bool get isZero => minor == 0;
  bool get isNegative => minor < 0;

  Money operator +(Money other) =>
      _of(BigInt.from(minor) + BigInt.from(_same(other).minor));
  Money operator -(Money other) =>
      _of(BigInt.from(minor) - BigInt.from(_same(other).minor));
  Money operator -() => _of(-BigInt.from(minor));
  Money abs() => isNegative ? -this : this;

  bool operator <(Money other) => compareTo(other) < 0;
  bool operator <=(Money other) => compareTo(other) <= 0;
  bool operator >(Money other) => compareTo(other) > 0;
  bool operator >=(Money other) => compareTo(other) >= 0;

  @override
  int compareTo(Money other) => minor.compareTo(_same(other).minor);

  /// [part] of each [of] of it, an exact half to the even one.
  Money share(int part, int of) => _of(
    divideHalfToEven(BigInt.from(minor) * BigInt.from(part), BigInt.from(of)),
  );

  /// [parts] equal parts that add up exactly.
  List<Money> split(int parts) => allocate(List.filled(parts, 1));

  /// Parts in proportion to [weights] that add up exactly. What rounding
  /// leaves goes one unit at a time to the largest remainders, the first part
  /// winning a tie (`ENG-002` rule 8).
  List<Money> allocate(List<int> weights) {
    if (weights.any((weight) => weight < 0)) {
      throw ArgumentError.value(weights, 'weights', 'none may be negative');
    }
    final total = weights.fold(BigInt.zero, (sum, w) => sum + BigInt.from(w));
    if (total == BigInt.zero) {
      throw ArgumentError.value(weights, 'weights', 'at least one must count');
    }
    final whole = BigInt.from(minor).abs();
    final shares = [for (final w in weights) whole * BigInt.from(w) ~/ total];
    final remainders = [
      for (final w in weights) whole * BigInt.from(w) % total,
    ];
    final left = whole - shares.fold(BigInt.zero, (sum, s) => sum + s);
    final order = List.generate(weights.length, (i) => i)
      ..sort((a, b) {
        final byRemainder = remainders[b].compareTo(remainders[a]);
        return byRemainder != 0 ? byRemainder : a.compareTo(b);
      });
    for (final i in order.take(left.toInt())) {
      shares[i] += BigInt.one;
    }
    return [for (final share in shares) _of(isNegative ? -share : share)];
  }

  Money _same(Money other) {
    if (other.currency.code != currency.code) {
      throw CurrencyMismatch(currency, other.currency);
    }
    return other;
  }

  Money _of(BigInt value) => Money(checkedInt(value), currency);

  @override
  bool operator ==(Object other) =>
      other is Money &&
      other.minor == minor &&
      other.currency.code == currency.code;

  @override
  int get hashCode => Object.hash(minor, currency.code);

  /// For logs and tests. A screen uses `formatMoney`.
  @override
  String toString() => '$minor minor units of $currency';
}
