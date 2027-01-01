/// What a bill cost through time (`ENG-045`).
library;

import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/series/expected.dart';
import 'package:engines/src/series/recurrence.dart';
import 'package:engines/src/series/series.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// A price, and the day it was first paid. The change is from the one before,
/// null for the first one of its currency. One that was paid before the user
/// followed the bill was found: nobody said that it was the same.
typedef PriceStep = ({
  Day since,
  Money price,
  ({Money amount, int? bp})? change,
  bool isFound,
});

/// A single payment at another price, after which the former one came back.
/// Found as a [PriceStep] can be.
typedef PaidOnce = ({Day day, Money price, bool isFound});

/// How far an amount that varies went, over the last payments.
typedef PriceRange = ({Money least, Money most, Money average, int count});

/// What it cost in the twelve months that end with one, and in the twelve
/// before, each of them with as many payments.
typedef TwoYears = ({Money last, Money before, Month until, int count});

/// How many payments the range looks at, and how many it needs.
const _rangeOf = 12;
const _leastOfRange = 3;

final class BillPrices {
  const new _({
    required this.steps,
    required this.once,
    required this.range,
    required this.years,
    required this.found,
  });

  /// The newest first.
  final List<PriceStep> steps;

  /// The newest first.
  final List<PaidOnce> once;
  final PriceRange? range;
  final TwoYears? years;

  /// How many payments were found before the user followed it.
  final int found;

  /// One price that never moved says nothing that the page does not.
  bool get isWorthTelling => steps.length + once.length > 1 || range != null;
}

/// A payment of the bill, at a price that is known.
typedef _Paid = ({Day dueOn, Day day, Money price, bool isFound, bool isFixed});

/// What the [dates] of one series, the oldest first, say of its price. Those
/// that came before are looked for in [earlier]: the payments of its category
/// and its direction that settle nothing.
BillPrices billPrices(
  List<DueDate> dates, {
  required Iterable<Settlement> earlier,
}) {
  final known = <_Paid>[
    for (final date in dates)
      if (date.paidBy case final by? when !date.isInTrial)
        if (_known(by, date.price.currency) case final price?)
          (
            dueOn: date.day,
            day: by.day,
            price: price,
            isFound: false,
            isFixed: _isFixed(date.terms),
          ),
  ];
  final found = _before(dates, earlier);
  final paid = [...found, ...known];
  final isFixed = dates.isNotEmpty && _isFixed(dates.last.terms);
  final (:steps, :once) = _steps([
    for (final one in paid)
      if (one.isFixed) one,
  ]);
  return BillPrices._(
    steps: isFixed ? steps : const [],
    once: isFixed ? once : const [],
    range: isFixed ? null : _range(paid),
    years: _years(paid, [
      for (final date in dates)
        if (date.paidBy case final by? when !date.isInTrial)
          if (_known(by, date.price.currency) == null) date.day,
    ]),
    found: found.length,
  );
}

/// Whether its price is agreed, and known in the currency it is asked in.
bool _isFixed(Terms terms) => !terms.isAmountVariable && !terms.isChargeUnknown;

/// What [by] cost in [currency], when it is known.
Money? _known(Settlement by, Currency currency) => switch (by.charged) {
  final charged? when charged.currency == currency => charged,
  _ when by.amount.currency == currency && !by.isEstimated => by.amount,
  _ => null,
};

