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

  /// With another [amount] from a period on: the last word on it holds for all
  /// that comes after, and the rest of what was said stays.
  Limits withAmount(Money? amount, {required Day from}) => _from(
    from,
    (one) =>
        (from: one.from, amount: amount, basis: one.basis, carry: one.carry),
  );

  /// The same for what counts.
  Limits withBasis(CountBasis basis, {required Day from}) => _from(
    from,
    (one) =>
        (from: one.from, amount: one.amount, basis: basis, carry: one.carry),
  );

  /// The same for what is carried into the periods [from] a day on.
  /// Saying it again adds nothing.
  Limits withCarry(CarryOver carry, {required Day from}) =>
      carryInto(from) == carry &&
          all.every((one) => one.from < from || one.carry == carry)
      ? this
      : _from(
          from,
          (one) => (
            from: one.from,
            amount: one.amount,
            basis: one.basis,
            carry: carry,
          ),
        );

  /// What is carried into the period that begins on [first].
  CarryOver carryInto(Day first) => on(first)?.carry ?? CarryOver.none;

  /// With nothing carried into the period that begins on [first]. What was said
  /// of the [next] one and of those after holds.
  Limits startingAgain(Day first, {required Day next}) {
    Limits said(Limits limits, Day day, CarryOver carry) => Limits([
      for (final one in limits.all)
        if (one.from != day) one,
      if (limits.on(day) case final now?)
        (from: day, amount: now.amount, basis: now.basis, carry: carry),
    ]);
    final after = carryInto(next);
    return said(said(this, next, after), first, CarryOver.none);
  }

  bool isSameAs(Limits other) =>
      all.length == other.all.length &&
      all.indexed.every((it) => it.$2 == other.all[it.$1]);

  /// The first day not before [from] on which both have an amount: what holds
  /// from then on, once they are one line, is for the user to say (rule 13).
  ({Day from, Money mine, Money its, bool hasOtherRules, bool changesLater})?
  clashWith(Limits other, {required Day from}) {
    final days = {
      from,
      for (final one in [...all, ...other.all])
        if (one.from > from) one.from,
    }.toList()..sort();
    for (final day in days) {
      final (one, two) = (on(day), other.on(day));
      if ((one?.amount, two?.amount) case (final mine?, final its?)) {
        return (
          from: day,
          mine: mine,
          its: its,
          // What counts and what is carried is as this line says.
          hasOtherRules: (one!.basis, one.carry) != (two!.basis, two.carry),
          changesLater: days.any(
            (later) =>
                later > day &&
                (on(later)?.amount, other.on(later)?.amount) != (mine, its),
          ),
        );
      }
    }
    return null;
  }

  /// These and those of the [other] line, once what is spent in both counts in
  /// one. Where both have an amount, the two are added up, in the periods
  /// before [from] whatever was chosen: that is what could be spent then. From
  /// that day on [choice] says it (rule 13). Another amount is told [asOn] a
  /// day, when the periods change after it was given.
  Limits joinedWith(
    Limits other, {
    required Day from,
    JoinedLimit choice = const SumOfLimits(),
    Money Function(Money amount, Day day)? asOn,
  }) => _joined(other, (day, mine, its) {
    if ((mine?.amount, its?.amount) case (final one?, final two?)) {
      return (
        from: day,
        amount: day < from
            ? one + two
            : switch (choice) {
                SumOfLimits() => one + two,
                FirstLimit() => one,
                OtherLimit(:final amount) => asOn?.call(amount, day) ?? amount,
              },
        basis: mine!.basis,
        carry: mine.carry,
      );
    }
    return mine?.amount == null ? null : mine;
  }, at: from);

  /// What [choose] says from each day on which one of the two lines changes,
  /// and from the day [at]. The [other] line fills what it leaves empty.
  Limits _joined(
    Limits other,
    Limit? Function(Day day, Limit? mine, Limit? its) choose, {
    Day? at,
  }) {
    final joined = <Limit>[];
    for (final day in {
      for (final one in [...all, ...other.all]) one.from,
      ?at,
    }.toList()..sort()) {
      final (mine, its) = (on(day), other.on(day));
      final limit = choose(day, mine, its) ?? its ?? mine;
      if (limit == null) continue;
      final (from: _, :amount, :basis, :carry) = limit;
      // The day [at] says something only when it changes something.
      final isNews =
          mine?.from == day ||
          its?.from == day ||
          (joined.lastOrNull?.amount, joined.lastOrNull?.basis) !=
              (amount, basis) ||
          joined.last.carry != carry;
      if (isNews) {
        joined.add((from: day, amount: amount, basis: basis, carry: carry));
      }
    }
    return Limits(joined);
  }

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
            carry: carryInto(day),
          ),
      ])
        if (one.from < day) one else change(one),
    ]);
  }
}

/// What a line says when two become one, while both have an amount.
sealed class JoinedLimit {
  const new();
}

/// What the two could spend together.
final class SumOfLimits extends JoinedLimit {
  const new();
}

/// The one of the line that stays.
final class FirstLimit extends JoinedLimit {
  const new();
}

/// Another amount, that the user gave.
final class OtherLimit extends JoinedLimit {
  const new(this.amount);

