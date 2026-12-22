import 'package:engines/src/fx/conversion.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// Amounts of several currencies seen in one (`CUR-004`), for display only.
/// Every figure made from it says "combined, at" and shows [rates].
final class Combined {
  const new({required this.total, required this.leftOut, required this.rates});

  final Money total;

  /// How many amounts have no rate and are not in [total]. One of zero is worth
  /// zero in every currency.
  final int leftOut;

  /// What each other currency was converted at, by its code.
  final Map<String, AppliedRate> rates;
}

Combined combine(
  Iterable<Money> amounts,
  Currency into, {
  required Iterable<FxRate> rates,
  required Day day,
}) {
  final converted = <Money>[];
  final used = <String, AppliedRate>{};
  var leftOut = 0;
  for (final amount in amounts) {
    switch (convert(amount, into, rates: rates, day: day)) {
      case Converted(:final money, :final rate):
        converted.add(money);
        if (rate != null) used[amount.currency.code] = rate;
      case Unconverted():
        if (!amount.isZero) leftOut++;
    }
  }
  return Combined(
    total: Money.sum(converted, into),
    leftOut: leftOut,
    rates: used,
  );
}
