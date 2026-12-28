import 'package:engines/engines.dart';
import 'package:test/test.dart';

void main() {
  test('a month has a first and a last day, leap years too', () {
    expect(const Month(2026, 12).first, Day(2026, 12, 1));
    expect(const Month(2026, 12).last, Day(2026, 12, 31));
    expect(const Month(2027, 2).last, Day(2027, 2, 28));
    expect(const Month(2028, 2).last, Day(2028, 2, 29));
    expect(Month.of(Day(2026, 12, 28)), const Month(2026, 12));
  });

  test('months follow each other over the end of a year', () {
    expect(const Month(2026, 12).next, const Month(2027, 1));
    expect(const Month(2027, 1).previous, const Month(2026, 12));
    expect(const Month(2027, 1).plus(-12), const Month(2026, 1));
    expect(const Month(2026, 12).plus(13), const Month(2028, 1));
    expect(const Month(2026, 3).plus(0), const Month(2026, 3));
    expect(const Month(2027, 2).monthsSince(const Month(2026, 11)), 3);
    expect(const Month(2026, 11).monthsSince(const Month(2027, 2)), -3);
  });

  test('months are compared by their time, not by their number', () {
    expect(const Month(2026, 12) < const Month(2027, 1), isTrue);
    expect(const Month(2027, 1) < const Month(2026, 12), isFalse);
    expect(const Month(2026, 12) < const Month(2026, 12), isFalse);
    expect(
      {Month.of(Day(2026, 12, 1)), Month.of(Day(2026, 12, 9))},
      {const Month(2026, 12)},
    );
    expect('${const Month(2027, 3)}', '2027-03');
  });
}
