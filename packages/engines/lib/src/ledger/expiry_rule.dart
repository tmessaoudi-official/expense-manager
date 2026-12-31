import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

enum ExpiryUnit { day, month, year }

/// Until when what arrives on an account can be used (`LED-015`): the same for
/// all that arrives on it, unless the user says otherwise of an amount.
sealed class ExpiryRule {
  const new();

  /// The last day of what arrives on [arrival].
  Day of(Day arrival);

  /// The last day that is proposed for what was kept when it [expired]: the
  /// first later one that has not passed [today].
  Day next(Day expired, {required Day today});
}

/// A day of the year: that of the year of the arrival, or of a later one. The
/// 31st is the last day of any month.
final class ExpiresEachYear extends ExpiryRule {
  const new({required this.month, required this.day, this.yearsAfter = 0});

  final int month;
  final int day;
  final int yearsAfter;

  Day _in(int year) => _dayIn(Month(year, month), day);

  @override
  Day of(Day arrival) {
    final found = _in(arrival.year + yearsAfter);
    // Money that arrives after the day is for the next time it comes.
    return found < arrival ? _in(arrival.year + yearsAfter + 1) : found;
  }

  @override
  Day next(Day expired, {required Day today}) {
    var found = _in(expired.year);
    while (found <= expired || found < today) {
      found = _in(found.year + 1);
    }
    return found;
  }

  @override
  bool operator ==(Object other) =>
      other is ExpiresEachYear &&
      other.month == month &&
      other.day == day &&
      other.yearsAfter == yearsAfter;

  @override
  int get hashCode => Object.hash(month, day, yearsAfter);
}

/// So many days, months or years after the arrival.
final class ExpiresAfter extends ExpiryRule {
  const new(this.count, this.unit) : assert(count > 0, 'no time at all');

  final int count;
  final ExpiryUnit unit;

  Day _after(Day day, int times) => switch (unit) {
    .day => day.addDays(count * times),
    .month => _dayIn(Month.of(day).plus(count * times), day.day),
    .year => _dayIn(Month.of(day).plus(12 * count * times), day.day),
  };

  @override
  Day of(Day arrival) => _after(arrival, 1);

  @override
  Day next(Day expired, {required Day today}) {
    // From the same day each time: the end of a month stays the end.
    for (var times = 1; ; times++) {
      final found = _after(expired, times);
      if (found >= today) return found;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ExpiresAfter && other.count == count && other.unit == unit;

  @override
  int get hashCode => Object.hash(count, unit);
}

/// The [day] of [month], or its last one when it is shorter.
Day _dayIn(Month month, int day) {
  final last = month.last;
  return day >= last.day ? last : Day(month.year, month.month, day);
}
