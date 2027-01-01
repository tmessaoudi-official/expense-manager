import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

LoanMove _move(
  int minor,
  Day day, {
  String id = 'one',
  LoanFrom from = .entry,
  Currency? currency,
  int at = 0,
}) => (
  id: id,
  day: day,
  at: at,
  amount: Money(minor, currency ?? _eur),
  from: from,
);

Day _on(int day) => Day(2027, 1, day);

LoanTrail _of(List<LoanMove> moves, {Day? today, Currency? currency}) =>
    loansOf(
      moves,
      currency: currency ?? _eur,
      today: today ?? Day(2027, 12, 31),
    );

/// "lent 20000", the pair of each after "=", and "." where nothing is owed.
List<String> _lines(LoanTrail owed) => [
  for (final line in owed.lines) _said(line),
];

String _said(LoanLine line) {
  final pair = switch (line.pair) {
    final pair? => ' = ${pair.id}',
    null => '',
  };
  return '${line.way.name} ${line.after.minor}$pair'
      '${line.isSettled ? '.' : ''}';
}

void main() {
  test('eng_041_v_1', () {
    final owed = _of([
      _move(20000, _on(3), id: 'gave'),
      _move(-20000, Day(2027, 3, 12), id: 'back'),
    ]);
    expect(owed.now.minor, 0);
    expect(_lines(owed), ['lent 20000 = back', 'cameBack 0 = gave.']);
  });

  test('eng_041_v_2', () {
    final owed = _of([
      _move(10000, _on(1), id: 'a'),
      _move(5000, _on(2), id: 'b'),
      _move(-10000, _on(3), id: 'c'),
    ]);
    expect(owed.now.minor, 5000);
    expect(_lines(owed), ['lent 10000 = c', 'lent 15000', 'cameBack 5000 = a']);
  });

  test('eng_041_v_3', () {
    final owed = _of([
      _move(5000, _on(1), id: 'a'),
      _move(5000, _on(2), id: 'b'),
      _move(-5000, _on(3), id: 'c'),
    ]);
    expect(owed.now.minor, 5000);
    expect(_lines(owed), ['lent 5000', 'lent 10000', 'cameBack 5000']);
  });

  test('eng_041_v_4', () {
    final borrowed = _move(-30000, _on(1), id: 'a');
    expect(_lines(_of([borrowed])), ['borrowed -30000']);
    final owed = _of([borrowed, _move(10000, _on(2), id: 'b')]);
    expect(owed.now.minor, -20000);
    expect(_lines(owed), ['borrowed -30000', 'givenBack -20000']);
  });

  test('eng_041_v_5', () {
    final moves = [
      _move(20000, _on(3), id: 'a'),
      _move(-20000, Day(2027, 2, 1), id: 'b'),
    ];
    final before = _of(moves, today: _on(10));
    expect(before.now.minor, 20000);
    expect(before.expected.minor, -20000);
    final after = _of(moves, today: Day(2027, 2, 1));
    expect(after.now.minor, 0);
    expect(after.expected.minor, 0);
  });

  test('eng_041_v_6', () {
    final others = [
      _move(8000, _on(1), id: 'start', from: .start),
      _move(-10000, _on(5), id: 'settled', from: .settled),
    ];
    final owed = _of([...others, _move(2000, _on(2), id: 'a')]);
    expect(owed.now.minor, 0);
    expect(_lines(owed), ['start 8000', 'lent 10000', 'settled 0.']);
    expect(_of(others).now.minor, -2000);
  });

  test('eng_041_v_7', () {
    final owed = _of([_move(100000, _on(1), currency: _tnd)], currency: _tnd);
    expect(owed.now, Money(100000, _tnd));
  });

  test('eng_041_v_8', () {
    final owed = _of([
      _move(5000, _on(1), id: 'a'),
      _move(-8000, _on(2), id: 'b'),
      _move(3000, _on(3), id: 'c'),
    ]);
    expect(_lines(owed), ['lent 5000', 'cameBack -3000', 'givenBack 0.']);
  });

  test('eng_041_v_9', () {
    final owed = _of(const []);
    expect(owed.now.minor, 0);
    expect(owed.expected.minor, 0);
    expect(owed.lines, isEmpty);
  });

  List<String> gifts(LoanTrail owed) => [for (final one in owed.gifts) one.id];

  test('eng_041_v_10', () {
    final owed = _of([
      _move(10000, _on(1), id: 'a'),
      _move(5000, Day(2027, 3, 1), id: 'b'),
      _move(-5000, Day(2027, 4, 1), id: 'c'),
    ]);
    expect(owed.now.minor, 10000);
    expect(gifts(owed), ['a']);
  });

  test('eng_041_v_11', () {
    final owed = _of([
      _move(8000, _on(1), id: 's', from: .start),
      _move(5000, _on(2), id: 'a'),
      _move(-6000, _on(3), id: 'c'),
    ]);
    expect(owed.now.minor, 7000);
    expect(gifts(owed), ['a']);
    final awaited = _of([
      _move(20000, _on(3), id: 'a'),
      _move(-20000, Day(2027, 2, 1), id: 'c'),
    ], today: _on(10));
    expect(gifts(awaited), isEmpty);
    expect((awaited.coming?.id, awaited.canSettle), ('c', false));
  });

  test('eng_041_v_12', () {
    final owed = _of([
      _move(5000, _on(1), id: 'january'),
      _move(-3000, Day(2027, 2, 1), id: 'back'),
      _move(4000, Day(2027, 3, 1), id: 'march'),
    ]);
    expect(owed.now.minor, 6000);
    expect([for (final one in owed.gifts) one.id], ['march']);
  });

  test('eng_041_v_13', () {
    final moves = [
      _move(5000, _on(1), id: 'january'),
      _move(-8000, Day(2027, 2, 1), id: 'february'),
      _move(10000, Day(2027, 3, 1), id: 'march'),
    ];
    final owed = _of(moves);
    expect(owed.now.minor, 7000);
    expect(owed.gifts, isEmpty);
    expect(
      _lines(_of([...moves, _move(-5000, Day(2027, 4, 1), id: 'april')])),
      ['lent 5000', 'cameBack -3000', 'givenBack 7000', 'cameBack 2000'],
    );
  });

  test('several are gifts together for what was out all along', () {
    final owed = _of([
      _move(1000, _on(1), id: 'a', from: .start),
      _move(4000, _on(2), id: 'b'),
      _move(3000, _on(3), id: 'c'),
      _move(-3500, _on(4), id: 'd'),
      _move(2000, _on(5), id: 'e'),
    ]);
    // 1000, 5000, 8000, 4500, 6500.
    expect([for (final one in owed.gifts) one.id], ['b', 'c', 'e']);
    expect(owed.canBeGifts({'b'}), isTrue);
    expect(owed.canBeGifts({'c', 'e'}), isTrue);
    // For no more than what is owed today, and for more than was out before.
    expect(owed.canBeGifts({'b', 'c'}), isFalse);
    expect(owed.canBeGifts({'b', 'e'}), isTrue);
    expect(owed.canBeGifts({'a'}), isFalse);
    expect(owed.canBeGifts({'d'}), isFalse);
    expect(owed.canBeGifts(const {}), isFalse);
  });

  test('only what was lent since nothing was owed may be a gift', () {
    final moves = [
      _move(5000, _on(1), id: 'a'),
      _move(-5000, _on(2), id: 's', from: .settled),
      _move(3000, _on(3), id: 'b'),
      _move(4000, _on(4), id: 'c'),
    ];
    expect(gifts(_of(moves)), ['b', 'c']);
    expect(_of(moves).canSettle, isTrue);
    // More than what is owed is paid back in part.
    expect(gifts(_of([...moves, _move(-3500, _on(5), id: 'd')])), ['b']);
    expect(gifts(_of([_move(-3000, _on(1))])), isEmpty);
    final none = _of([_move(5000, _on(1)), _move(-5000, _on(2), id: 'd')]);
    expect(gifts(none), isEmpty);
    expect(none.canSettle, isFalse);
  });

  test('the same day goes by when it was written', () {
    final owed = _of([
      _move(-5000, _on(1), id: 'b', at: 2),
      _move(5000, _on(1), id: 'a', at: 1),
    ]);
    expect(_lines(owed), ['lent 5000 = b', 'cameBack 0 = a.']);
  });

  test('what was settled is the pair of nothing, and ends what was before', () {
    final owed = _of([
      _move(5000, _on(1), id: 'a'),
      _move(-5000, _on(2), id: 's', from: .settled),
      _move(5000, _on(3), id: 'b'),
      _move(-5000, _on(4), id: 'c'),
    ]);
    expect(_lines(owed), [
      'lent 5000',
      'settled 0.',
      'lent 5000 = c',
      'cameBack 0 = b.',
    ]);
  });

  test('another currency is refused', () {
    expect(() => _of([_move(1, _on(1), currency: _tnd)]), throwsArgumentError);
  });
}
