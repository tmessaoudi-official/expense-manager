import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What arrived on an account, or what left it when it is below zero. What
/// arrived can have a last day of use (`LED-015`), and what takes it off once
/// it has passed names that day.
typedef Moved = ({Day day, Money amount, Day? expiresOn});

/// What is left to use by a day.
typedef LeftUntil = ({Day on, Money left});

/// What is left of each amount that has a last day (`ENG-034`).
final class LastDays {
  const new _({required this.open, required this.passed});

  /// From what moved on the account until [today], in any order, with what it
  /// started with. The [balance] has the last word.
  factory of(
    Iterable<Moved> moves, {
    required Money balance,
    required Day today,
  }) {
    final nothing = Money.zero(balance.currency);
    bool isIn(Moved one) => !one.amount.isNegative;
    final ordered =
        [for (final (index, one) in moves.indexed) (index: index, of: one)]
          ..sort(
            (a, b) => switch (a.of.day.compareTo(b.of.day)) {
              // What arrived comes before what left.
              0 when isIn(a.of) != isIn(b.of) => isIn(a.of) ? -1 : 1,
              0 => a.index.compareTo(b.index),
              final days => days,
            },
          );
    final held = <({Day? until, Money left})>[];

    /// Takes [amount], above zero, on [day], from what had the last day [named]
    /// first. Gives what was not there.
    Money take(Money amount, Day day, [Day? named]) {
      var missing = amount;
      int turn(Day? until) => switch (until) {
        final day? when day == named => 0,
        final last? when last < day => 2,
        _ => 1,
      };
      for (var now = 0; now <= 2; now++) {
        for (final (index, (:until, :left)) in held.indexed) {
          if (turn(until) != now) continue;
          final taken = left < missing ? left : missing;
          held[index] = (until: until, left: left - taken);
          missing -= taken;
        }
      }
      return missing;
    }

    var lacking = nothing;
    for (final (index: _, of: (:day, :amount, :expiresOn)) in ordered) {
      if (amount.isNegative) {
        lacking += take(-amount, day, expiresOn);
      } else {
        final kept = amount < lacking ? amount : lacking;
        lacking -= kept;
        held.add((until: expiresOn, left: amount - kept));
      }
    }
    final all = held.fold(nothing, (sum, one) => sum + one.left);
    if (balance < all) take(all - balance, today);

    final byDay = <Day, Money>{};
    for (final (:until, :left) in held) {
      if (until == null || left.isZero) continue;
      byDay[until] = (byDay[until] ?? nothing) + left;
    }
    final days = byDay.keys.toList()..sort();
    return ._(
      open: [
        for (final day in days)
          if (day >= today) (on: day, left: byDay[day]!),
      ],
      passed: [
        for (final day in days)
          if (day < today) (on: day, left: byDay[day]!),
      ],
    );
  }

  /// The nearest first.
  final List<LeftUntil> open;

  /// Their day is behind, and something is left of them all the same.
  final List<LeftUntil> passed;
}
