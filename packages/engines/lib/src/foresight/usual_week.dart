/// What a pocket usually spends in a week, bills left out (`ENG-016` rules 3,
/// 4 and 6 to 8).
library;

import 'package:engines/src/ledger/month_result.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// A purchase that no bill explains, above zero. What was paid back is off.
typedef FreeSpend = ({String id, Day day, Money amount});

/// What the [entries] of one [currency] hold of spending that is not planned.
/// Those in [leftOut] are not: they settled a date of a series, or are of an
/// account whose money is not to be spent. An occasional one is out as well
/// when [isWithoutOccasional].
List<FreeSpend> variableOf(
  Iterable<MonthEntry> entries, {
  required Currency currency,
  required Set<String> leftOut,
  bool isWithoutOccasional = true,
}) {
  final all = <FreeSpend>[];
  for (final one in entries) {
    if (one.currency.code != currency.code ||
        !one.isKnown ||
        !one.isOut ||
        leftOut.contains(one.id) ||
        (isWithoutOccasional && one.isOccasional)) {
      continue;
    }
    final paid = -Money.sum(one.parts.map((part) => part.amount), currency);
    final back = one.repaid?.sum?.back;
    all.add((
      id: one.id,
      day: one.day,
      amount: back == null ? paid : paid - back,
    ));
  }
  return all;
}

sealed class Week {
  const new({required this.weeks, required this.purchases});

  /// The [variable] spending of the last weeks that are over, since the first
  /// entry of the ledger, on the day [since]. A week begins on [weekStart], 1
  /// for Monday to 7 for Sunday.
  static Week of(
    Iterable<FreeSpend> variable, {
    required Currency currency,
    required Day? since,
    required Day today,
    required int weekStart,
  }) {
    final thisWeek = today.addDays(-((today.weekday - weekStart) % 7));
    // The first week is whole when the ledger begins with it.
    final whole = since == null ? 0 : thisWeek.daysSince(since) ~/ 7;
    final weeks = whole.clamp(0, mostWeeks);
    final first = thisWeek.addDays(-7 * weeks);
    final totals = List.filled(weeks, Money.zero(currency));
    var purchases = 0;
    for (final one in variable) {
      if (one.day < first || one.day >= thisWeek) continue;
      totals[one.day.daysSince(first) ~/ 7] += one.amount;
      purchases++;
    }
    if (weeks < enoughWeeks || purchases < enoughPurchases) {
      return Learning(weeks: weeks, purchases: purchases);
    }
    // More was given back than spent: nothing was spent.
    final sorted = [
      for (final total in totals)
        if (total.isNegative) Money.zero(currency) else total,
    ]..sort();
    // One week out of the ordinary, on each side, is not what is usual.
    final edge = weeks == mostWeeks ? 1 : 0;
    return UsualWeek(
      weeks: weeks,
      purchases: purchases,
      low: sorted[edge],
      high: sorted[weeks - 1 - edge],
      typical: Money(
        checkedInt(
          divideHalfToEven(
            BigInt.from(sorted[(weeks - 1) ~/ 2].minor) +
                BigInt.from(sorted[weeks ~/ 2].minor),
            BigInt.two,
          ),
        ),
        currency,
      ),
    );
  }

  static const mostWeeks = 8;
  static const enoughWeeks = 4;
  static const enoughPurchases = 20;

  /// What it rests on.
  final int weeks;
  final int purchases;
}

/// Too little is known. There is no figure, and no guess.
final class Learning extends Week {
  const new({required super.weeks, required super.purchases});
}

final class UsualWeek extends Week {
  const new({
    required super.weeks,
    required super.purchases,
    required this.typical,
    required this.low,
    required this.high,
  });

  /// The median.
  final Money typical;
  final Money low;
  final Money high;
}
