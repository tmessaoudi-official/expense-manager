import 'dart:io';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

HijriDate _date(int year, int month, int day) =>
    HijriDate(HijriMonth(year, month), day);

const _ramadan = HijriMonth(1448, 9);
const _shaban = HijriMonth(1448, 8);
const _shawwal = HijriMonth(1448, 10);

void main() {
  const plain = HijriCalendar();

  test('eng_031_v_1', () {
    for (final (day, date) in [
      ('2024-07-08', _date(1446, 1, 1)),
      ('2026-06-17', _date(1448, 1, 1)),
      ('2026-12-27', _date(1448, 7, 17)),
      ('2000-01-01', _date(1420, 9, 24)),
      ('1970-01-01', _date(1389, 10, 22)),
      ('0622-07-19', _date(1, 1, 1)),
    ]) {
      expect(plain.dateOf(Day.parse(day)), date, reason: day);
      expect(plain.dayOf(date), Day.parse(day));
    }
    expect(plain.dateOf(Day(622, 7, 18)), isNull);
  });

  test('eng_031_v_2', () {
    expect(plain.startOf(_ramadan), Day(2027, 2, 8));
    final moved = plain.moving(_ramadan, 1)!;
    expect(moved.startOf(_ramadan), Day(2027, 2, 9));
    expect(moved.lengthOf(_shaban), 30);
    expect(moved.lengthOf(_ramadan), 29);
    expect(moved.startOf(_shawwal), plain.startOf(_shawwal));
    expect(moved.dateOf(Day(2027, 2, 8)), const HijriDate(_shaban, 30));
    // Nothing else moves.
    for (var month = _shaban; month > const HijriMonth(1440, 1);) {
      expect(moved.startOf(month), plain.startOf(month));
      month = month.before;
    }
  });

  test('eng_031_v_3', () {
    final moved = plain.moving(_ramadan, -1)!;
    expect(moved.startOf(_ramadan), Day(2027, 2, 7));
    expect(moved.startOf(_shaban), plain.startOf(_shaban).addDays(-1));
    expect(moved.lengthOf(_shaban), 29);
    expect(moved.startOf(_shawwal), Day(2027, 3, 9));
    expect(moved.shiftOf(_shaban), -1);
    expect(moved.moveOf(_shaban), 0);
    expect(moved.moveOf(_ramadan), -1);
  });

  test('eng_031_v_4', () {
    final starts = [
      for (final line in File(
        'test/fixtures/hijri_months.txt',
      ).readAsLinesSync())
        if (!line.startsWith('#'))
          if (line.split(' ') case [final year, ...final days])
            for (final (i, day) in days.indexed)
              (HijriMonth(int.parse(year), i + 1), Day.parse(day)),
    ];
    var at = 0;
    for (
      var day = Day(1900, 1, 1);
      day < Day(2101, 1, 1);
      day = day.addDays(1)
    ) {
      while (starts[at + 1].$2 <= day) {
        at++;
      }
      final (month, first) = starts[at];
      final date = plain.dateOf(day);
      expect(date, HijriDate(month, day.daysSince(first) + 1), reason: '$day');
      expect(plain.dayOf(date!), day);
    }
    expect(at, greaterThan(2400));
  });

  group('a month that the user moved', () {
    test('takes its neighbours along, as little as it must', () {
      for (var i = 0; i < 24; i++) {
        final month = HijriMonth(1447 + i ~/ 12, i % 12 + 1);
        for (final by in [-2, -1, 1, 2]) {
          final moved = plain.moving(month, by)!;
          expect(moved.shiftOf(month), by);
          // Walked one month at a time, away from the one that moved.
          var start = moved.startOf(month);
          for (var next = month.after; next.year < 1451; next = next.after) {
            final days = plain.startOf(next).daysSince(start).clamp(29, 30);
            start = start.addDays(days);
            expect(moved.startOf(next), start, reason: '$month by $by: $next');
          }
          start = moved.startOf(month);
          for (var next = month.before; next.year > 1444; next = next.before) {
            final days = start.daysSince(plain.startOf(next)).clamp(29, 30);
            start = start.addDays(-days);
            expect(moved.startOf(next), start, reason: '$month by $by: $next');
          }
        }
      }
    });

    test('is refused when another one that they moved leaves no room', () {
      final moved = plain.moving(_ramadan, -1)!;
      // Sha'ban cannot start as calculated: it would have 28 days.
      expect(moved.allows(_shaban, 1), isFalse);
      expect(moved.moving(_shaban, 1), isNull);
      expect(moved.allows(_shaban, -1), isTrue);
      expect(moved.allows(_shaban, -2), isTrue);
      expect(moved.allows(_shawwal, 1), isFalse);
      // One can always go back to what is calculated.
      expect(moved.allows(_shaban, 0), isTrue);
      expect(moved.allows(_ramadan, 3), isFalse);
    });

    test('can be put back, and the others follow', () {
      final back = plain.moving(_ramadan, -1)!.moving(_ramadan, 0)!;
      expect(back.startOf(_shaban), plain.startOf(_shaban));
      expect(back.asText, isEmpty);
    });

    test('each day still has one date, whatever was moved', () {
      var moved = plain;
      for (final (month, by) in [
        (const HijriMonth(1447, 12), 2),
        (const HijriMonth(1448, 2), -2),
        (_ramadan, -1),
        (_shawwal, -1),
        (const HijriMonth(1449, 1), 2),
      ]) {
        moved = moved.moving(month, by) ?? moved;
      }
      var before = moved.dateOf(Day(2026, 1, 1))!;
      for (
        var day = Day(2026, 1, 2);
        day < Day(2028, 1, 1);
        day = day.addDays(1)
      ) {
        final date = moved.dateOf(day)!;
        expect(moved.dayOf(date), day);
        expect(
          date == HijriDate(before.month, before.day + 1) ||
              date == HijriDate(before.month.after, 1),
          isTrue,
          reason: '$before then $date',
        );
        before = date;
      }
    });
  });

  test('the same day a year later, and 30 becomes 29', () {
    expect(plain.yearAfter(Day(2025, 6, 27)), Day(2026, 6, 17));
    // 1447 has a last month of 30 days and 1448 has not.
    final last = plain.dayOf(_date(1447, 12, 30));
    expect(plain.lengthOf(const HijriMonth(1448, 12)), 29);
    expect(plain.dateOf(plain.yearAfter(last)), _date(1448, 12, 29));
    // It follows a month that was moved.
    final moved = plain.moving(const HijriMonth(1448, 1), 1)!;
    expect(moved.yearAfter(Day(2025, 6, 27)), Day(2026, 6, 18));
  });

  test('is kept as a text, and one that makes no sense changes nothing', () {
    final moved = plain.moving(_ramadan, 1)!.moving(_shaban, 1)!;
    expect(moved.asText, '1448-08:1 1448-09:1');
    expect(HijriCalendar.parse(moved.asText).asText, moved.asText);
    for (final text in [
      '',
      ' ',
      '1448-13:1',
      '1448-09:3',
      '1448-09:0',
      'soon',
      '1448-09',
      '0-01:1',
    ]) {
      expect(HijriCalendar.parse(text).asText, isEmpty, reason: text);
    }
    // The first one stands when two cannot be true together.
    expect(HijriCalendar.parse('1448-08:2 1448-09:-2').asText, '1448-08:2');
    expect(HijriCalendar.parse('x 1448-09:1').asText, '1448-09:1');
  });

  test('a date that does not exist is refused', () {
    expect(() => plain.dayOf(_date(1448, 9, 31)), throwsArgumentError);
    expect(() => plain.dayOf(_date(1448, 9, 0)), throwsArgumentError);
    expect(
      () => plain.startOf(const HijriMonth(1448, 13)),
      throwsArgumentError,
    );
    expect(() => plain.yearAfter(Day(600, 1, 1)), throwsArgumentError);
    expect(() => const HijriMonth(1, 1).before, throwsStateError);
    expect(const HijriMonth(2, 1).before, const HijriMonth(1, 12));
  });
}
