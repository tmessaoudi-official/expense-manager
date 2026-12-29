import 'package:engines/src/fx/conversion.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/time/day.dart';

/// What another currency of the budget is seen at (`BUD-005`): what the user
/// declared, or the average of a period.
typedef PlanningRate = ({AppliedRate rate, bool isDeclared});

/// The mean of the reference rates of each day from the [first] to the [last].
/// A day before the first rate that is known does not count. Null when none
/// does.
AppliedRate? averageRate({
  required Currency from,
  required Currency to,
  required Iterable<FxRate> rates,
  required Day first,
  required Day last,
}) {
  final daily = [
    for (var day = first; day <= last; day = day.addDays(1))
      ?selectRate(from: from, to: to, rates: rates, day: day),
  ];
  if (daily.isEmpty) return null;
  final providers = {for (final rate in daily) rate.provider};
  final sum = daily
      .map((rate) => rate.value.toRational())
      .reduce((sum, value) => sum + value);
  return AppliedRate.of(
    FxRate(
      base: from,
      quote: to,
      value: significant(
        sum.numerator,
        sum.denominator * BigInt.from(daily.length),
      ),
      day: last,
      provider: providers.length == 1 ? providers.single : FxProvider.blend,
      kind: daily.any((rate) => rate.isDerived) ? RateKind.derived : null,
    ),
    from: from,
    day: last,
  );
}
