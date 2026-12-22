import 'package:decimal/decimal.dart';

import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// Where a rate comes from: the Tunisian central bank, the European Central
/// Bank, a blend of several, or the user.
enum FxProvider { bct, ecb, blend, user }

/// A stored rate: units of [quote] for one unit of [base].
final class FxRate {
  new({
    required this.base,
    required this.quote,
    required this.value,
    required this.day,
    required this.provider,
  }) {
    if (value <= Decimal.zero) {
      throw ArgumentError.value(value, 'value', 'a rate is above zero');
    }
  }

  final Currency base;
  final Currency quote;
  final Decimal value;
  final Day day;
  final FxProvider provider;

  bool _links(Currency a, Currency b) =>
      (base.code == a.code && quote.code == b.code) ||
      (base.code == b.code && quote.code == a.code);
}

/// The rate chosen for a pair and a day, kept as an exact fraction so that the
/// opposite direction divides and nothing is rounded on the way.
final class AppliedRate {
  new _({
    required this._numerator,
    required this._denominator,
    required this.day,
    required this.ageInDays,
    required this.provider,
    required this.isDerived,
    required this.isIndicative,
  });

  /// Units of the target for one unit of the source.
  final BigInt _numerator;
  final BigInt _denominator;

  final Day day;
  final int ageInDays;
  final FxProvider provider;

  /// Computed from two rates through a third currency.
  final bool isDerived;

  /// Rests on a blended rate, at least in part.
  final bool isIndicative;

  bool get isCarriedForward => ageInDays > 0;

  AppliedRate _then(AppliedRate next) => AppliedRate._(
    numerator: _numerator * next._numerator,
    denominator: _denominator * next._denominator,
    day: day,
    ageInDays: ageInDays,
    provider: provider == next.provider ? provider : FxProvider.blend,
    isDerived: true,
    isIndicative: isIndicative || next.isIndicative,
  );

  Money _apply(Money source, Currency target) {
    final numerator =
        BigInt.from(source.minor) *
        _numerator *
        powerOfTen(target.storageExponent);
    final denominator =
        _denominator * powerOfTen(source.currency.storageExponent);
    return Money(checkedInt(divideHalfToEven(numerator, denominator)), target);
  }
}

/// A converted amount, for display only: never written to a transaction.
sealed class Conversion {
  const new();
}

final class Converted extends Conversion {
  const new(this.money, this.rate);

  final Money money;

  /// Null when both currencies are the same.
  final AppliedRate? rate;
}

/// No rate is known. The amount stays out of converted totals.
final class Unconverted extends Conversion {
  const new(this.source);

  final Money source;
}

Conversion convert(
  Money source,
  Currency target, {
  required Iterable<FxRate> rates,
  required Day day,
}) {
  if (source.currency.code == target.code) return Converted(source, null);
  final rate = selectRate(
    from: source.currency,
    to: target,
    rates: rates,
    day: day,
  );
  if (rate == null) return Unconverted(source);
  return Converted(rate._apply(source, target), rate);
}

const _euro = 'EUR';
const _dinar = 'TND';

/// The rate of `ENG-002` rules 4 and 5, or null.
AppliedRate? selectRate({
  required Currency from,
  required Currency to,
  required Iterable<FxRate> rates,
  required Day day,
}) {
  // Taken from every rate: a currency does not stop being an official one on
  // the days its rate is missing, and a blend never takes the official place.
  final official = {
    _euro,
    for (final rate in rates)
      if (rate.provider == FxProvider.ecb) ...{rate.base.code, rate.quote.code},
  };
  final known = rates.where((rate) => rate.day <= day).toList();
  final own = _pinned(from, to, known, day, official);
  if (own != null) return own;
  for (final through in [_euro, _dinar]) {
    if (from.code == through || to.code == through) continue;
    final middle = Currency.of(through);
    final derived = _through(middle, known, (rates) {
      final first = _pinned(from, middle, rates, day, official);
      final second = _pinned(middle, to, rates, day, official);
      return (first, second);
    });
    if (derived != null) return derived;
  }
  return null;
}

/// The rate of the pair's own provider: the day itself, else the latest before.
AppliedRate? _pinned(
  Currency a,
  Currency b,
  List<FxRate> rates,
  Day day,
  Set<String> official,
) {
  final codes = {a.code, b.code};
  if (codes.contains(_dinar)) {
    return _latest(a, b, rates, FxProvider.bct, day);
  }
  if (!official.containsAll(codes)) {
    return _latest(a, b, rates, FxProvider.blend, day);
  }
  if (codes.contains(_euro)) return _latest(a, b, rates, FxProvider.ecb, day);
  final euro = Currency.of(_euro);
  return _through(
    euro,
    rates,
    (rates) => (
      _latest(a, euro, rates, FxProvider.ecb, day),
      _latest(euro, b, rates, FxProvider.ecb, day),
    ),
  );
}

/// Joins two rates of the same day. When their latest days differ, both are
/// looked for again at the earlier one: two halves of different days would be
/// the rate of no day at all.
AppliedRate? _through(
  Currency middle,
  List<FxRate> rates,
  (AppliedRate?, AppliedRate?) Function(List<FxRate>) halves,
) {
  var usable = rates;
  while (true) {
    final (first, second) = halves(usable);
    if (first == null || second == null) return null;
    if (first.day == second.day) return first._then(second);
    final earlier = first.day < second.day ? first.day : second.day;
    usable = usable.where((rate) => rate.day <= earlier).toList();
  }
}

AppliedRate? _latest(
  Currency from,
  Currency to,
  List<FxRate> rates,
  FxProvider provider,
  Day day,
) {
  FxRate? best;
  for (final rate in rates) {
    if (rate.provider != provider || !rate._links(from, to)) continue;
    // Of one day, the rate stored in the direction asked: the opposite one may
    // have been rounded.
    if (best == null ||
        rate.day > best.day ||
        rate.day == best.day && rate.base.code == from.code) {
      best = rate;
    }
  }
  if (best == null) return null;
  final value = best.value.toRational();
  final forward = best.base.code == from.code;
  return AppliedRate._(
    numerator: forward ? value.numerator : value.denominator,
    denominator: forward ? value.denominator : value.numerator,
    day: best.day,
    ageInDays: day.daysSince(best.day),
    provider: provider,
    isDerived: false,
    isIndicative: provider == FxProvider.blend,
  );
}
