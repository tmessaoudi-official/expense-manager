import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// One transaction of an account that no statement has confirmed yet.
final class OpenLine {
  const new({required this.id, required this.day, required this.amount});

  final String id;
  final Day day;

  /// Below zero when it left the account.
  final Money amount;
}

/// What can be behind a difference with a statement.
enum Clue {
  /// Another one of the same amount is within three days of it.
  twice,

  /// Turned round, it closes the gap: it was put on the wrong side.
  otherSide,

  /// It is dated after the closing day, and the statement seems to hold it.
  dayAfter,

  /// The statement seems not to hold it yet.
  notYet,
}

/// [stated] by the bank, less what the ledger [computed] (`ENG-007` rule 3).
Money gapBetween({required Money stated, required Money computed}) =>
    stated - computed;

/// What each single line could explain of [gap], the surest first. [later] are
/// dated after the closing day. Nothing is ever corrected from here.
List<({Clue clue, OpenLine line})> cluesTo(
  Money gap, {
  required List<OpenLine> lines,
  required List<OpenLine> later,
}) {
  if (gap.isZero) return const [];
  bool isTwice(OpenLine line) => lines.any(
    (other) =>
        other.id != line.id &&
        other.amount == line.amount &&
        other.day.daysSince(line.day).abs() <= 3,
  );
  return [
    for (final line in lines)
      if (line.amount == -gap)
        (clue: isTwice(line) ? Clue.twice : Clue.notYet, line: line)
      else if (line.amount + line.amount == -gap)
        (clue: Clue.otherSide, line: line),
    for (final line in later)
      if (line.amount == gap) (clue: Clue.dayAfter, line: line),
  ]..sort((a, b) => a.clue.index.compareTo(b.clue.index));
}
