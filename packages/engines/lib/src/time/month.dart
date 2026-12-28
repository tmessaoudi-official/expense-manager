import 'package:engines/src/time/day.dart';

/// A month of the calendar.
final class Month implements Comparable<Month> {
  const new(this.year, this.month);

  new of(Day day) : this(day.year, day.month);

  final int year;

  /// 1 for January to 12 for December.
  final int month;

  Day get first => Day(year, month, 1);
  Day get last => next.first.addDays(-1);
  Month get next => plus(1);
  Month get previous => plus(-1);

  /// [months] later, or earlier when below zero.
  Month plus(int months) {
    final all = _number + months;
    return Month(all ~/ 12, all % 12 + 1);
  }

  int get _number => year * 12 + month - 1;

  /// How many months after [other] this one comes.
  int monthsSince(Month other) => _number - other._number;

  bool operator <(Month other) => compareTo(other) < 0;

  @override
  int compareTo(Month other) => _number.compareTo(other._number);

  @override
  bool operator ==(Object other) => other is Month && other._number == _number;

  @override
  int get hashCode => _number;

  @override
  String toString() => '${'$year'.padLeft(4, '0')}-${'$month'.padLeft(2, '0')}';
}
