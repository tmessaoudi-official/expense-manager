import 'package:engines/src/time/day.dart';

/// A month of the lunar year: Muharram is 1.
final class HijriMonth implements Comparable<HijriMonth> {
  const new(this.year, this.month);

  const new _at(int index) : year = index ~/ 12 + 1, month = index % 12 + 1;

  final int year;
  final int month;

  /// How many months came before it, since the first of year 1.
  int get _index => (year - 1) * 12 + month - 1;

  HijriMonth get before => _index > 0
      ? HijriMonth._at(_index - 1)
      : throw StateError('No month before the first one');
  HijriMonth get after => HijriMonth._at(_index + 1);

  bool operator <(HijriMonth other) => compareTo(other) < 0;
  bool operator >(HijriMonth other) => compareTo(other) > 0;

  @override
  int compareTo(HijriMonth other) => _index.compareTo(other._index);

  @override
  bool operator ==(Object other) =>
      other is HijriMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => '$year-${'$month'.padLeft(2, '0')}';
}

/// A day of the lunar year.
final class HijriDate {
  const new(this.month, this.day);

  final HijriMonth month;
  final int day;

  @override
  bool operator ==(Object other) =>
      other is HijriDate && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(month, day);

  @override
  String toString() => '$month-${'$day'.padLeft(2, '0')}';
}

/// The arithmetic lunar calendar, with the starts of months that the user moved
/// (`ENG-031`). It works with whole days only.
final class HijriCalendar {
  const new() : _moves = const {};

  const new _(this._moves);

  /// Reads what [asText] gives. A piece that makes no sense, or that those
  /// before it make impossible, is left out.
  factory parse(String text) {
    var read = const HijriCalendar();
    for (final piece in text.split(' ')) {
      final match = RegExp(r'^(\d{1,5})-(\d{2}):(-?\d)$').firstMatch(piece);
      if (match == null) continue;
      final month = HijriMonth(int.parse(match[1]!), int.parse(match[2]!));
      if (!_exists(month)) continue;
      read = read.moving(month, int.parse(match[3]!)) ?? read;
    }
    return read;
  }

  /// A month starts this many days sooner or later at most.
  static const farthest = 2;

  static final Day _first = Day(622, 7, 19);

  /// By how many days the user moved the start of a month.
  final Map<HijriMonth, int> _moves;

  static bool _exists(HijriMonth month) =>
      month.year >= 1 && month.month >= 1 && month.month <= 12;

  /// The days from the first one to the calculated start of a month.
  static int _calculated(int index) {
    final (year, month) = (index ~/ 12, index % 12);
    return year * 354 + (11 * year + 14) ~/ 30 + (59 * month + 1) ~/ 2;
  }

  /// The same, with what the user moved. A month they did not move stays where
  /// it is calculated, or as near as its neighbours let it.
  int _start(int index) {
    var (from, to) = (-1 << 62, 1 << 62);
    for (final MapEntry(key: month, value: move) in _moves.entries) {
      final set = _calculated(month._index) + move;
      final months = index - month._index;
      if (months == 0) return set;
      final (short, long) = (set + 29 * months, set + 30 * months);
      final (least, most) = months > 0 ? (short, long) : (long, short);
      if (least > from) from = least;
      if (most < to) to = most;
    }
    return _calculated(index).clamp(from, to);
  }

  Day startOf(HijriMonth month) {
    if (!_exists(month)) throw ArgumentError.value(month, 'month');
    return _first.addDays(_start(month._index));
  }

  /// 29 or 30.
  int lengthOf(HijriMonth month) =>
      startOf(month.after).daysSince(startOf(month));

  /// By how many days the start of a month is off what is calculated, whether
  /// the user moved it or a neighbour of it.
  int shiftOf(HijriMonth month) =>
      _start(month._index) - _calculated(month._index);

  /// By how many days the user moved it.
  int moveOf(HijriMonth month) => _moves[month] ?? 0;

  /// Null before the first day of year 1.
  HijriDate? dateOf(Day day) {
    final days = day.daysSince(_first);
    if (days < _start(0)) return null;
    // A year has 354 or 355 days, and a start moves by two at most.
    var index = days * 12 ~/ 355;
    while (_start(index + 1) <= days) {
      index++;
    }
    while (index > 0 && _start(index) > days) {
      index--;
    }
    return HijriDate(HijriMonth._at(index), days - _start(index) + 1);
  }

  Day dayOf(HijriDate date) {
    final start = startOf(date.month);
    if (date.day < 1 || date.day > lengthOf(date.month)) {
      throw ArgumentError.value(date, 'date');
    }
    return start.addDays(date.day - 1);
  }

  /// The same day of the same month a year later; the 29th for a 30th that
  /// the month does not have then.
  Day yearAfter(Day day) {
    final date = dateOf(day);
    if (date == null) throw ArgumentError.value(day, 'day');
    final month = HijriMonth(date.month.year + 1, date.month.month);
    final length = lengthOf(month);
    return dayOf(HijriDate(month, date.day > length ? length : date.day));
  }

  /// Whether the start of [month] can be moved by [days]: between two starts
  /// that the user set, each month needs 29 or 30 days.
  bool allows(HijriMonth month, int days) {
    if (!_exists(month) || days.abs() > farthest) return false;
    if (days == 0) return true;
    final set = _calculated(month._index) + days;
    return _moves.entries.every((other) {
      final months = other.key._index - month._index;
      final between = _calculated(other.key._index) + other.value - set;
      final (sign, count) = months < 0 ? (-1, -months) : (1, months);
      return months == 0 ||
          (sign * between >= 29 * count && sign * between <= 30 * count);
    });
  }

  /// With the start of [month] moved by [days] from the calculated one, and by
  /// none when it is left to the calculation. Null when that is refused.
  HijriCalendar? moving(HijriMonth month, int days) => allows(month, days)
      ? HijriCalendar._({
          for (final MapEntry(:key, :value) in _moves.entries)
            if (key != month) key: value,
          if (days != 0) month: days,
        })
      : null;

  /// The months that the user moved, in the form that the settings keep.
  String get asText => [
    for (final month in _moves.keys.toList()..sort()) '$month:${_moves[month]}',
  ].join(' ');
}
