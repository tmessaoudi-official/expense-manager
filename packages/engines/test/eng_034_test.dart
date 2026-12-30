import 'dart:math';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

Money _eur(int minor) => Money(minor, Currency.of('EUR'));

extension on (int, int) {
  int compareTo((int, int) other) =>
      $1 == other.$1 ? $2.compareTo(other.$2) : $1.compareTo(other.$1);
}

final _march = Day(2027, 3, 31);
final _today = Day(2026, 12, 30);

Moved _moved(int amount, int day, {Day? until}) =>
    (day: Day(2026, 12, day), amount: _eur(amount), expiresOn: until);

/// What is left by each last day, then of those that have passed.
List<String> _left(List<Moved> moves, {int? balance, Day? today}) {
  final LastDays(:open, :passed) = LastDays.of(
    moves,
    balance: _eur(
      balance ?? moves.fold(0, (all, one) => all + one.amount.minor),
    ),
    today: today ?? _today,
  );
  return [
    for (final (:on, :left) in open) '$on ${left.minor}',
    for (final (:on, :left) in passed) 'passed $on ${left.minor}',
  ];
}

void main() {
  group('what is left of each amount that has a last day', () {
    final two = [_moved(3000, 1, until: _march), _moved(4000, 10)];

    test('eng_034_v_1', () {
      expect(_left([...two, _moved(-2000, 12)]), ['2027-03-31 1000']);
    });

    test('eng_034_v_2', () {
      expect(_left([...two, _moved(-4500, 12)]), isEmpty);
    });

    test('eng_034_v_3', () {
      expect(
        _left([
          _moved(1000, 1),
          _moved(3000, 5, until: _march),
          _moved(-2500, 6),
        ]),
        ['2027-03-31 1500'],
      );
    });

    test('eng_034_v_4', () {
      expect(
        _left([
          _moved(3000, 1, until: Day(2026, 12, 15)),
          _moved(4000, 1, until: Day(2027, 6, 30)),
          _moved(-2000, 20),
        ]),
        ['2027-06-30 2000', 'passed 2026-12-15 3000'],
      );
    });

    test('eng_034_v_5', () {
      expect(
        _left([_moved(-2000, 2), _moved(5000, 3, until: Day(2027, 1, 31))]),
        ['2027-01-31 3000'],
      );
    });

    test('eng_034_v_6', () {
      final one = [_moved(3000, 1, until: _march)];
      expect(_left(one, balance: 1200), ['2027-03-31 1200']);
      expect(_left(one, balance: 4500), ['2027-03-31 3000']);
    });

    test('eng_034_v_7', () {
      final passed = Day(2026, 12, 15);
      expect(
        _left([
          _moved(3000, 1, until: passed),
          _moved(4000, 1, until: Day(2027, 6, 30)),
          _moved(-3000, 20, until: passed),
        ]),
        ['2027-06-30 4000'],
      );
    });
  });

  test('an amount can be used on its last day, and has passed after it', () {
    final all = [_moved(3000, 1, until: Day(2026, 12, 30))];
    expect(_left(all), ['2026-12-30 3000']);
    expect(_left(all, today: Day(2026, 12, 31)), ['passed 2026-12-30 3000']);
    // Bought with it on that very day.
    final bought = [
      _moved(3000, 1, until: Day(2026, 12, 12)),
      _moved(4000, 1, until: _march),
      _moved(-1000, 12),
    ];
    expect(_left(bought), ['2027-03-31 4000', 'passed 2026-12-12 2000']);
  });

  test('the order they are given in changes nothing', () {
    final all = [
      _moved(-1500, 10),
      _moved(3000, 10, until: _march),
      _moved(1000, 1, until: Day(2027, 1, 31)),
    ];
    // What arrived on the tenth comes before what left on it.
    expect(_left(all), ['2027-03-31 2500']);
    expect(_left(all.reversed.toList()), ['2027-03-31 2500']);
  });

  test('those of one last day are one, and the nearest comes first', () {
    expect(
      _left([
        _moved(1000, 1, until: _march),
        _moved(2000, 2, until: Day(2027, 1, 31)),
        _moved(500, 3, until: _march),
      ]),
      ['2027-01-31 2000', '2027-03-31 1500'],
    );
  });

  test('what has passed goes only when nothing else is left', () {
    expect(
      _left([
        _moved(3000, 1, until: Day(2026, 12, 15)),
        _moved(1000, 1),
        _moved(-2500, 20),
      ]),
      ['passed 2026-12-15 1500'],
    );
  });

  test('what is taken off beyond what had passed is taken as usual', () {
    final passed = Day(2026, 12, 15);
    expect(
      _left([
        _moved(3000, 1, until: passed),
        _moved(4000, 1, until: _march),
        _moved(-3500, 20, until: passed),
      ]),
      ['2027-03-31 3500'],
    );
  });

  test('says the same as a ledger that holds each cent by itself', () {
    final random = Random(34);
    for (var round = 0; round < 400; round++) {
      final moves = <Moved>[];
      final purse = <({Day? until, int order})>[];
      var owed = 0;
      for (var day = 1; day <= 28; day += 1 + random.nextInt(4)) {
        for (var ins = random.nextInt(3); ins > 0; ins--) {
          final until = random.nextInt(3) == 0
              ? null
              : Day(2026, 12, 1).addDays(random.nextInt(45));
          final cents = 1 + random.nextInt(9);
          moves.add(_moved(cents, day, until: until));
          for (var cent = 0; cent < cents; cent++) {
            if (owed > 0) {
              owed--;
            } else {
              purse.add((until: until, order: moves.length));
            }
          }
        }
        for (var outs = random.nextInt(3); outs > 0; outs--) {
          final on = Day(2026, 12, day);
          final gone = [
            for (final cent in purse)
              if (cent.until case final until? when until < on) until,
          ];
          final names = gone.isNotEmpty && random.nextBool()
              ? gone[random.nextInt(gone.length)]
              : null;
          final cents = 1 + random.nextInt(9);
          moves.add(_moved(-cents, day, until: names));
          for (var cent = 0; cent < cents; cent++) {
            if (purse.isEmpty) {
              owed++;
              continue;
            }
            int rank(({Day? until, int order}) one) => switch (one.until) {
              final until? when until == names => 0,
              final until? when until < on => 2,
              _ => 1,
            };
            final first = purse.reduce(
              (a, b) =>
                  (rank(a), a.order).compareTo((rank(b), b.order)) <= 0 ? a : b,
            );
            purse.remove(first);
          }
        }
      }
      final kept = <String, int>{};
      for (final (:until, order: _) in purse) {
        if (until == null) continue;
        final key = '${until < _today ? 'passed ' : ''}$until';
        kept[key] = (kept[key] ?? 0) + 1;
      }
      expect(
        _left(moves)..sort(),
        [for (final MapEntry(:key, :value) in kept.entries) '$key $value']
          ..sort(),
        reason: 'round $round',
      );
    }
  });

  test('nothing is left of an account below zero, and it does not throw', () {
    expect(_left([_moved(3000, 1, until: _march)], balance: -500), isEmpty);
    expect(_left([]), isEmpty);
  });
}
