import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// Which accounts are to be checked this month (`ENG-044`).
final _today = Day(2027, 2, 5);

CheckState _of({
  Day? checked,
  bool agrees = true,
  bool isEmpty = false,
  int moved = 0,
  Day? written,
  Day? today,
}) => checkState(
  checkedOn: checked,
  agrees: agrees,
  isEmpty: isEmpty,
  moved: moved,
  writtenOn: written ?? Day(2026, 1, 1),
  today: today ?? _today,
);

void main() {
  test('eng_044_v_1', () {
    expect(_of(checked: Day(2027, 1, 31), moved: 3), CheckState.checked);
    expect(_of(checked: Day(2027, 1, 30), moved: 3), CheckState.toCheck);
  });

  test('eng_044_v_2', () {
    expect(_of(checked: Day(2026, 12, 20)), CheckState.still);
    expect(_of(checked: Day(2026, 12, 20), moved: 1), CheckState.toCheck);
  });

  test('eng_044_v_3', () {
    final written = Day(2027, 1, 12);
    expect(_of(written: written), CheckState.toCheck);
    expect(_of(written: written, isEmpty: true), CheckState.still);
  });

  test('eng_044_v_4', () {
    final written = Day(2027, 2, 4);
    expect(_of(written: written, moved: 9), CheckState.still);
    expect(
      _of(written: written, moved: 9, today: Day(2027, 3, 3)),
      CheckState.toCheck,
    );
  });

  test('eng_044_v_5', () {
    // What was written after a count counts as a movement, whatever its day:
    // the store says so.
    expect(_of(checked: Day(2027, 1, 10), moved: 1), CheckState.toCheck);
  });

  test('eng_044_v_6', () {
    expect(_of(checked: Day(2027, 2, 1), agrees: false), CheckState.toCheck);
    // Even one that was written down this month.
    expect(
      _of(checked: Day(2027, 2, 2), agrees: false, written: Day(2027, 2, 1)),
      CheckState.toCheck,
    );
  });

  test('eng_044_v_7', () {
    expect(_of(isEmpty: true), CheckState.still);
  });

  test('eng_044_v_8', () {
    expect(_of(checked: Day(2027, 2, 1), moved: 3), CheckState.checked);
  });

  test('eng_044_v_9', () {
    expect(_of(checked: Day(2027, 2, 6), moved: 1), CheckState.checked);
  });

  test('the card and the reminder begin on one day of the month', () {
    expect(isTimeToCheck(Day(2027, 2, dayToCheck - 1)), isFalse);
    expect(isTimeToCheck(Day(2027, 2, dayToCheck)), isTrue);
    expect(isTimeToCheck(Day(2027, 2, 28)), isTrue);
  });

  test('the last day of the month before is the limit, in January too', () {
    final today = Day(2027, 1, 3);
    expect(
      _of(checked: Day(2026, 12, 31), moved: 1, today: today),
      CheckState.checked,
    );
    expect(
      _of(checked: Day(2026, 12, 30), moved: 1, today: today),
      CheckState.toCheck,
    );
  });
}
