import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
Money _of(int minor) => Money(minor, _eur);

OpenLine _line(String id, int minor, [int day = 10]) =>
    OpenLine(id: id, day: Day(2026, 11, day), amount: _of(minor));

List<(Clue, String)> _clues(
  int gap,
  List<OpenLine> lines, [
  List<OpenLine> later = const [],
]) => [
  for (final (:clue, :line) in cluesTo(_of(gap), lines: lines, later: later))
    (clue, line.id),
];

void main() {
  test('the gap is what the bank says less what the ledger says', () {
    // Vector 2 of ENG-007.
    expect(gapBetween(stated: _of(80000), computed: _of(81240)), _of(-1240));
  });

  test('a purchase the bank has not booked is a clue', () {
    // The ledger took 12,40 the bank has not: the bank says more.
    expect(_clues(1240, [_line('a', -1240), _line('b', -500)]), [
      (Clue.notYet, 'a'),
    ]);
    expect(_clues(-1240, [_line('a', -1240)]), isEmpty);
  });

  test('two of the same amount within three days are one too many', () {
    expect(_clues(500, [_line('a', -500), _line('b', -500, 13)]), [
      (Clue.twice, 'a'),
      (Clue.twice, 'b'),
    ]);
    expect(_clues(500, [_line('a', -500), _line('b', -500, 14)]), [
      (Clue.notYet, 'a'),
      (Clue.notYet, 'b'),
    ]);
  });

  test('money put on the wrong side makes a gap of twice its amount', () {
    // 30,00 came in, and was typed as spent.
    expect(_clues(6000, [_line('a', -3000)]), [(Clue.otherSide, 'a')]);
    expect(_clues(-6000, [_line('a', 3000)]), [(Clue.otherSide, 'a')]);
  });

  test('one dated just after the closing day may be on the statement', () {
    expect(_clues(-700, [], [_line('a', -700), _line('b', 700)]), [
      (Clue.dayAfter, 'a'),
    ]);
  });

  test('the surest comes first, and no gap needs no clue', () {
    final lines = [_line('late', -400), _line('turned', -200)];
    expect(_clues(400, lines, [_line('after', 400)]), [
      (Clue.otherSide, 'turned'),
      (Clue.dayAfter, 'after'),
      (Clue.notYet, 'late'),
    ]);
    expect(_clues(0, [_line('a', 0)]), isEmpty);
  });
}
