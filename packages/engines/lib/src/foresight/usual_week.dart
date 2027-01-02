/// What a pocket usually spends in a week, bills left out (`ENG-016` rules 3,
/// 4 and 6 to 8).
library;

import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/ledger/month_result.dart';
import 'package:engines/src/ledger/repayment.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// A purchase that no bill explains, above zero. What was paid back is off.
typedef FreeSpend = ({String id, Day day, Money amount, bool isOccasional});

/// What the [entries] of one [currency] hold of spending that is not planned.
/// Those in [leftOut] are not: they settled a date of a series, or are of an
/// account whose money is not to be spent. The parts in one of the categories
/// [without] are left out as well, null for what has none.
List<FreeSpend> variableOf(
  Iterable<MonthEntry> entries, {
  required Currency currency,
  required Set<String> leftOut,
  Set<String?> without = const {},
}) {
  final all = <FreeSpend>[];
  for (final one in entries) {
    if (one.currency.code != currency.code ||
        !one.isKnown ||
        !one.isOut ||
        leftOut.contains(one.id)) {
      continue;
    }
    final mine = [
      for (final (:categoryId, kind: _, :cost) in _costs(one))
        if (!without.contains(categoryId)) cost,
    ];
    if (mine.isEmpty) continue;
    all.add((
      id: one.id,
      day: one.day,
      amount: Money.sum(mine, currency),
      isOccasional: one.isOccasional,
    ));
  }
  return all;
}

/// What each part of a purchase cost, without what came back. One that was made
/// before the days that were read has none.
Iterable<({String? categoryId, CategoryKind? kind, Money cost})> _costs(
  MonthEntry entry,
) sync* {
  final paid = [for (final part in entry.parts) part.amount];
  final back = entry.repaid?.sum?.back;
  final cost = back == null || paid.isEmpty ? paid : lessBack(paid, back);
  for (final (index, (amount: _, :kind, :categoryId, original: _))
      in entry.parts.indexed) {
    yield (categoryId: categoryId, kind: kind, cost: -cost[index]);
  }
}

/// What the [entries] of one [currency] spend, category by category, above
/// zero. What has no known amount is not there.
List<({String? categoryId, Money cost, bool isOccasional})> costsOf(
  Iterable<MonthEntry> entries, {
  required Currency currency,
}) => [
  for (final one in entries)
    if (one.currency.code == currency.code && one.isKnown)
      for (final (:categoryId, :kind, :cost) in _costs(one))
        if (kind == .expense || kind == null && one.isOut)
          (categoryId: categoryId, cost: cost, isOccasional: one.isOccasional),
];

sealed class Week {
  const new({
    required this.weeks,
    required this.purchases,
    required this.occasional,
  });

  /// The [variable] spending of the last weeks that are over, since the first
  /// entry of the ledger, on the day [since]. A week begins on [weekStart], 1
  /// for Monday to 7 for Sunday. Occasional expenses are out of it when
  /// [isWithoutOccasional] (rule 8). Under [enough] purchases there is no
  /// figure.
  static Week of(
    Iterable<FreeSpend> variable, {
    required Currency currency,
    required Day? since,
    required Day today,
    required int weekStart,
    bool isWithoutOccasional = true,
    int enough = enoughPurchases,
  }) {
    final (:weeks, :first, :thisWeek) = lookedAtOn(
      today,
      since: since,
      weekStart: weekStart,
    );
    final totals = List.filled(weeks, Money.zero(currency));
    var purchases = 0;
    var occasional = Money.zero(currency);
    for (final one in variable) {
      if (one.day < first || one.day >= thisWeek) continue;
      if (isWithoutOccasional && one.isOccasional) {
        occasional += one.amount;
        continue;
      }
      totals[one.day.daysSince(first) ~/ 7] += one.amount;
      purchases++;
    }
    if (weeks < enoughWeeks || purchases < enough) {
      return Learning(
        weeks: weeks,
        purchases: purchases,
        occasional: occasional,
      );
    }
    // More was given back than spent: nothing was spent.
    final sorted = [
      for (final total in totals)
        if (total.isNegative) Money.zero(currency) else total,
    ]..sort();
    // One week out of the ordinary, on each side, is not what is usual.
    final edge = weeks == mostWeeks ? 1 : 0;
    final middle = sorted[(weeks - 1) ~/ 2] + sorted[weeks ~/ 2];
    return UsualWeek(
      weeks: weeks,
      purchases: purchases,
      occasional: occasional,
      low: sorted[edge],
      high: sorted[weeks - 1 - edge],
      typical: Money(
        checkedInt(divideHalfToEven(BigInt.from(middle.minor), BigInt.two)),
        middle.currency,
      ),
    );
  }

  /// The weeks that are looked at: how many, the first day of them, and that
  /// of this week, which is not over.
  static ({int weeks, Day first, Day thisWeek}) lookedAtOn(
    Day today, {
    required Day? since,
    required int weekStart,
  }) {
    final thisWeek = today.addDays(-((today.weekday - weekStart) % 7));
    // The first week is whole when the ledger begins with it.
    final whole = since == null ? 0 : thisWeek.daysSince(since) ~/ 7;
    final weeks = whole.clamp(0, mostWeeks);
    return (
      weeks: weeks,
      first: thisWeek.addDays(-7 * weeks),
      thisWeek: thisWeek,
    );
  }

  static const mostWeeks = 8;
  static const enoughWeeks = 4;
  static const enoughPurchases = 20;

  /// What it rests on.
  final int weeks;
  final int purchases;

  /// What was left out of these weeks because it does not come back.
  final Money occasional;
}

/// Too little is known. There is no figure, and no guess.
final class Learning extends Week {
  const new({
    required super.weeks,
    required super.purchases,
    required super.occasional,
  });
}

final class UsualWeek extends Week {
  const new({
    required super.weeks,
    required super.purchases,
    required super.occasional,
    required this.typical,
    required this.low,
    required this.high,
  });

  /// The median.
  final Money typical;
  final Money low;
  final Money high;
}
