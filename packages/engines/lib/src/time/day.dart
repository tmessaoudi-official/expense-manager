/// A calendar day, with no hour and no time zone. Engines receive "today" as
/// one of these and never read the clock.
final class Day implements Comparable<Day> {
  new(int year, int month, int day) : _utc = DateTime.utc(year, month, day);

  const new _(this._utc);

  /// Reads `2026-12-22`, the form the database stores.
  factory parse(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (match != null) {
      final day = Day(
        int.parse(match[1]!),
        int.parse(match[2]!),
        int.parse(match[3]!),
      );
      // Dart turns 30 February into 2 March. That is not the day asked for.
      if (day.toString() == text) return day;
    }
    throw FormatException('Not a calendar day', text);
  }

  final DateTime _utc;

  int get year => _utc.year;
  int get month => _utc.month;
  int get day => _utc.day;

  /// 1 for Monday to 7 for Sunday.
  int get weekday => _utc.weekday;

  Day addDays(int days) => Day._(_utc.add(Duration(days: days)));
  int daysSince(Day other) => _utc.difference(other._utc).inDays;

  bool operator <(Day other) => compareTo(other) < 0;
  bool operator <=(Day other) => compareTo(other) <= 0;
  bool operator >(Day other) => compareTo(other) > 0;
  bool operator >=(Day other) => compareTo(other) >= 0;

  @override
  int compareTo(Day other) => _utc.compareTo(other._utc);

  @override
  bool operator ==(Object other) => other is Day && other._utc == _utc;

  @override
  int get hashCode => _utc.hashCode;

  @override
  String toString() =>
      '${'$year'.padLeft(4, '0')}-${'$month'.padLeft(2, '0')}-'
      '${'$day'.padLeft(2, '0')}';
}
