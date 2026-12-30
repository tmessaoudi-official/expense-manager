import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What arrived on an account, or what left it when it is below zero. What
/// arrived can have a last day of use (`LED-015`), and what takes it off once
/// it has passed names that day.
typedef Moved = ({Day day, Money amount, Day? expiresOn});

/// What the user said on a day of money that had expired on another: so much of
/// it can still be used, until a later one.
typedef KeptMoney = ({Day day, Day expiredOn, Money amount, Day until});

/// What is left to use by a day, and how much of it was kept once already after
/// an earlier one.
typedef LeftUntil = ({Day on, Money left, Money keptBefore});

/// How much more was taken off, as past its last day, than was left of it.
typedef TooMuch = ({Day on, Money amount});

/// What is left of what arrived on a day with a last day, if any.
typedef LeftOfDay = ({Day day, Day? until, Money left});

typedef _Held = ({Day day, Day? until, Money left, bool isKept});

/// What is left of each amount that has a last day (`ENG-034`).
final class LastDays {
  const new _({
    required this.open,
    required this.passed,
    required this.arrived,
    required this.tooMuch,
  });

  /// From what moved on the account until [today], in any order, with what it
  /// started with, and from what the user [kept]. The [balance] has the last
  /// word.
  factory of(
    Iterable<Moved> moves, {
    required Money balance,
    required Day today,
    Iterable<KeptMoney> kept = const [],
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
    final held = <_Held>[];

    /// Takes [amount], above zero, on [day], from what had the last day [named]
    /// first. Gives what was not there of it, and of that day.
    ({Money missing, Money beyond}) take(Money amount, Day day, [Day? named]) {
      var missing = amount;
      var beyond = amount;
      int turn(Day? until) => switch (until) {
        final day? when day == named => 0,
        final last? when last < day => 2,
        _ => 1,
      };
      for (var now = 0; now <= 2; now++) {
        for (final (index, one) in held.indexed) {
          if (turn(one.until) != now) continue;
          final taken = one.left < missing ? one.left : missing;
          held[index] = _with(one, left: one.left - taken);
          missing -= taken;
        }
        if (now == 0) beyond = missing;
      }
      return (missing: missing, beyond: beyond);
    }

    final tooMuch = <Day, Money>{};
    final takenOff = <Day, Money>{};
    void add(Map<Day, Money> to, Day day, Money amount) =>
        to[day] = (to[day] ?? nothing) + amount;

    /// What was kept has its new day, and stays in its place. The user saw all
    /// of it: what lacks was taken off in excess, if anything was.
    void keep(KeptMoney said) {
      var missing = said.amount;
      for (var index = 0; index < held.length; index++) {
        final one = held[index];
        if (one.until != said.expiredOn || one.left.isZero) continue;
        if (missing.isZero) return;
        final part = one.left < missing ? one.left : missing;
        missing -= part;
        held[index] = _with(one, left: one.left - part);
        held.insert(++index, (
          day: one.day,
          until: said.until,
          left: part,
          isKept: true,
        ));
      }
      final off = takenOff[said.expiredOn] ?? nothing;
      final excess = off < missing ? off : missing;
      if (excess.isZero) return;
      add(takenOff, said.expiredOn, -excess);
      add(tooMuch, said.expiredOn, excess);
    }

    // Those of one day in the order they were given: one can follow another.
    final answers =
        [
          for (final (index, one) in kept.indexed)
            if (one.day <= today) (index: index, of: one),
        ]..sort(
          (a, b) => switch (a.of.day.compareTo(b.of.day)) {
            0 => a.index.compareTo(b.index),
            final days => days,
          },
        );
    var answered = 0;

    /// The answers of the days before [day], or all of them.
    void answer([Day? day]) {
      while (answered < answers.length &&
          (day == null || answers[answered].of.day < day)) {
        keep(answers[answered++].of);
      }
    }

    var lacking = nothing;
    for (final (index: _, of: (:day, :amount, :expiresOn)) in ordered) {
      // What moved on the day of an answer moved before it.
      answer(day);
      if (amount.isNegative) {
        final (:missing, :beyond) = take(-amount, day, expiresOn);
        lacking += missing;
        if (expiresOn != null) {
          if (!beyond.isZero) add(tooMuch, expiresOn, beyond);
          add(takenOff, expiresOn, -amount - beyond);
        }
      } else {
        final gone = amount < lacking ? amount : lacking;
        lacking -= gone;
        held.add((
          day: day,
          until: expiresOn,
          left: amount - gone,
          isKept: false,
        ));
      }
    }
    answer();
    final all = held.fold(nothing, (sum, one) => sum + one.left);
    if (balance < all) take(all - balance, today);

    final byDay = <Day, LeftUntil>{};
    final arrived = <(Day, Day?), Money>{};
    for (final (:day, :until, :left, :isKept) in held) {
      if (left.isZero) continue;
      if (!isKept) {
        arrived[(day, until)] = (arrived[(day, until)] ?? nothing) + left;
      }
      if (until == null) continue;
      final before =
          byDay[until] ?? (on: until, left: nothing, keptBefore: nothing);
      byDay[until] = (
        on: until,
        left: before.left + left,
        keptBefore: isKept ? before.keptBefore + left : before.keptBefore,
      );
    }
    final days = byDay.keys.toList()..sort();
    return ._(
      open: [
        for (final day in days)
          if (day >= today) byDay[day]!,
      ],
      passed: [
        for (final day in days)
          if (day < today) byDay[day]!,
      ],
      arrived: [
        for (final MapEntry(key: (day, until), value: left) in arrived.entries)
          (day: day, until: until, left: left),
      ],
      tooMuch: [
        for (final day in tooMuch.keys.toList()..sort())
          (on: day, amount: tooMuch[day]!),
      ],
    );
  }

  static _Held _with(_Held one, {required Money left}) =>
      (day: one.day, until: one.until, left: left, isKept: one.isKept);

  /// The nearest first.
  final List<LeftUntil> open;

  /// Their day is behind, and something is left of them all the same.
  final List<LeftUntil> passed;

  /// What is left of each arrival, in the order they came, without what was
  /// kept since: an answer gave that its day.
  final List<LeftOfDay> arrived;

  /// A purchase of before was typed after the rest had been taken off, say.
  final List<TooMuch> tooMuch;
}