  final Money amount;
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

/// What a line counts in one of its periods until a day, to open the entries
/// behind it.
typedef LineFigure = ({
  String categoryId,
  Currency currency,
  CountBasis basis,
  Period period,
  Day until,
  bool isWithoutOccasional,
});

/// What of the [entries] counts in a line of [currency], which takes the
/// expenses in one of the [categories] (rules 2 and 3). Null is one of them for
/// a line on what has no category. Nothing is converted.
List<Spending> spendingOf(
  Iterable<MonthEntry> entries, {
  required Set<String?> categories,
  required Currency currency,
  required CountBasis basis,
}) => [
  for (final entry in entries) ?_spending(entry, categories, currency, basis),
];

Spending? _spending(
  MonthEntry entry,
  Set<String?> categories,
  Currency currency,
  CountBasis basis,
) {
  final mine = [
    for (final (index, part) in entry.parts.indexed)
      if (categories.contains(part.categoryId) &&
          (part.kind == CategoryKind.expense ||
              part.kind == null && _isOut(entry, part)))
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

/// Whether money left, for a part that no category tells it of. One that waits
/// for a rate has a price only.
bool _isOut(MonthEntry entry, MonthPart part) =>
    (entry.isKnown ? part.amount : part.original ?? entry.original)
        ?.isNegative ??
    false;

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
    required this.counted,
    required this.behind,
    required this.carriedFrom,
    required this.aside,
    required this.asideBefore,
    required this.hasOccasional,
    required this.pace,
  });

  final Period period;
  final Money limit;

  /// What the periods before left to this one, or took from it.
  final Money carried;
  final Money spent;

  /// What [spent] is made of.
  final List<Spending> counted;

  /// What had a say in [carried]. From the day [carriedFrom] on, it is taken
  /// off it.
  final List<Spending> behind;
  final Day carriedFrom;

  /// The occasional expenses that are in no figure here (`LED-013`), and those
  /// that [carried] would be lower by.
  final List<Spending> aside;
  final List<Spending> asideBefore;

  /// Whether one was read for this line, here or in a period before: leaving
  /// them out can change it.
  final bool hasOccasional;
  final Pace pace;

  /// Whether a rate can still move what was spent, or carried here.
  bool get isEstimated =>
      behind.any((one) => one.isEstimated) ||
      counted.any((one) => one.isEstimated);

  /// What counts here, or in what was carried here, and has no known amount.
  Set<String> get withoutRate => {
    for (final one in behind) ...one.withoutRate,
    for (final one in counted) ...one.withoutRate,
  };

  Money get leftOut => _sum(aside);
  Money get leftOutBefore => _sum(asideBefore);

  Money _sum(List<Spending> all) =>
      Money.sum(all.map((one) => one.amount), limit.currency);

  Money get available => limit + carried;
  Money get remaining => available - spent;
}

/// Where a line stands in [period], as of [today]. Null when it has no limit
/// there. A line of the year has no [cycle]. The [spending] holds what is
/// before the period too, and [since] is the day of the first entry of all.
LineState? stateOf(
  Limits limits, {
  required Periods? cycle,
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

  final now = counted(period, limit.basis).toList();
  final spent = sum(now);
  final (:carried, :behind, from: carriedFrom) = cycle == null
      ? (carried: none, behind: const <Spending>[], from: period.first)
      : _carried(limits, cycle, period, counted, sum, none);
  return LineState._(
    period: period,
    limit: amount,
    carried: carried,
    spent: spent,
    counted: now,
    behind: behind,
    carriedFrom: carriedFrom,
    aside: counted(period, limit.basis, isLeftOut: true).toList(),
    asideBefore: [
      if (cycle != null)
        for (
          var one = cycle.holding(carriedFrom);
          one.first < period.first;
          one = cycle.after(one)
        )
          ...counted(one, limits.on(one.first)!.basis, isLeftOut: true),
    ],
    hasOccasional: read.values.any(
      (all) => all.any(
        (one) => one.isOccasional && one.day <= today && one.day <= period.last,
      ),
    ),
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
  );
}

/// The complete periods that say what is usual: the last three, or for a year
/// the last twelve months (rules 5 and 11).
Iterable<Period> _before(Period period, Periods? cycle, Day today) sync* {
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
/// rests on, and the day from which that is taken off it.
({Money carried, List<Spending> behind, Day from}) _carried(
  Limits limits,
  Periods cycle,
  Period until,
  Iterable<Spending> Function(Period, CountBasis) counted,
  Money Function(Iterable<Spending>) sum,
  Money none,
) {
  var carried = none;
  var behind = <Spending>[];
  var one = cycle.holding(limits.all.first.from);
  var from = one.first;
  while (one.first < until.first) {
    final next = cycle.after(one);
    final limit = limits.on(one.first);
    final amount = limit?.amount;
    final carry = limits.on(next.first)?.carry ?? CarryOver.none;
    if (limit == null || amount == null || carry == CarryOver.none) {
      carried = none;
      behind = [];
      from = next.first;
    } else {
      final spent = counted(one, limit.basis).toList();
      final left = amount + carried - sum(spent);
      behind.addAll(spent);
      if (carry == CarryOver.carrySurplus && left.isNegative) {
        // What was spent until here changes nothing any more, unless a rate
        // moves it.
        carried = none;
        from = next.first;
      } else {
        carried = left;
      }
    }
    one = next;
  }
  return (carried: carried, behind: behind, from: from);
}
