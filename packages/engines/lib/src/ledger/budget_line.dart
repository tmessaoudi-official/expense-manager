import 'package:engines/src/ledger/budget.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/ledger/month_result.dart';
import 'package:engines/src/ledger/repayment.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// What a limit is from a day on, until a later one takes its place.
typedef Limit = ({Day from, Money? amount, CountBasis basis, CarryOver carry});

/// The limits of one line through time. No amount means that the line ends
/// there; what came before stays as it was.
final class Limits {
  new(Iterable<Limit> all)
    : all = [...all]..sort((a, b) => a.from.compareTo(b.from));

  /// The oldest first.
  final List<Limit> all;

  /// The one for the period or the year that begins on [first] (rule 1).
  Limit? on(Day first) => all.where((one) => one.from <= first).lastOrNull;

  /// With another [amount] and [basis] from a period on: the last word on them
  /// holds for all that comes after, and what was said of carrying over stays.
  Limits withAmount(
    Money? amount, {
    required CountBasis basis,
    required Day from,
  }) => _from(
    from,
    (one) => (from: one.from, amount: amount, basis: basis, carry: one.carry),
  );

  /// The same for what is carried into the periods [from] a day on.
  Limits withCarry(CarryOver carry, {required Day from}) => _from(
    from,
    (one) =>
        (from: one.from, amount: one.amount, basis: one.basis, carry: carry),
  );

  /// These while they have an amount, and those of the [other] line otherwise:
  /// what two lines become when they are one.
  Limits over(Limits other) => Limits([
    for (final day in {
      for (final one in [...all, ...other.all]) one.from,
    })
      if ((on(day), other.on(day)) case (final mine, final its))
        if (mine?.amount == null ? its ?? mine : mine case final limit?)
          (
            from: day,
            amount: limit.amount,
            basis: limit.basis,
            carry: limit.carry,
          ),
  ]);

  Limits _from(Day day, Limit Function(Limit) change) {
    final now = on(day);
    return Limits([
      for (final one in [
        ...all,
        if (now?.from != day)
          (
            from: day,
            amount: now?.amount,
            basis: now?.basis ?? CountBasis.accountAmount,
            carry: now?.carry ?? CarryOver.none,
          ),
      ])
        if (one.from < day) one else change(one),
    ]);
  }
}

/// What one entry takes from a line, below zero when money came back to it.
typedef Spending = ({
  String id,
  Day day,
  Money amount,
  bool isOccasional,
  bool isEstimated,
  Set<String> withoutRate,
});

/// What of the [entries] counts in a line of [currency], which takes the
/// expenses in one of the [categories] (rules 2 and 3). Nothing is converted.
List<Spending> spendingOf(
  Iterable<MonthEntry> entries, {
  required Set<String> categories,
  required Currency currency,
  required CountBasis basis,
}) => [
  for (final entry in entries) ?_spending(entry, categories, currency, basis),
];

Spending? _spending(
  MonthEntry entry,
  Set<String> categories,
  Currency currency,
  CountBasis basis,
) {
  final mine = [
    for (final (index, part) in entry.parts.indexed)
      if (part.kind == CategoryKind.expense &&
          categories.contains(part.categoryId))
        index,
  ];
  if (mine.isEmpty) return null;
  final byPrice = basis == CountBasis.originalAmount;
  final price = byPrice ? entry.original : null;
  if ((price?.currency ?? entry.currency).code != currency.code) return null;

  final repaid = entry.repaid?.sum;
  final paid = [for (final part in entry.parts) part.amount];
  final cost = repaid == null ? paid : lessBack(paid, repaid.back);
  final prices = price == null ? null : _pricesOf(entry, price);
  final cameBack = switch (entry.repaid) {
    final back? => back.last != null || back.withoutRate.isNotEmpty,
    null => false,
  };
  var sum = Money.zero(currency);
  for (final index in mine) {
    sum -= prices == null
        ? cost[index]
        // What came back is taken off in proportion.
        : _share(prices[index], cost[index], paid[index]);
  }
  return (
    id: entry.id,
    day: entry.day,
    amount: sum,
    isOccasional: entry.isOccasional,
    isEstimated: prices == null
        ? entry.isEstimated || (repaid?.isEstimated ?? false)
        // A price is a fact, and what came back for it may not be.
        : repaid != null && !repaid.back.isZero && repaid.isEstimated,
    withoutRate: {
      // The price is known all the same, until money comes back for it.
      if (!entry.isKnown && (prices == null || cameBack)) entry.id,
      ...?entry.repaid?.withoutRate,
    },
  );
}

/// The price of each part.
List<Money> _pricesOf(MonthEntry entry, Money price) {
  final own = [for (final part in entry.parts) ?part.original];
  if (own.length == entry.parts.length) return own;
  final weights = [for (final part in entry.parts) part.amount.minor.abs()];
  return weights.any((weight) => weight > 0)
      ? price.allocate(weights)
      : price.split(weights.length);
}

