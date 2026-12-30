/// Amounts that nobody knows before their day (`ENG-035`).
library;

import 'package:engines/src/insights/typical.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/series/expected.dart';
import 'package:engines/src/series/series.dart';
import 'package:engines/src/time/day.dart';

/// A date whose amount is asked for: on its day, or on the one it was put off
/// to. The estimate is what it does to the balance of its account until then,
/// below zero for a bill. Null when it does nothing. An entry that may be the
/// one is asked about first.
typedef ToCheck = ({
  DueDate date,
  Day askedOn,
  Settlement? maybe,
  Estimate? estimate,
});

/// What is counted while nobody told the amount, and with care: the least of an
/// income, the most of a bill.
typedef Estimate = ({Money usual, Money careful});

/// How long after its day an entry can still be asked about.
const daysMaybe = 30;

/// Which entry stands for which date, so that none stands for two (rule 7). A
/// date that has one keeps one, whatever the next ones need.
final class Stood {
  /// What may be each date, by the entry that stands for it.
  final _by = <String, List<String>>{};

  /// Whether one of the entries that [fit] a date can stand for it, when need
  /// be once another date moved to one that fits it as well.
  bool takes(List<String> fit) => _takes(fit, {});

  bool _takes(List<String> fit, Set<String> seen) {
    for (final id in fit) {
      if (!seen.add(id)) continue;
      final other = _by[id];
      if (other == null || _takes(other, seen)) {
        _by[id] = fit;
        return true;
      }
    }
    return false;
  }
}

/// The dates of a series that wait for their amount [today] (rules 1 to 3 and
/// 7), from all its [dates]. The [free] payments settle nothing.
/// [provenOn] gives the last day that the account was counted, or its statement
/// confirmed, or before which its opening balance holds everything. [codeOf]
/// gives the currency of an account. An income that the user is not [isSure] of
/// is asked for, and not counted. The bill is of the category [categoryId].
/// An entry takes the place of one estimate: [stood], which all the series
/// share, says which.
List<ToCheck> toCheck(
  Iterable<DueDate> dates, {
  required Day today,
  required Map<Day, Day> putOff,
  required String? Function(String accountId) codeOf,
  required bool isCounted,
  required bool isSure,
  Iterable<Settlement> free = const [],
  Stood? stood,
  Day? Function(String accountId)? provenOn,
  String? categoryId,
}) {
  final standing = stood ?? Stood();
  ToCheck? one(DueDate date) {
    if (!date.isOpen || !date.series.isAsked(date.day)) return null;
    final later = putOff[date.day];
    final isLater = later != null && later > date.day;
    final askedOn = isLater ? later : date.day;
    if (askedOn > today) return null;
    final isIncome = date.series.isIncome;
    final fit = _fitting(date, free, categoryId);
    final proven = provenOn?.call(date.terms.accountId);
    final counts =
        isCounted &&
        !isLater &&
        (proven == null || proven < date.day) &&
        (isSure || !isIncome) &&
        codeOf(date.terms.accountId) == date.price.currency.code &&
        // The last one: only an estimate that would count gives its place.
        !standing.takes([for (final one in fit) one.id]);
    final careful = date.terms.carefulOn(date.day);
    return (
      date: date,
      askedOn: askedOn,
      maybe: fit.firstOrNull,
      estimate: !counts
          ? null
          : isIncome
          ? (usual: date.price, careful: careful)
          : (usual: -date.price, careful: -careful),
    );
  }

  return [for (final date in dates) ?one(date)];
}

/// Those of the [free] ones that the user may have meant, the nearest first.
List<Settlement> _fitting(
  DueDate date,
  Iterable<Settlement> free,
  String? categoryId,
) {
  int away(Settlement one) => one.day.daysSince(date.day).abs();
  final terms = date.terms;
  final found = <Settlement>[];
  for (final one in free) {
    final late = one.day.daysSince(date.day);
    if (one.accountId != terms.accountId ||
        one.toAccountId != null ||
        one.isIncome != date.series.isIncome ||
        late < -daysEarly ||
        late > daysMaybe ||
        date.series.refused.contains(one.id)) {
      continue;
    }
    if (one.payeeId != terms.payeeId &&
        !((one.isIncome ||
                categoryId != null && one.categoryId == categoryId) &&
            date.series.expectedOn(date.day).takes(one))) {
      continue;
    }
    // As near, the one that came first stays first.
    final at = found.indexWhere((other) => away(one) < away(other));
    found.insert(at < 0 ? found.length : at, one);
  }
  return found;
}

/// How many checked amounts a better usual one needs, and how many of the last
/// ones it rests on at most.
const leastChecked = 3;
const mostChecked = 6;

/// How far it is from the usual one, in hundredths of a percent, to be said.
const leastAwayBp = 300;

/// The amount that would have been a better guess, and the payments of which
/// it is the middle.
typedef BetterUsual = ({Money before, Money now, List<DueDate> of});

/// What the last checked payments say of the usual amount (rule 6). Null when
/// there is nothing to tell. [dates] are all those of a series.
BetterUsual? betterUsual(Iterable<DueDate> dates, {required Day today}) {
  final next = firstOpen(dates, today: today);
  if (next == null) return null;
  final terms = next.terms;
  if (!terms.isAmountVariable ||
      terms.toAccountId != null ||
      terms.isTrialOn(next.day)) {
    return null;
  }
  final checked = [
    for (final date in dates)
      if (date.day < next.day && date.day >= terms.from && !date.isInTrial)
        if (date.charged != null) date,
  ];
  final last = checked.length > mostChecked
      ? checked.sublist(checked.length - mostChecked)
      : checked;
  return switch (Usual.of([
    for (final date in last) date.charged!,
  ], enough: leastChecked)) {
    Typical(median: final now)
        when !now.isZero &&
            priceChangeBp(now, terms.price)!.abs() >= leastAwayBp =>
      (before: terms.price, now: now, of: last),
    _ => null,
  };
}