/// The same bill before its first paid date, the oldest first (rule 4).
List<_Paid> _before(List<DueDate> dates, Iterable<Settlement> earlier) {
  final paid = dates.where((one) => one.paidBy != null).firstOrNull;
  final first = paid ?? dates.firstOrNull;
  if (first == null) return const [];
  final terms = first.terms;
  final recurrence = terms.recurrence;
  if (recurrence is Weekly || first.isInTrial) return const [];
  final currency = terms.price.currency;
  final found = <_Paid>[];
  var next = paid?.charged ?? terms.price;
  var end = first.day;
  while (true) {
    final dueOn = recurrence.periodBefore(end);
    if (dueOn == null) break;
    final one = _only([
      for (final one in earlier)
        if (one.accountId == terms.accountId &&
            one.day >= dueOn.addDays(-daysEarly) &&
            one.day < end.addDays(-daysEarly))
          one,
    ], payeeId: terms.payeeId);
    final price = one == null ? null : _known(one, currency);
    if (one == null ||
        price == null ||
        one.day > dueOn.addDays(daysLate) ||
        price + price < next ||
        price > next + next) {
      break;
    }
    found.add((
      dueOn: dueOn,
      day: one.day,
      price: price,
      isFound: true,
      isFixed: _isFixed(terms),
    ));
    next = price;
    end = dueOn;
  }
  return [...found.reversed];
}

/// The one that can be meant among those of a period.
Settlement? _only(List<Settlement> period, {required String? payeeId}) {
  final named = [
    for (final one in period)
      if (payeeId != null && one.payeeId == payeeId) one,
  ];
  return switch ((named, period)) {
    ([final one], _) => one,
    ([], [final one]) when one.payeeId == null => one,
    _ => null,
  };
}

({List<PriceStep> steps, List<PaidOnce> once}) _steps(List<_Paid> paid) {
  final runs = <List<_Paid>>[];
  for (final one in paid) {
    if (runs.lastOrNull?.last.price == one.price) {
      runs.last.add(one);
    } else {
      runs.add([one]);
    }
  }
  final once = <PaidOnce>[];
  final kept = <List<_Paid>>[];
  for (final (at, run) in runs.indexed) {
    final before = kept.lastOrNull?.first.price;
    final after = at + 1 < runs.length ? runs[at + 1].first.price : null;
    if (run.length == 1 && before != null && before == after) {
      once.add((
        day: run.single.day,
        price: run.single.price,
        isFound: run.single.isFound,
      ));
    } else if (before != run.first.price) {
      kept.add(run);
    }
  }
  return (
    steps: [
      for (final (at, run) in kept.indexed)
        (
          since: run.first.day,
          price: run.first.price,
          change: at == 0
              ? null
              : _change(run.first.price, kept[at - 1].first.price),
          isFound: run.first.isFound,
        ),
    ].reversed.toList(),
    once: [...once.reversed],
  );
}

({Money amount, int? bp})? _change(Money now, Money before) =>
    now.currency != before.currency
    ? null
    : (amount: now - before, bp: priceChangeBp(now, before));

PriceRange? _range(List<_Paid> paid) {
  final currency = paid.lastOrNull?.price.currency;
  final all = [
    for (final one in paid)
      if (one.price.currency == currency) one.price,
  ];
  final last = all.sublist(all.length > _rangeOf ? all.length - _rangeOf : 0);
  if (currency == null || last.length < _leastOfRange) return null;
  final sorted = [...last]..sort();
  return (
    least: sorted.first,
    most: sorted.last,
    average: Money.sum(last, currency).share(1, last.length),
    count: last.length,
  );
}

/// Rule 6. [unknown] are the dates of which nobody knows what was paid.
TwoYears? _years(List<_Paid> paid, List<Day> unknown) {
  final end = paid.lastOrNull;
  if (end == null) return null;
  final until = Month.of(end.dueOn);
  final currency = end.price.currency;
  final from = until.plus(-24).last;
  if (unknown.any((day) => day > from)) return null;
  List<Money> between(Month after, Month last) => [
    for (final one in paid)
      if (one.price.currency == currency &&
          one.dueOn > after.last &&
          one.dueOn <= last.last)
        one.price,
  ];
  final last = between(until.plus(-12), until);
  final before = between(until.plus(-24), until.plus(-12));
  if (before.isEmpty || last.length != before.length) return null;
  return (
    last: Money.sum(last, currency),
    before: Money.sum(before, currency),
    until: until,
    count: last.length,
  );
}
