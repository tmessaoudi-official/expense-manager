import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/series/paydays.dart';
import 'package:engines/src/time/day.dart';

/// Days that follow each other, both ends included.
final class Period {
  const new(this.first, this.last);

  new year(int year) : this(Day(year, 1, 1), Day(year, 12, 31));

  final Day first;
  final Day last;

  int get days => last.daysSince(first) + 1;

  bool holds(Day day) => day >= first && day <= last;

  @override
  bool operator ==(Object other) =>
      other is Period && other.first == first && other.last == last;

  @override
  int get hashCode => Object.hash(first, last);

  @override
  String toString() => '$first..$last';
}

/// Periods that follow each other without a gap.
abstract interface class Periods {
  Period holding(Day day);
  Period after(Period period);
  Period before(Period period);
}

/// How the periods of a budget follow each other (`BUD-002`).
final class BudgetCycle implements Periods {
  /// From a day of the month, 1 to 28: every month has them.
  const new monthly({this.startDay = 1})
    : assert(startDay >= 1 && startDay <= 28, 'no such day in every month'),
      isWeekly = false,
      paydays = null;

  /// From a day of the week, 1 for Monday to 7 for Sunday.
  const new weekly({this.startDay = 1})
    : assert(startDay >= 1 && startDay <= 7, 'no such day in a week'),
      isWeekly = true,
      paydays = null;

  /// From a day an income is due to the day before the next one.
  const new payday(Paydays this.paydays) : isWeekly = false, startDay = 1;

  /// By the week of the calendar, from [startDay] on.
  final bool isWeekly;

  /// 1 from payday to payday, where it says nothing.
  final int startDay;

  /// Null for the months and the weeks of the calendar.
  final Paydays? paydays;

  /// How many weeks a period lasts. Null for about a month.
  int? get weeks => isWeekly ? 1 : paydays?.weeks;

  @override
  Period holding(Day day) {
    if (paydays case final paydays?) {
      return Period(paydays.until(day), paydays.after(day).addDays(-1));
    }
    if (isWeekly) {
      final first = day.addDays(-((day.weekday - startDay) % 7));
      return Period(first, first.addDays(6));
    }
    final here = Day(day.year, day.month, startDay);
    final first = day >= here ? here : Day(day.year, day.month - 1, startDay);
    return Period(
      first,
      Day(first.year, first.month + 1, startDay).addDays(-1),
    );
  }

  @override
  Period after(Period period) => holding(period.last.addDays(1));
  @override
  Period before(Period period) => holding(period.first.addDays(-1));

  /// The first day of a period, [day] itself or the next one there is.
  Day firstFrom(Day day) => switch (holding(day)) {
    Period(:final first) when first == day => day,
    final period => period.last.addDays(1),
  };

  @override
  bool operator ==(Object other) =>
      other is BudgetCycle &&
      other.isWeekly == isWeekly &&
      other.startDay == startDay &&
      other.paydays == paydays;

  @override
  int get hashCode => Object.hash(isWeekly, startDay, paydays);
}

/// What was spent in some whole days before.
typedef Spell = ({Money spent, int days});

enum PaceState { onTrack, runsOut, over }

/// Where the spending of a period is going (`ENG-011` rules 5 to 8, 11).
final class Pace {
  const new _({
    required this.perDay,
    required this.projected,
    required this.runsOutOn,
    required this.state,
  });

  /// What can be spent is the limit and what was carried to it. The [earlier]
  /// periods are complete, and count from three on.
  factory of({
    required Money available,
    required Money spent,
    required Period period,
    required Day today,
    Iterable<Spell> earlier = const [],
  }) {
    final currency = spent.currency;
    if (earlier.any((one) => one.spent.currency.code != currency.code)) {
      throw ArgumentError.value(earlier, 'earlier', 'in another currency');
    }
    final Period(:days, :first, :last) = period;
    final elapsed = today < first
        ? 0
        : today > last
        ? days
        : today.daysSince(first) + 1;
    final (:perDay, :per) = _rate(spent, elapsed, days, earlier);
    final left = days - elapsed;
    final remaining = available - spent;

    Day? runsOut;
    if (left > 0 && perDay > BigInt.zero && !remaining.isNegative) {
      final after = BigInt.from(remaining.minor) * per ~/ perDay;
      if (after < BigInt.from(left)) runsOut = today.addDays(after.toInt());
    }
    final isYear = days >= _shortestYear;
    final isEarly = isYear ? today < Day(first.year, 4, 1) : elapsed * 4 < days;
    final margin = isYear ? 30 : 3;
    return Pace._(
      perDay: Money(checkedInt(divideHalfToEven(perDay, per)), currency),
      projected:
          spent +
          Money(
            checkedInt(divideHalfToEven(perDay * BigInt.from(left), per)),
            currency,
          ),
      runsOutOn: runsOut,
      state: remaining.isNegative
          ? PaceState.over
          : isEarly
          ? null
          : runsOut != null && last.daysSince(runsOut) >= margin
          ? PaceState.runsOut
          : PaceState.onTrack,
    );
  }

  /// From payday to payday can be more than a month: the month of a change.
  static const _shortestYear = 365;
  static const _fewestEarlier = 3;

  /// The daily rate as an exact share. It is never below zero: money that
  /// comes back does not come back each day.
  static ({BigInt perDay, BigInt per}) _rate(
    Money spent,
    int elapsed,
    int days,
    Iterable<Spell> earlier,
  ) {
    if (elapsed == 0) return (perDay: BigInt.zero, per: BigInt.one);
    if (earlier.length >= _fewestEarlier) {
      final (:perDay, per: perUsual) = _typical(earlier);
      // With f = elapsed ÷ days: f × spent ÷ elapsed is spent ÷ days.
      final whole = BigInt.from(days);
      return _positive(
        BigInt.from(spent.minor) * perUsual + // one currency: seen in [of]
            BigInt.from(days - elapsed) * perDay,
        whole * perUsual,
      );
    }
    return _positive(BigInt.from(spent.minor), BigInt.from(elapsed));
  }

  static ({BigInt perDay, BigInt per}) _positive(BigInt perDay, BigInt per) =>
      perDay.isNegative
      ? (perDay: BigInt.zero, per: BigInt.one)
      : (perDay: perDay, per: per);

  /// The median of what a day cost in each of them: one large purchase must not
  /// move it (`ENG-016` rule 1).
  static ({BigInt perDay, BigInt per}) _typical(Iterable<Spell> earlier) {
    final days = [
      for (final (:spent, :days) in earlier)
        (BigInt.from(spent.minor), BigInt.from(days)),
    ]..sort((a, b) => (a.$1 * b.$2).compareTo(b.$1 * a.$2));
    final (above, perAbove) = days[days.length ~/ 2];
    if (days.length.isOdd) return (perDay: above, per: perAbove);
    final (below, perBelow) = days[days.length ~/ 2 - 1];
    return (
      perDay: above * perBelow + below * perAbove,
      per: BigInt.two * perAbove * perBelow,
    );
  }

  /// Rounded, to be shown. Nothing is calculated from it.
  final Money perDay;

  /// What the period comes to if it goes on like this.
  final Money projected;

  /// The day nothing is left, when it comes before the period ends.
  final Day? runsOutOn;

  /// Null while it is too early to say.
  final PaceState? state;
}
