import 'dart:math';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

final DateTime _now = DateTime.utc(2026, 3, 8, 12);

ReminderKey _key(int number) => (.due, 'a$number', Day(2026, 3, 10), '0');
DateTime _in(int minutes) => _now.add(Duration(minutes: minutes));

/// The hour it had, when that comes sooner.
DateTime Function(DateTime) _notBefore(DateTime soonest) =>
    (at) => at.isBefore(soonest) ? at : soonest;

Map<ReminderKey, Planned> _plan({
  Map<int, int> wanted = const {},
  Map<int, (int, PlannedState)> plan = const {},
  OnPhone phone = const OnPhone(),
  int soonest = 1,
  int most = remindersHanded,
}) => planReminders(
  wanted: {
    for (final MapEntry(:key, :value) in wanted.entries) _key(key): _in(value),
  },
  plan: {
    for (final MapEntry(:key, value: (at, state)) in plan.entries)
      _key(key): (at: _in(at), state: state),
  },
  phone: phone,
  now: _now,
  atOnce: _notBefore(_in(soonest)),
  most: most,
);

void main() {
  test('what is wanted is planned, what is gone is not', () {
    expect(_plan(wanted: {1: 10, 2: -10, 3: 0}), {
      _key(1): (at: _in(10), state: PlannedState.scheduled),
    });
  });

  test('what is no longer wanted leaves the plan', () {
    expect(_plan(plan: {1: (10, .scheduled)}), isEmpty);
  });

  test('another hour moves it', () {
    final next = _plan(wanted: {1: 60}, plan: {1: (10, .scheduled)});
    expect(next[_key(1)]!.at, _in(60));
  });

  test('to an hour that is gone, it comes at once, and once', () {
    final next = _plan(wanted: {1: -60}, plan: {1: (300, .scheduled)});
    expect(next[_key(1)], (at: _in(1), state: PlannedState.scheduled));
    // A look a few seconds later does not put it off again.
    final again = planReminders(
      wanted: {_key(1): _in(-60)},
      plan: next,
      phone: const OnPhone(),
      now: _now.add(const Duration(seconds: 20)),
      atOnce: _notBefore(_now.add(const Duration(seconds: 80))),
    );
    expect(again, next);
  });

  test('or after the quiet hours', () {
    final next = _plan(
      wanted: {1: -60},
      plan: {1: (900, .scheduled)},
      soonest: 600,
    );
    expect(next[_key(1)]!.at, _in(600));
  });

  test('told once, whatever its hour becomes', () {
    for (final state in PlannedState.values) {
      if (state == .scheduled) continue;
      final plan = {1: (-60, state)};
      final phone = OnPhone(shown: {_key(1)});
      final next = _plan(wanted: {1: 60}, plan: plan, phone: phone);
      expect(next[_key(1)]!.state, state);
      // It stays in the history once it is settled.
      expect(_plan(plan: plan, phone: phone)[_key(1)]!.state, state);
    }
  });

  group('one whose hour has passed', () {
    PlannedState after(int minutes, OnPhone phone) => _plan(
      wanted: {1: -minutes},
      plan: {1: (-minutes, .scheduled)},
      phone: phone,
    )[_key(1)]!.state;

    test('was shown when it is in sight', () {
      final phone = OnPhone(shown: {_key(1)});
      expect(after(5, phone), PlannedState.delivered);
    });

    test('is late while the phone still waits, then missed', () {
      final phone = OnPhone(waiting: {_key(1)});
      expect(after(0, phone), PlannedState.scheduled);
      expect(after(119, phone), PlannedState.scheduled);
      expect(after(120, phone), PlannedState.missed);
    });

    test('that was in sight and is not any more may have been missed', () {
      PlannedState then(PlannedState state) =>
          _plan(plan: {1: (-60, state)})[_key(1)]!.state;
      expect(then(.delivered), PlannedState.missed);
      expect(then(.opened), PlannedState.opened);
    });

    test('without a trace, may have been missed (eng_012_v_5)', () {
      expect(after(5, const OnPhone()), PlannedState.missed);
    });
  });

  test('eng_012_v_4', () {
    final wanted = {for (var i = 1; i <= 70; i++) i: i * 10};
    final first = _plan(wanted: wanted);
    expect(first.keys, [for (var i = 1; i <= 48; i++) _key(i)]);
    // Ten have fired, and nobody has come by them.
    final next = planReminders(
      wanted: {
        for (final MapEntry(:key, :value) in wanted.entries)
          _key(key): _in(value),
      },
      plan: first,
      phone: OnPhone(shown: {for (var i = 1; i <= 10; i++) _key(i)}),
      now: _in(105),
      atOnce: _notBefore(_in(106)),
    );
    expect(
      [
        for (final MapEntry(:key, :value) in next.entries)
          if (value.state == .scheduled) key,
      ],
      [for (var i = 11; i <= 58; i++) _key(i)],
    );
  });

  test('the nearest only, and one that is pushed out leaves the plan', () {
    final next = _plan(
      wanted: {1: 30, 2: 20, 3: 10},
      plan: {1: (30, .scheduled)},
      most: 2,
    );
    expect(next.keys, [_key(3), _key(2)]);
  });

  test('a second look changes nothing, whatever came before', () {
    final random = Random(7);
    for (var round = 0; round < 500; round++) {
      final numbers = List.generate(12, (at) => at)..shuffle(random);
      final phone = OnPhone(
        waiting: {for (final one in numbers.take(5)) _key(one)},
        shown: {for (final one in numbers.skip(5).take(2)) _key(one)},
      );
      int minutes() => random.nextInt(600) - 300;
      final wanted = {
        for (var one = 0; one < 12; one++)
          if (random.nextBool()) one: minutes(),
      };
      final first = _plan(
        wanted: wanted,
        plan: {
          for (var one = 0; one < 12; one++)
            if (random.nextBool())
              one: (minutes(), PlannedState.values[random.nextInt(4)]),
        },
        phone: phone,
        most: 5,
      );
      final second = planReminders(
        wanted: {
          for (final MapEntry(:key, :value) in wanted.entries)
            _key(key): _in(value),
        },
        plan: first,
        phone: phone,
        now: _now,
        atOnce: _notBefore(_in(1)),
        most: 5,
      );
      expect(second, first, reason: 'round $round');
    }
  });
}
