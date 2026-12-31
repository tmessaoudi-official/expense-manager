import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// When something comes back (`ENG-008` rule 1). It is kept as a rule in the
/// form of RFC 5545, with one difference: a day that a month does not have
/// falls on the last day of that month, where the RFC leaves the month out.
sealed class Recurrence {
  const new();

  /// Reads what [rule] writes. One that this app does not write is refused.
  factory parse(String rule) {
    final parts = <String, String>{};
    for (final part in rule.split(';')) {
      final at = part.indexOf('=');
      if (at < 1 || parts.containsKey(part.substring(0, at))) {
        throw FormatException('Not a recurrence', rule);
      }
      parts[part.substring(0, at)] = part.substring(at + 1);
    }
    int number(String name, {required int least, required int most, int? or}) {
      final text = parts.remove(name);
      final value = text == null ? or : int.tryParse(text);
      if (value == null || value < least || value > most || value == 0) {
        throw FormatException('Not a recurrence', rule);
      }
      return value;
    }

    final kind = parts.remove('FREQ');
    final read = switch (kind) {
      'DAILY' when number('COUNT', least: 1, most: 1) == 1 => const Once(),
      'WEEKLY' => Weekly(
        every: number('INTERVAL', least: 1, most: _most, or: 1),
        weekdays: [
          for (final name in (parts.remove('BYDAY') ?? '').split(','))
            _weekdays.indexOf(name) + 1,
        ],
      ),
      'MONTHLY' => Monthly(
        every: number('INTERVAL', least: 1, most: _most, or: 1),
        day: number('BYMONTHDAY', least: lastDayOfMonth, most: 31),
      ),
      'YEARLY' => Yearly(
        every: number('INTERVAL', least: 1, most: _most, or: 1),
        month: number('BYMONTH', least: 1, most: 12),
        day: number('BYMONTHDAY', least: lastDayOfMonth, most: 31),
      ),
      _ => throw FormatException('Not a recurrence', rule),
    };
    final isKnown = switch (read) {
      Weekly(:final weekdays) => !weekdays.contains(0),
      _ => true,
    };
    if (parts.isNotEmpty || !isKnown) {
      throw FormatException('Not a recurrence', rule);
    }
    return read;
  }

  static const _most = 99;
  static const _weekdays = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

  /// What the database keeps.
  String get rule;

  /// One whole period before [first]. Null for what comes once.
  Day? periodBefore(Day first) => switch (this) {
    Once() => null,
    Weekly(:final every) => first.addDays(-7 * every),
    Monthly(:final every, :final day) => dayIn(
      Month.of(first).plus(-every),
      day,
    ),
    Yearly(:final every, :final day) => dayIn(
      Month.of(first).plus(-12 * every),
      day,
    ),
  };

  /// Its days from [anchor] on, in order, without an end unless it has one.
  Iterable<Day> _from(Day anchor);

  /// Its days, from [anchor] to [until], both looked at.
  Iterable<Day> days(Day anchor, {required Day until}) =>
      _from(anchor).takeWhile((day) => day <= until);

  /// The first of its days that comes after [day], or null.
  Day? after(Day day, {required Day anchor}) =>
      _from(anchor).where((one) => one > day).firstOrNull;

  @override
  bool operator ==(Object other) => other is Recurrence && other.rule == rule;

  @override
  int get hashCode => rule.hashCode;

  @override
  String toString() => rule;
}

/// The day of a month that is its last, whatever its number.
const lastDayOfMonth = -1;

/// The [day] of a [month], or its last one when it has no such day.
Day dayIn(Month month, int day) {
  final last = month.last;
  return day == lastDayOfMonth || day > last.day
      ? last
      : Day(month.year, month.month, day);
}

/// One dated payment.
final class Once extends Recurrence {
  const new();

  @override
  String get rule => 'FREQ=DAILY;COUNT=1';

  @override
  Iterable<Day> _from(Day anchor) => [anchor];
}

/// On the same days of the week. The weeks begin on Monday.
final class Weekly extends Recurrence {
  new({required Iterable<int> weekdays, this.every = 1})
    : weekdays = ({...weekdays}.toList()..sort()) {
    // Without a day the search for the next one would never end.
    if (weekdays.isEmpty) throw ArgumentError.value(weekdays, 'weekdays');
  }

  /// 1 for each week, 2 for one week in two.
  final int every;

  /// 1 for Monday to 7 for Sunday, in order.
  final List<int> weekdays;

  @override
  String get rule {
    final names = [for (final day in weekdays) Recurrence._weekdays[day - 1]];
    return [
      'FREQ=WEEKLY',
      if (every > 1) 'INTERVAL=$every',
      'BYDAY=${names.join(',')}',
    ].join(';');
  }

  @override
  Iterable<Day> _from(Day anchor) sync* {
    for (
      var monday = anchor.addDays(1 - anchor.weekday);
      ;
      monday = monday.addDays(7 * every)
    ) {
      for (final weekday in weekdays) {
        final day = monday.addDays(weekday - 1);
        if (day >= anchor) yield day;
      }
    }
  }
}

/// On the same day of the month: each month, or every third one.
final class Monthly extends Recurrence {
  const new({required this.day, this.every = 1});

  /// 1 to 31, or [lastDayOfMonth].
  final int day;
  final int every;

  @override
  String get rule => [
    'FREQ=MONTHLY',
    if (every > 1) 'INTERVAL=$every',
    'BYMONTHDAY=$day',
  ].join(';');

  @override
  Iterable<Day> _from(Day anchor) sync* {
    for (var month = Month.of(anchor); ; month = month.plus(every)) {
      final at = dayIn(month, day);
      if (at >= anchor) yield at;
    }
  }
}

/// Once a year.
final class Yearly extends Recurrence {
  const new({required this.month, required this.day, this.every = 1});

  final int month;
  final int day;
  final int every;

  @override
  String get rule => [
    'FREQ=YEARLY',
    if (every > 1) 'INTERVAL=$every',
    'BYMONTH=$month',
    'BYMONTHDAY=$day',
  ].join(';');

  @override
  Iterable<Day> _from(Day anchor) sync* {
    for (var year = anchor.year; ; year += every) {
      final at = dayIn(Month(year, month), day);
      if (at >= anchor) yield at;
    }
  }
}
