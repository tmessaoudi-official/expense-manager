import 'package:engines/engines.dart' hide Series;
import 'package:store/store.dart';

/// The clock on the wall of someone who lives in Lille: it changes twice a
/// year, and goes one hour further while [isAway].
final class Wall implements WallClock {
  bool isAway = false;

  /// The change is at 01:00 UTC, on the last Sunday of March and of October.
  static DateTime _changeOf(int year, int month) {
    final last = DateTime.utc(year, month, 31, 1);
    return last.subtract(Duration(days: last.weekday % 7));
  }

  int _hours(DateTime at) {
    final isSummer =
        !at.isBefore(_changeOf(at.year, 3)) &&
        at.isBefore(_changeOf(at.year, 10));
    return 1 + (isSummer ? 1 : 0) + (isAway ? 1 : 0);
  }

  @override
  DateTime at(Moment moment) {
    final (:day, :minute) = moment;
    final wall = DateTime.utc(day.year, day.month, day.day, 0, minute);
    final before = _hours(wall.subtract(const Duration(hours: 4)));
    final first = wall.subtract(Duration(hours: before));
    // An hour that is skipped is read as if the clock had not changed yet.
    return _hours(first) == before
        ? first
        : switch (wall.subtract(Duration(hours: _hours(first)))) {
            final then when _hours(then) == _hours(first) => then,
            _ => first,
          };
  }

  @override
  Moment of(DateTime at) {
    final utc = at.toUtc();
    final here = utc.add(Duration(hours: _hours(utc)));
    return (
      day: Day(here.year, here.month, here.day),
      minute: here.hour * 60 + here.minute,
    );
  }
}
