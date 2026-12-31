import 'package:engines/engines.dart';
import 'package:test/test.dart';

import 'foresight.dart';

/// When a pocket that will run short is said (`ENG-012` rule 3, `NTF-005`).
void main() {
  Day? warned(
    int? below, [
    List<int> told = const [],
    bool isDueToday = false,
  ]) => warnedAbout(
    below == null ? null : ahead(below),
    today: today,
    told: [for (final one in told) ahead(one)],
    isDueToday: isDueToday,
  );

  test('within ten days, and not of today', () {
    expect(warned(1), ahead(1));
    expect(warned(10), ahead(10));
    expect(warned(11), isNull);
    // It is there already: the first page says it.
    expect(warned(0), isNull);
    expect(warned(null), isNull);
  });

  test('what was to be said this morning still is, of today', () {
    // Seen yesterday, for today.
    expect(warned(0, [], true), ahead(0));
    expect(warned(null, [], true), isNull);
    expect(warned(11, [], true), isNull);
    // It was no part of what was told before: that day had passed.
    expect(warned(0, [-2], true), ahead(0));
  });

  test('one that was told covers the ten days around it', () {
    // The day moves with each purchase: the same warning.
    expect(warned(6, [4]), ahead(4));
    expect(warned(4, [6]), ahead(6));
    expect(warned(1, [10]), ahead(10));
    expect(warned(10, [0]), ahead(0));
    // It holds while the money is short, too.
    expect(warned(0, [-2]), ahead(-2));
    expect(warned(0, [-11]), isNull);
  });

  test('one whose day has passed says nothing of the days to come', () {
    expect(warned(9, [-1]), ahead(9));
    expect(warned(1, [-1]), ahead(1));
  });

  test('of several that were told, the nearest', () {
    expect(warned(5, [1, 6]), ahead(6));
    expect(warned(0, [-4, -3]), ahead(-3));
    // One whose day has passed gives way to one that still holds.
    expect(warned(0, [-2, 3]), ahead(3));
  });

  test(
    'what is clear again is not said',
    () => expect(warned(null, [4]), null),
  );
}