/// [price] × [cost] ÷ [paid].
Money _share(Money price, Money cost, Money paid) => paid.isZero
    ? price
    : Money(
        checkedInt(
          divideHalfToEven(
            BigInt.from(price.minor) *
                BigInt.from(cost.minor) *
                BigInt.from(paid.minor.sign),
            BigInt.from(paid.minor).abs(),
          ),
        ),
        price.currency,
      );

/// Where one line stands in one period, or in one year.
final class LineState {
  const new _({
    required this.period,
    required this.limit,
    required this.carried,
    required this.spent,
    required this.leftOut,
    required this.pace,
    required this.isEstimated,
    required this.withoutRate,
  });

  final Period period;
  final Money limit;

  /// What the periods before left to this one, or took from it.
  final Money carried;
  final Money spent;

  /// The occasional expenses that are in no figure here (`LED-013`).
  final Money leftOut;
  final Pace pace;

  /// Whether a rate can still move what was spent, or carried here.
  final bool isEstimated;

  /// What counts here, or in what was carried here, and has no known amount.
  final Set<String> withoutRate;

  Money get available => limit + carried;
  Money get remaining => available - spent;
}

/// Where a line stands in [period], as of [today]. Null when it has no limit
/// there. A line of the year has no [cycle]. The [spending] holds what is
/// before the period too, and [since] is the day of the first entry of all.
LineState? stateOf(
  Limits limits, {
  required BudgetCycle? cycle,
  required Period period,
  required Iterable<Spending> Function(CountBasis) spending,
  required Currency currency,
  required Day today,
  required Day? since,
  bool isWithoutOccasional = false,
}) {
  final limit = limits.on(period.first);
  final amount = limit?.amount;
  if (limit == null || amount == null) return null;
  final none = Money.zero(currency);
  final read = <CountBasis, List<Spending>>{};
  Iterable<Spending> counted(
    Period period,
    CountBasis basis, {
    bool isLeftOut = false,
  }) => (read[basis] ??= [...spending(basis)]).where(
    (one) =>
        one.day <= today &&
        period.holds(one.day) &&
        (isWithoutOccasional && one.isOccasional) == isLeftOut,
  );
  Money sum(Iterable<Spending> all) =>
      Money.sum(all.map((one) => one.amount), currency);

  final now = counted(period, limit.basis);
  final spent = sum(now);
  final (:carried, behind: before) = cycle == null
      ? (carried: none, behind: const <Spending>[])
      : _carried(limits, cycle, period, counted, sum, none);
  final behind = [...before, ...now];
  return LineState._(
    period: period,
    limit: amount,
    carried: carried,
    spent: spent,
    leftOut: sum(counted(period, limit.basis, isLeftOut: true)),
    pace: Pace.of(
      available: amount + carried,
      spent: spent,
      period: period,
      today: today,
      earlier: since == null
          ? const []
          : [
              for (final one in _before(period, cycle, today))
                // One that began before the first entry is not complete.
                if (one.first >= since)
                  (spent: sum(counted(one, limit.basis)), days: one.days),
            ],
    ),
    isEstimated: behind.any((one) => one.isEstimated),
    withoutRate: {for (final one in behind) ...one.withoutRate},
  );
}

/// The complete periods that say what is usual: the last three, or for a year
/// the last twelve months (rules 5 and 11).
Iterable<Period> _before(Period period, BudgetCycle? cycle, Day today) sync* {
  if (cycle == null) {
    for (var back = 1; back <= 12; back++) {
      final month = Month.of(today).plus(-back);
      yield Period(month.first, month.last);
    }
    return;
  }
  var one = period;
  for (var back = 0; back < 3; back++) {
    yield one = cycle.before(one);
  }
}

/// From the first period of the line on, each leaves something to the next one
/// when the limit of that next one says so (rule 4). With it comes what it
/// rests on.
({Money carried, List<Spending> behind}) _carried(
  Limits limits,
  BudgetCycle cycle,
  Period until,
  Iterable<Spending> Function(Period, CountBasis) counted,
  Money Function(Iterable<Spending>) sum,
  Money none,
) {
  var carried = none;
  var behind = <Spending>[];
  var one = cycle.holding(limits.all.first.from);
  while (one.first < until.first) {
    final next = cycle.after(one);
    final limit = limits.on(one.first);
    final amount = limit?.amount;
    final carry = limits.on(next.first)?.carry ?? CarryOver.none;
    if (limit == null || amount == null || carry == CarryOver.none) {
      carried = none;
      behind = [];
    } else {
      final spent = counted(one, limit.basis).toList();
      final left = amount + carried - sum(spent);
      carried = carry == CarryOver.carrySurplus && left.isNegative
          ? none
          : left;
      behind.addAll(spent);
    }
    one = next;
  }
  return (carried: carried, behind: behind);
}
