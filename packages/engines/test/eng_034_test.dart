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
List<String> _left(
  List<Moved> moves, {
  int? balance,
  Day? today,
  List<KeptMoney> kept = const [],
}) {
  final LastDays(:open, :passed) = LastDays.of(
    moves,
    kept: kept,
    balance: _eur(
      balance ?? moves.fold(0, (all, one) => all + one.amount.minor),
    ),
    today: today ?? _today,
  );
  String said(LeftUntil one) => [
    '${one.on} ${one.left.minor}',
    if (!one.keptBefore.isZero) 'kept ${one.keptBefore.minor}',
  ].join(' ');
  return [
    for (final one in open) said(one),
    for (final one in passed) 'passed ${said(one)}',
  ];
}

const _february = ExpiresEachYear(month: 2, day: 31, yearsAfter: 1);

KeptMoney _kept(int amount, {required Day on, Day? expired, Day? until}) => (
  day: on,
  expiredOn: expired ?? Day(2027, 2, 28),
  amount: _eur(amount),
  until: until ?? Day(2028, 2, 29),
);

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

  group('the rule of an account', () {
    test('eng_034_v_8', () {
      expect(_february.of(Day(2026, 12, 30)), Day(2027, 2, 28));
      expect(_february.of(Day(2027, 1, 2)), Day(2028, 2, 29));
      expect(
        _february.next(Day(2027, 2, 28), today: Day(2027, 3, 1)),
        Day(2028, 2, 29),
      );
      const march = ExpiresEachYear(month: 3, day: 31);
      expect(march.of(Day(2027, 3, 31)), Day(2027, 3, 31));
      expect(march.of(Day(2027, 4, 1)), Day(2028, 3, 31));
    });

    test('eng_034_v_9', () {
      Day after(int count, ExpiryUnit unit, Day day) =>
          ExpiresAfter(count, unit).of(day);
      expect(after(3, .month, Day(2026, 11, 30)), Day(2027, 2, 28));
      expect(after(1, .year, Day(2028, 2, 29)), Day(2029, 2, 28));
      expect(after(90, .day, Day(2026, 12, 30)), Day(2027, 3, 30));
      // Answered years later, and the end of a month stays the end.
      expect(
        const ExpiresAfter(
          1,
          .month,
        ).next(Day(2027, 1, 31), today: Day(2027, 3, 5)),
        Day(2027, 3, 31),
      );
      expect(
        _february.next(Day(2027, 2, 28), today: Day(2029, 6, 1)),
        Day(2030, 2, 28),
      );
    });
  });

  group('what the user said of money whose day has passed', () {
    final february = Day(2027, 2, 28);
    final first = Day(2027, 3, 1);
    final all = [_moved(6000, 1, until: february)];

    test('eng_034_v_10', () {
      expect(_left(all, today: first), ['passed 2027-02-28 6000']);
      final kept = [_kept(6000, on: first)];
      expect(_left(all, today: first, kept: kept), [
        '2028-02-29 6000 kept 6000',
      ]);
      // And so on: it passes again, and is kept again.
      final again = Day(2028, 3, 2);
      expect(_left(all, today: again, kept: kept), [
        'passed 2028-02-29 6000 kept 6000',
      ]);
      final twice = _kept(
        6000,
        on: again,
        expired: Day(2028, 2, 29),
        until: Day(2029, 2, 28),
      );
      expect(_left(all, today: again, kept: [...kept, twice]), [
        '2029-02-28 6000 kept 6000',
      ]);
    });

    test('eng_034_v_11', () {
      final moves = [
        ...all,
        (day: Day(2027, 1, 2), amount: _eur(4000), expiresOn: Day(2028, 2, 29)),
        // What was not kept is taken off with it.
        (day: first, amount: _eur(-3500), expiresOn: february),
      ];
      final kept = [_kept(2500, on: first)];
      expect(_left(moves, today: first, kept: kept), [
        '2028-02-29 6500 kept 2500',
      ]);
      // The older money goes first.
      final spent = (
        day: Day(2027, 3, 5),
        amount: _eur(-3000),
        expiresOn: null as Day?,
      );
      expect(_left([...moves, spent], today: Day(2027, 3, 6), kept: kept), [
        '2028-02-29 3500',
      ]);
    });

    test('eng_034_v_12', () {
      final kept = [_kept(6000, on: first)];
      // A purchase of before, typed late, was made with it.
      final late = (
        day: Day(2027, 2, 20),
        amount: _eur(-1000),
        expiresOn: null as Day?,
      );
      expect(_left([...all, late], today: first, kept: kept), [
        '2028-02-29 5000 kept 5000',
      ]);
      // More was there after all: the app asks about the difference.
      final more = (
        day: Day(2027, 1, 5),
        amount: _eur(500),
        expiresOn: february as Day?,
      );
      expect(_left([...all, more], today: first, kept: kept), [
        '2028-02-29 6000 kept 6000',
        'passed 2027-02-28 500',
      ]);
    });

    test('what left that day left before the answer', () {
      final valid = (
        day: Day(2027, 1, 2),
        amount: _eur(4000),
        expiresOn: null as Day?,
      );
      final spent = (day: first, amount: _eur(-9000), expiresOn: null as Day?);
      expect(
        _left(
          [...all, valid, spent],
          today: first,
          kept: [_kept(1000, on: first)],
        ),
        ['2028-02-29 1000 kept 1000'],
      );
    });

    test('one that was decided for a later day is not known yet', () {
      expect(
        _left(
          all,
          today: first,
          kept: [_kept(6000, on: first.addDays(1))],
        ),
        ['passed 2027-02-28 6000'],
      );
    });
  });

  test('eng_034_v_13', () {
    final february = Day(2027, 2, 28);
    LastDays days(List<Moved> more) => LastDays.of(
      [
        _moved(6000, 1, until: february),
        (day: Day(2027, 1, 2), amount: _eur(4000), expiresOn: null),
        (day: Day(2027, 3, 1), amount: _eur(-6000), expiresOn: february),
        ...more,
      ],
      balance: _eur(4000),
      today: Day(2027, 3, 15),
    );
    List<String> tooMuch(List<Moved> more) => [
      for (final (:on, :amount) in days(more).tooMuch) '$on ${amount.minor}',
    ];
    Moved spent(Day day) => (day: day, amount: _eur(-1000), expiresOn: null);
    expect(tooMuch([]), isEmpty);
    expect(tooMuch([spent(Day(2027, 3, 10))]), isEmpty);
    // Made with that money, before it passed: less was left to take off.
    expect(tooMuch([spent(Day(2027, 2, 20))]), ['2027-02-28 1000']);
  });

  test('eng_034_v_14', () {
    final february = Day(2027, 2, 28);
    final first = Day(2027, 3, 1);
    List<String> tooMuch(List<Moved> more, {int off = 2000}) => [
      for (final (:on, :amount) in LastDays.of(
        [
          _moved(6000, 1, until: february),
          (day: first, amount: _eur(-off), expiresOn: february),
          ...more,
        ],
        balance: _eur(9000),
        today: Day(2027, 3, 15),
        kept: [
          (
            day: Day(2027, 3, 2),
            expiredOn: february,
            amount: _eur(4000),
            until: Day(2028, 2, 29),
          ),
        ],
      ).tooMuch)
        '$on ${amount.minor}',
    ];
    Moved spent(int amount) =>
        (day: Day(2027, 2, 20), amount: _eur(-amount), expiresOn: null);
    expect(tooMuch([]), isEmpty);
    expect(tooMuch([spent(1000)]), ['2027-02-28 1000']);
    // Never more than was taken off.
    expect(tooMuch([spent(3000)]), ['2027-02-28 2000']);
    // Bought with what was kept, on the day it was said.
    final second = Day(2027, 3, 2);
    expect(
      tooMuch([(day: second, amount: _eur(-1000), expiresOn: null)]),
      isEmpty,
    );
    expect(tooMuch([spent(5000)]), ['2027-02-28 2000']);
    // Corrected, nothing is said any more.
    expect(tooMuch([spent(1000)], off: 1000), isEmpty);
  });

  test('what is left of each arrival is known, without what was kept', () {
    final days = LastDays.of(
      [
        _moved(1000, 1),
        _moved(6000, 2, until: Day(2027, 2, 28)),
        _moved(2000, 3),
        _moved(500, 3),
        _moved(-1200, 4),
      ],
      kept: [_kept(2000, on: Day(2027, 3, 1))],
      balance: _eur(8300),
      today: Day(2027, 3, 2),
    );
    expect(
      [
        for (final (:day, :until, :left) in days.arrived)
          '$day $until ${left.minor}',
      ],
      ['2026-12-02 2027-02-28 3800', '2026-12-03 null 2500'],
    );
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

  group('what was taken off in excess', () {
    final february = Day(2027, 2, 28);
    final after = Day(2028, 2, 29);
    final later = Day(2029, 2, 28);
    Moved on(Day day, int amount, {Day? until}) =>
        (day: day, amount: _eur(amount), expiresOn: until);
    LastDays days(List<Moved> moves, [List<KeptMoney> kept = const []]) => .of(
      moves,
      kept: kept,
      balance: _eur(moves.fold(0, (all, one) => all + one.amount.minor)),
      today: Day(2028, 3, 15),
    );
    List<String> tooMuch(LastDays days) => [
      for (final (:on, :amount) in days.tooMuch) '$on ${amount.minor}',
    ];
    final late = on(Day(2026, 11, 20), -1000);

    test('is said once, and not of what was kept again after', () {
      final kept = [
        _kept(4000, on: Day(2027, 3, 2)),
        _kept(3000, on: Day(2028, 3, 2), expired: after, until: later),
      ];
      List<Moved> moves({int first = 2000}) => [
        _moved(6000, 1, until: february),
        on(Day(2027, 3, 1), -first, until: february),
        on(Day(2028, 3, 1), -1000, until: after),
      ];
      expect(tooMuch(days(moves(), kept)), isEmpty);
      final now = days([...moves(), late], kept);
      expect(tooMuch(now), ['2027-02-28 1000']);
      expect(now.open.single.left.minor, 2000);
      final fixed = days([...moves(first: 1000), late], kept);
      expect(tooMuch(fixed), isEmpty);
      expect(fixed.open.single.left.minor, 3000);
    });

    test('is said once, and not of what was taken off after', () {
      List<Moved> moves({int first = 6000}) => [
        _moved(6000, 1, until: february),
        on(Day(2027, 1, 2), 4000, until: after),
        on(Day(2027, 3, 1), -first, until: february),
        on(Day(2028, 3, 1), -4000, until: after),
      ];
      expect(tooMuch(days([...moves(), late])), ['2027-02-28 1000']);
      expect(tooMuch(days([...moves(first: 5000), late])), isEmpty);
    });

    test('is not what was bought on the day of the answer', () {
      final day = Day(2027, 3, 4);
      final kept = [_kept(4000, on: day)];
      List<Moved> moves(int bought) => [
        _moved(6000, 1, until: february),
        on(Day(2027, 3, 1), -2000, until: february),
        on(Day(2027, 3, 1), 1000),
        on(day, -bought),
      ];
      for (final bought in [1000, 2500, 4500]) {
        expect(tooMuch(days(moves(bought), kept)), isEmpty, reason: '$bought');
      }
    });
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
