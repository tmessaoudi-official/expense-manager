import 'package:engines/src/foresight/pocket_flow.dart';
import 'package:engines/src/foresight/usual_week.dart';
import 'package:engines/src/ledger/budget.dart';
import 'package:engines/src/ledger/budget_line.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// Where the year may end: what is expected, in its typical range.
typedef Expectation = ({Money expected, Money low, Money high});

/// An amount of a category, and the group that the category is in: null for a
/// group itself.
typedef OfCategory = ({String categoryId, String? groupId, Money amount});

/// What the limits of a currency allow until the end of the year.
typedef LimitsAhead = ({
  /// What [limitAhead] says of each limit. A category can have two, one for
  /// each period and one for the year.
  List<OfCategory> all,

  /// The bills that are to come or late.
  List<OfCategory> bills,

  /// What is already written down for later, above zero for an expense.
  List<OfCategory> recorded,

  /// What is usual in the categories that have no limit.
  UsualWeek others,
});

/// What the result of the year may be on 31 December (`ENG-030`), in one
/// currency.
sealed class YearEnd {
  const new({required this.wholeMonths});

  /// [result] is the one since 1 January, today included, and [recorded] what
  /// the entries of the days to come will add to it. Of the [flows], those that
  /// come after the year do not count.
  static YearEnd of({
    required Money result,
    required Money recorded,
    required int wholeMonths,
    required Iterable<PocketFlow> flows,
    required Week week,
    required Day today,
    LimitsAhead? limits,
  }) {
    if (wholeMonths < enoughMonths || week is! UsualWeek) {
      return YearWaits(
        wholeMonths: wholeMonths,
        week: week is Learning ? week : null,
      );
    }
    final last = Period.year(today.year).last;
    final daysLeft = last.daysSince(today);
    final none = Money.zero(result.currency);
    var (income, bills) = (none, none);
    final notCounted = <PocketFlow>[];
    for (final one in flows) {
      if (one.day > last) continue;
      final amount = one.amount;
      if (amount != null && one.kind == .out) {
        // What is late is still to be paid.
        bills += amount;
      } else if (amount != null &&
          (one.kind == .toCheck ||
              one.kind == .sureIncome && one.day >= today && !one.isLate)) {
        income += amount;
      } else {
        notCounted.add(one);
      }
    }
    final certain = result + recorded + income;
    Expectation less(Money sure, UsualWeek week) => (
      expected: certain - sure - week.typical.share(daysLeft, 7),
      low: certain - sure - week.high.share(daysLeft, 7),
      high: certain - sure - week.low.share(daysLeft, 7),
    );

    KeptYear? kept;
    if (limits != null && limits.all.isNotEmpty) {
      final (:allowed, bills: billed, recorded: written) = _allowed(
        limits,
        none,
      );
      kept = KeptYear._(
        limits: allowed,
        recorded: recorded + written,
        bills: bills - billed,
        usual: limits.others.typical.share(daysLeft, 7),
        expected: less(bills - billed - written + allowed, limits.others),
      );
    }
    return YearEstimate._(
      wholeMonths: wholeMonths,
      result: result,
      recorded: recorded,
      income: income,
      bills: bills,
      usual: week.typical.share(daysLeft, 7),
      atUsualPace: less(bills, week),
      kept: kept,
      notCounted: notCounted,
      daysLeft: daysLeft,
      week: week,
    );
  }

  /// What the limits let go, and how much of the bills and of what is written
  /// down for later is in it: a bill in the category of a limit is one of its
  /// expenses. When these alone pass the limit, they are what is paid.
  static ({Money allowed, Money bills, Money recorded}) _allowed(
    LimitsAhead limits,
    Money none,
  ) {
    final own = <String, OfCategory>{};
    for (final one in limits.all) {
      final other = own[one.categoryId];
      // Both are kept: the tighter one says it.
      if (other == null || one.amount < other.amount) {
        own[one.categoryId] = one;
      }
    }
    final planned = <String, Money>{};
    Money within(List<OfCategory> all) {
      var sum = none;
      for (final (:categoryId, :groupId, :amount) in all) {
        final holder = own.containsKey(groupId) ? groupId! : categoryId;
        if (!own.containsKey(holder)) continue;
        planned[holder] = (planned[holder] ?? none) + amount;
        sum += amount;
      }
      return sum;
    }

    final (bills, recorded) = (within(limits.bills), within(limits.recorded));
    var allowed = none;
    for (final MapEntry(key: id, value: one) in own.entries) {
      // The limit of its group holds it.
      if (own.containsKey(one.groupId)) continue;
      final its = planned[id] ?? none;
      allowed += its > one.amount ? its : one.amount;
    }
    return (allowed: allowed, bills: bills, recorded: recorded);
  }

  static const enoughMonths = 3;

  /// How many whole months have an entry in this currency.
  final int wholeMonths;
}

/// Too little is known yet. There is no figure.
final class YearWaits extends YearEnd {
  const new({required super.wholeMonths, required this.week});

  /// What is known of a usual week, when that is too little as well.
  final Learning? week;
}

final class YearEstimate extends YearEnd {
  const new _({
    required super.wholeMonths,
    required this.result,
    required this.recorded,
    required this.income,
    required this.bills,
    required this.usual,
    required this.atUsualPace,
    required this.kept,
    required this.notCounted,
    required this.daysLeft,
    required this.week,
  });

  final Money result;
  final Money recorded;

  /// What the user counts on.
  final Money income;
  final Money bills;

  /// What is spent as usual until the end of the year.
  final Money usual;

  /// The [result] with what is [recorded] and the [income], less the [bills]
  /// and what is [usual].
  final Expectation atUsualPace;

  /// Null without a limit in this currency.
  final KeptYear? kept;

  /// Income that nobody counts on or that is late, and what has no known
  /// amount.
  final List<PocketFlow> notCounted;
  final int daysLeft;
  final UsualWeek week;
}

/// The same year, if each limit is kept.
final class KeptYear {
  const new _({
    required this.limits,
    required this.recorded,
    required this.bills,
    required this.usual,
    required this.expected,
  });

  /// What they allow until the end of the year, all of it spent.
  final Money limits;

  /// Without what is in a category with a limit, like the [bills].
  final Money recorded;
  final Money bills;

  /// The usual spending of the other categories.
  final Money usual;
  final Expectation expected;
}

/// What a limit allows from [today] to the end of the year: what is left of the
/// [period] that runs, then each one to come. A period that goes on after the
/// year counts for its days in it. What was spent over the limit is taken off
/// the next one when the user wants it so. There are no [periods] for a limit
/// of the year. Null for one that ends before: what is spent then is not
/// limited.
Money? limitAhead(
  Limits limits, {
  required Periods? periods,
  required Period period,
  required Money remaining,
  required Day today,
}) {
  final last = Period.year(today.year).last;
  Money within(Money amount, Day first, Day end) => end <= last
      ? amount
      : amount.share(last.daysSince(first) + 1, end.daysSince(first) + 1);
  final none = Money.zero(remaining.currency);
  var (left, sum) = (remaining, none);
  void allow(Day first, Day end) {
    if (!left.isNegative) sum += within(left, first, end);
  }

  allow(today, period.last);
  if (periods == null) return sum;
  for (
    var one = periods.after(period);
    one.first <= last;
    one = periods.after(one)
  ) {
    final limit = limits.on(one.first);
    final amount = limit?.amount;
    if (amount == null) return null;
    final isTaken = left.isNegative && limit!.carry == CarryOver.carryBoth;
    left = isTaken ? amount + left : amount;
    allow(one.first, one.last);
  }
  return sum;
}
