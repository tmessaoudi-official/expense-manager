/// ENG-042: what an event cost, in one currency, and what is left of it.
library;

import 'package:engines/src/fx/conversion.dart';
import 'package:engines/src/ledger/budget_line.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/ledger/month_result.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// When an event is, and what was planned for it.
final class EventTerms {
  new({
    required this.first,
    required this.last,
    required this.currency,
    this.planned,
  }) {
    if (last < first) throw ArgumentError.value(last, 'last', 'before $first');
    if (planned case final planned?) {
      if (planned.currency.code != currency.code || planned.minor <= 0) {
        throw ArgumentError.value(planned, 'planned', 'above zero, $currency');
      }
    }
  }

  final Day first;
  final Day last;
  final Currency currency;

  /// Above zero. Null when nothing was planned.
  final Money? planned;
}

/// What an event cost on a day.
final class EventCost {
  const new({
    required this.spent,
    required this.coming,
    required this.byCategory,
    required this.paid,
    required this.costs,
    required this.rates,
    required this.withoutRate,
    required this.isAbout,
    required this.left,
    required this.above,
    required this.perDay,
    required this.daysLeft,
  });

  final Money spent;

  /// What is dated after today.
  final Money coming;

  /// They add up to [spent]. Null is what has no category yet.
  final Map<String?, Money> byCategory;

  /// What was spent, in each currency it was typed in, the largest number of
  /// expenses first.
  final List<Money> paid;

  /// What each expense that has a known worth cost, by its identifier.
  final Map<String, Money> costs;

  /// What each other currency was converted at, by its code: one rate, or those
  /// of several days.
  final Map<String, List<AppliedRate>> rates;

  /// The entries that are in no sum for want of a rate.
  final Set<String> withoutRate;

  /// Rests on a rate, or on an amount the bank may still change.
  final bool isAbout;

  /// Null when nothing was planned, or when it is over.
  final Money? left;

  /// By how much it is more than what was planned.
  final Money? above;

  /// What is left for each of the [daysLeft]. Null when none of them is there,
  /// or nothing is left.
  final Money? perDay;

  /// From today, or from the first day when that is later, to the last one.
  final int daysLeft;
}

/// What the [entries] of an event, their fees among them, cost in its currency.
EventCost costOfEvent(
  EventTerms terms,
  Iterable<MonthEntry> entries, {
  required Iterable<FxRate> rates,
  required Day today,
}) {
  final into = terms.currency;
  final zero = Money.zero(into);
  var (spent, coming, isAbout) = (zero, zero, false);
  final byCategory = <String?, Money>{};
  final paid = <String, ({int count, Money sum})>{};
  final costs = <String, Money>{};
  final used = <String, List<AppliedRate>>{};
  final withoutRate = <String>{};
  for (final entry in entries) {
    final isThere = entry.day <= today;
    if (isThere) {
      final typed = _partsOf(
        entry,
        entry.original?.currency ?? entry.currency,
        CountBasis.originalAmount,
      );
      if (typed.isKnown) {
        final code = typed.sum.currency.code;
        final before = paid[code];
        paid[code] = (
          count: (before?.count ?? 0) + 1,
          sum: before == null ? typed.sum : before.sum + typed.sum,
        );
      }
    }
    final isTypedIn =
        entry.currency.code != into.code &&
        entry.original?.currency.code == into.code;
    final own = isTypedIn
        ? _partsOf(entry, into, CountBasis.originalAmount)
        : _partsOf(entry, entry.currency, CountBasis.accountAmount);
    withoutRate.addAll(own.withoutRate);
    if (!own.isKnown) continue;
    final Map<String?, Money> parts;
    switch (convert(own.sum, into, rates: rates, day: entry.day)) {
      case Converted(:final money, :final rate):
        if (rate != null && !own.sum.isZero) {
          isAbout = true;
          final sofar = used[entry.currency.code] ??= [];
          if (!sofar.any((one) => one.value == rate.value)) sofar.add(rate);
        }
        final shares = money.isZero || own.sum.isZero
            ? [for (final _ in own.parts.keys) zero]
            : rate == null
            ? [for (final part in own.parts.values) part]
            : money.allocate([
                for (final part in own.parts.values)
                  part.minor, // one currency: they are shares
              ]);
        parts = {
          for (final (index, category) in own.parts.keys.indexed)
            category: shares[index],
        };
      case Unconverted():
        if (!own.sum.isZero) {
          withoutRate.add(entry.id);
          continue;
        }
        parts = {for (final category in own.parts.keys) category: zero};
    }
    if (own.isEstimated) isAbout = true;
    final cost = Money.sum(parts.values, into);
    costs[entry.id] = cost;
    if (!isThere) {
      coming += cost;
      continue;
    }
    spent += cost;
    for (final MapEntry(key: category, value: part) in parts.entries) {
      byCategory[category] = (byCategory[category] ?? zero) + part;
    }
  }
  final from = today > terms.first ? today : terms.first;
  final daysLeft = from > terms.last ? 0 : terms.last.daysSince(from) + 1;
  final rest = switch (terms.planned) {
    final planned? => planned - spent - coming,
    null => null,
  };
  return EventCost(
    spent: spent,
    coming: coming,
    byCategory: byCategory,
    paid: [
      for (final one
          in paid.values.toList()..sort((a, b) {
            final most = b.count.compareTo(a.count);
            return most != 0
                ? most
                : a.sum.currency.code.compareTo(b.sum.currency.code);
          }))
        one.sum,
    ],
    costs: costs,
    rates: used,
    withoutRate: withoutRate,
    isAbout: isAbout,
    left: rest == null || rest.isNegative ? null : rest,
    above: rest != null && rest.isNegative ? rest.abs() : null,
    perDay: rest == null || rest.isNegative || rest.isZero || daysLeft == 0
        ? null
        : Money(rest.minor ~/ daysLeft, into), // one currency: the event's
    daysLeft: daysLeft,
  );
}

/// What each category takes of [entry] in [currency], once what came back is
/// taken off.
({
  Map<String?, Money> parts,
  Money sum,
  bool isKnown,
  bool isEstimated,
  Set<String> withoutRate,
})
_partsOf(MonthEntry entry, Currency currency, CountBasis basis) {
  final parts = <String?, Money>{};
  final withoutRate = <String>{};
  var isEstimated = false;
  for (final category in {for (final part in entry.parts) part.categoryId}) {
    for (final one in spendingOf(
      [entry],
      categories: {category},
      currency: currency,
      basis: basis,
    )) {
      parts[category] = one.amount;
      withoutRate.addAll(one.withoutRate);
      if (one.isEstimated) isEstimated = true;
    }
  }
  return (
    parts: parts,
    sum: Money.sum(parts.values, currency),
    isKnown: parts.isNotEmpty && !withoutRate.contains(entry.id),
    isEstimated: isEstimated,
    withoutRate: withoutRate,
  );
}
