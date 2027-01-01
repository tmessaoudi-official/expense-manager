import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// Where what changes a debt comes from: an entry of an account, what was owed
/// before the app, or the user who said that nothing is owed any more.
enum LoanFrom { entry, start, settled }

/// What changes what a person owes. Its amount is above zero when the user
/// gave, and `at` tells two of the same day apart.
typedef LoanMove = ({String id, Day day, int at, Money amount, LoanFrom from});

/// What one of them was, going by what was owed before it.
enum LoanWay { lent, cameBack, borrowed, givenBack, start, settled }

/// One line of the trail of a person.
final class LoanLine {
  const new({
    required this.move,
    required this.way,
    required this.after,
    this.pair,
  });

  final LoanMove move;
  final LoanWay way;

  /// What the person owes after it, below zero when the user does.
  final Money after;

  /// The only other one that it cancels, when that is certain.
  final LoanMove? pair;

  /// Nothing is owed after it.
  bool get isSettled => after.isZero;
}

/// What a person owes in one currency (`ENG-041`).
final class LoanTrail {
  const new({
    required this.now,
    required this.expected,
    required this.lines,
    required this.gifts,
    required this.coming,
  });

  /// Above zero the person owes the user, below zero the user owes the person.
  final Money now;

  /// What changes it after today.
  final Money expected;

  /// From the oldest to the newest.
  final List<LoanLine> lines;

  /// The loans that may each have been a gift. Several: see [canBeGifts].
  final List<LoanMove> gifts;

  /// The first line with a day to come. Nothing is settled while there is one.
  final LoanMove? coming;

  /// The last line that is no entry: settled, or owed before the app.
  LoanMove? get lastSaid => [
    for (final line in lines)
      if (line.move.from != .entry) line.move,
  ].lastOrNull;

  bool get canSettle => coming == null && !now.isZero;

  /// Whether all of [ids] may be gifts together: without them the person never
  /// gave back more than was lent.
  bool canBeGifts(Set<String> ids) {
    if (ids.isEmpty) return false;
    final left = {...ids};
    var given = Money.zero(now.currency);
    for (final line in lines) {
      if (left.remove(line.move.id)) {
        if (!gifts.contains(line.move)) return false;
        given += line.move.amount;
      }
      if (!given.isZero && line.after < given) return false;
    }
    return left.isEmpty;
  }
}

/// What the [moves] of one person leave owed on the day [today].
LoanTrail loansOf(
  Iterable<LoanMove> moves, {
  required Currency currency,
  required Day today,
}) {
  final sorted = [...moves]
    ..sort(
      (a, b) => switch (a.day.compareTo(b.day)) {
        0 => switch (a.at.compareTo(b.at)) {
          0 => a.id.compareTo(b.id),
          final order => order,
        },
        final order => order,
      },
    );
  var after = Money.zero(currency);
  var now = Money.zero(currency);
  final said = <({LoanMove move, LoanWay way, Money after})>[];
  final pairs = <int, int>{};
  // What is not paid back yet, since nothing was owed or the sides changed.
  final open = <int>[];
  // What was lent since, with the least that was owed after it.
  final lent = <int, Money>{};
  for (final (index, move) in sorted.indexed) {
    if (move.amount.currency != currency) {
      throw ArgumentError.value(move.amount, 'moves', 'Another currency');
    }
    final way = _wayOf(move, after);
    if (way == .cameBack || way == .givenBack) {
      final same = [
        for (final one in open)
          if (sorted[one].amount == -move.amount) one,
      ];
      if (same case [final only]) {
        pairs[index] = only;
        pairs[only] = index;
        open.remove(only);
      }
    } else if (way != .settled) {
      open.add(index);
    }
    final before = after;
    after += move.amount;
    if (after.isZero ||
        !before.isZero && before.isNegative != after.isNegative) {
      open.clear();
      lent.clear();
    } else if (way == .lent) {
      lent[index] = after;
    }
    lent.updateAll((_, least) => after < least ? after : least);
    if (move.day <= today) now = after;
    said.add((move: move, way: way, after: after));
  }
  final coming = sorted.where((move) => move.day > today).firstOrNull;
  return LoanTrail(
    now: now,
    expected: after - now,
    coming: coming,
    gifts: [
      if (coming == null)
        for (final MapEntry(key: index, value: least) in lent.entries)
          if (!pairs.containsKey(index) && sorted[index].amount <= least)
            sorted[index],
    ],
    lines: [
      for (final (index, (:move, :way, :after)) in said.indexed)
        LoanLine(
          move: move,
          way: way,
          after: after,
          pair: switch (pairs[index]) {
            final other? => sorted[other],
            null => null,
          },
        ),
    ],
  );
}

LoanWay _wayOf(LoanMove move, Money before) => switch (move.from) {
  .start => .start,
  .settled => .settled,
  .entry when move.amount.isNegative =>
    before.isNegative || before.isZero ? .borrowed : .cameBack,
  .entry => before.isNegative ? .givenBack : .lent,
};
