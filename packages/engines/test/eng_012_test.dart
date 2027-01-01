import 'package:engines/engines.dart';
import 'package:test/test.dart';

const _march = Month(2026, 3);

Day _d(int day, [int month = 3]) => Day(2026, month, day);

/// Each reminder as `3/10 09:00 due 0`.
List<String> _said(List<Reminder> all) => [for (final one in all) _line(one)];

String _line(Reminder one) {
  String two(int number) => '$number'.padLeft(2, '0');
  final (:day, :minute) = one.at;
  final hour = '${two(minute ~/ 60)}:${two(minute % 60)}';
  return '${day.month}/${day.day} $hour ${one.kind.name} ${one.step}';
}

List<String> _wanted(
  Reminded one, {
  Day? today,
  ReminderRules rules = const ReminderRules(),
}) => _said(wantedReminders([one], today: today ?? _d(1), rules: rules));

/// Without what comes once it is late.
const _noMissed = ReminderRules(off: {ReminderKind.missed});

void main() {
  test('eng_012_v_1', () {
    expect(
      _wanted(
        Reminded(id: 'a', open: [_d(10)]),
        rules: _noMissed,
      ),
      ['3/7 09:00 due 3', '3/10 09:00 due 0'],
    );
  });

  test('eng_012_v_2', () {
    expect(_wanted(const Reminded(id: 'a'), today: _d(8)), isEmpty);
  });

  group('eng_012_v_4', () {
    final all = [
      for (var i = 0; i < 70; i++)
        Reminded(id: '$i', isAutopay: true, open: [_d(3).addDays(i ~/ 2)]),
    ];

    test('the next ten follow the ten that fired', () {
      final before = wantedReminders(all, today: _d(1), rules: _noMissed);
      expect(before, hasLength(70));
      final first = before.take(remindersHanded).map((one) => one.same);
      // Five days later, ten have fired.
      final after = wantedReminders(all, today: _d(7), rules: _noMissed);
      final then = after.take(remindersHanded).map((one) => one.same);
      expect(then.toSet().difference(first.toSet()), {
        for (final one in before.skip(48).take(10)) one.same,
      });
    });
  });

  test('an automatic charge is told the day before only', () {
    final one = Reminded(id: 'a', isAutopay: true, open: [_d(10)]);
    expect(_wanted(one, rules: _noMissed), ['3/9 09:00 due 1']);
  });

  test('no day before means once', () {
    final one = Reminded(id: 'a', leadDays: 0, open: [_d(10)]);
    expect(_wanted(one, rules: _noMissed), ['3/10 09:00 due 0']);
  });

  test('one that is not wanted still says that a payment is missing', () {
    final one = Reminded(id: 'a', isReminderOn: false, open: [_d(10)]);
    expect(_wanted(one), ['3/16 09:00 missed 0']);
  });

  test('money to use before a date is told a month and a week before', () {
    final one = Reminded(id: 'a', lastDays: [_d(20, 4), _d(10), _d(2)]);
    expect(_wanted(one), [
      '3/3 09:00 expires 7',
      '3/3 09:00 expired -1',
      '3/11 09:00 expired -1',
      '3/21 09:00 expires 30',
      '4/13 09:00 expires 7',
      '4/21 09:00 expired -1',
    ]);
    bool isOpen(Day about) => isStillOpen(
      one,
      kind: ReminderKind.expires,
      about: about,
      today: _d(5),
    );
    // It is used, or its day has passed.
    expect([_d(10), _d(11), _d(2)].map(isOpen), [true, false, false]);
  });

  test('money that has passed is asked about the day after, or later', () {
    Reminded one({Day? putOff}) =>
        Reminded(id: 'a', passed: [_d(5)], snoozed: {_d(5): ?putOff});
    expect(_wanted(one()), ['3/6 09:00 expired -1']);
    expect(_wanted(one(putOff: _d(13))), [
      '3/13 09:00 expired later 2026-03-13',
    ]);
    // One switch for those of before and after.
    expect(
      _wanted(one(), rules: const ReminderRules(off: {.expires})),
      isEmpty,
    );
    bool isOpen(Day about) => isStillOpen(
      one(),
      kind: ReminderKind.expired,
      about: about,
      today: _d(8),
    );
    expect([_d(5), _d(10)].map(isOpen), [true, false]);
  });

  test('a card to use is told on the 20th and five days before the end', () {
    final one = Reminded(id: 'a', monthsToUse: [_march, _march.next]);
    expect(_wanted(one), [
      '3/20 09:00 cardUse 11',
      '3/26 09:00 cardUse 5',
      '4/20 09:00 cardUse 10',
      '4/25 09:00 cardUse 5',
    ]);
    const short = Reminded(id: 'a', monthsToUse: [Month(2026, 2)]);
    expect(_wanted(short, today: _d(1, 2)), [
      '2/20 09:00 cardUse 8',
      '2/23 09:00 cardUse 5',
    ]);
    expect(_wanted(one, rules: const ReminderRules(off: {.cardUse})), isEmpty);
    bool isOpen(Day about, [Day? today]) => isStillOpen(
      one,
      kind: ReminderKind.cardUse,
      about: about,
      today: today ?? _d(31),
    );
    expect([_d(31), _d(30, 4), _d(31, 5)].map(isOpen), [true, true, false]);
    // The month is over: the account does not say it any more either.
    expect(isOpen(_d(31), _d(1, 4)), isFalse);
  });

  test('the accounts to check are told on the 3rd, to who asked', () {
    final one = Reminded(id: 'a', monthsToCheck: [_march, _march.next]);
    expect(_wanted(one), isEmpty);
    const asked = ReminderRules(off: {});
    expect(_wanted(one, rules: asked), [
      '3/3 09:00 accounts 0',
      '4/3 09:00 accounts 0',
    ]);
    bool isOpen(Day about) => isStillOpen(
      one,
      kind: ReminderKind.accounts,
      about: about,
      today: _d(20),
    );
    expect([_d(3), _d(3, 4), _d(3, 5), _d(4)].map(isOpen), [
      true, true, false, false, //
    ]);
  });

  group('an amount that is asked for', () {
    Reminded one({
      bool isIncome = false,
      bool isAutopay = false,
      bool isReminderOn = true,
      Day? putOff,
    }) => Reminded(
      id: 'a',
      isIncome: isIncome,
      isAutopay: isAutopay,
      isReminderOn: isReminderOn,
      open: [_d(10)],
      asked: {_d(10)},
      snoozed: {_d(10): ?putOff},
    );

    test('is asked for on its day, once, and never said to be missing', () {
      expect(_wanted(one()), ['3/7 09:00 due 3', '3/10 09:00 check 0']);
      expect(_wanted(one(isAutopay: true)), [
        '3/9 09:00 due 1',
        '3/10 09:00 check 0',
      ]);
      for (final quiet in [one(isIncome: true), one(isReminderOn: false)]) {
        expect(_wanted(quiet), ['3/10 09:00 check 0']);
      }
    });

    test('is asked for again on the day it was put off to', () {
      expect(_wanted(one(isIncome: true, putOff: _d(12))), [
        '3/12 09:00 check later 2026-03-12',
      ]);
      expect(_wanted(one(putOff: _d(12))), [
        '3/12 09:00 check later 2026-03-12',
      ]);
    });

    test('is still asked for when the bill was put off before its day', () {
      expect(_wanted(one(putOff: _d(8))), [
        '3/8 09:00 due later 2026-03-08',
        '3/10 09:00 check 0',
      ]);
      expect(_wanted(one(putOff: _d(10))), ['3/10 09:00 check 0']);
    });

    test('is told of as any other when nobody wants the question', () {
      const noQuestion = ReminderRules(off: {.check});
      List<String> wanted(Reminded one) => _wanted(one, rules: noQuestion);
      expect(wanted(one()), [
        '3/7 09:00 due 3', '3/10 09:00 due 0', '3/16 09:00 missed 0', //
      ]);
      expect(wanted(one(isIncome: true)), ['3/16 09:00 missed 0']);
    });

    test('waits until the date is settled', () {
      bool isOpen(Reminded one) =>
          isStillOpen(one, kind: .check, about: _d(10), today: _d(20));
      expect(isOpen(one()), isTrue);
      expect(isOpen(const Reminded(id: 'a')), isFalse);
    });
  });

  test('an income is told of when it is missing, and not before', () {
    final one = Reminded(id: 'a', isIncome: true, open: [_d(10)]);
    expect(_wanted(one), ['3/16 09:00 missed 0']);
    // The day before, it is still due.
    expect(expectedState(_d(10), today: _d(15)), ExpectedState.due);
    expect(expectedState(_d(10), today: _d(16)), ExpectedState.missed);
  });

  test('a trial, the last day to cancel, and the day to cancel by', () {
    expect(_wanted(Reminded(id: 'a', trialEndsOn: _d(20))), [
      '3/17 09:00 trialEnds 3', '3/19 09:00 trialEnds 1', //
    ]);
    expect(_wanted(Reminded(id: 'a', cancelBefore: _d(20))), [
      '3/13 09:00 lastDay 7', '3/19 09:00 lastDay 1', //
    ]);
    expect(_wanted(Reminded(id: 'a', plannedEndOn: _d(20))), [
      '3/17 09:00 plannedEnd 3', //
    ]);
  });

  test('each kind can be switched off alone', () {
    final one = Reminded(
      id: 'a',
      open: [_d(10), _d(12)],
      asked: {_d(12)},
      trialEndsOn: _d(20),
      cancelBefore: _d(20),
      plannedEndOn: _d(20),
      lastDays: [_d(20)],
      yearEnds: [_d(20)],
      monthsToUse: [_march],
      monthsToCheck: [_march],
    );
    final all = wantedReminders(
      [one],
      today: _d(1),
      rules: const ReminderRules(off: {}),
    );
    expect(
      {for (final one in all) one.kind},
      // Those are of a limit and of a pocket.
      ReminderKind.values.toSet().difference({
        ReminderKind.pace,
        ReminderKind.shortfall,
      }),
    );
    // Without that question, its day is told of as any other, and what has
    // passed follows the switch of what will: see above.
    final alone = ReminderKind.values.toSet().difference({
      ReminderKind.check,
      ReminderKind.expired,
    });
    for (final kind in alone) {
      final left = wantedReminders(
        [one],
        today: _d(1),
        rules: ReminderRules(off: {kind}),
      );
      expect(left.map((one) => one.same), [
        for (final one in all)
          if (one.kind != kind && (kind != .expires || one.kind != .expired))
            one.same,
      ]);
    }
  });

  group('the quiet hours', () {
    Moment at(int day, int hour, [int minute = 0]) =>
        (day: _d(day), minute: hour * 60 + minute);

    test('move a reminder to their end', () {
      const night = QuietHours();
      expect(night.after(at(1, 22)), at(2, 8));
      expect(night.after(at(1, 23, 59)), at(2, 8));
      expect(night.after(at(1, 0)), at(1, 8));
      expect(night.after(at(1, 7, 59)), at(1, 8));
      expect(night.after(at(1, 8)), at(1, 8));
      expect(night.after(at(1, 21, 59)), at(1, 21, 59));
    });

    test('can be in the day, or never', () {
      const nap = QuietHours(from: 13 * 60, to: 15 * 60);
      expect(nap.after(at(1, 13)), at(1, 15));
      expect(nap.after(at(1, 15)), at(1, 15));
      expect(nap.after(at(1, 12, 59)), at(1, 12, 59));
      const never = QuietHours(from: 9 * 60, to: 9 * 60);
      expect(never.after(at(1, 9)), at(1, 9));
    });

    test('give a late one on the next morning', () {
      final said = _wanted(
        Reminded(id: 'a', open: [_d(10)]),
        today: _d(10),
        rules: const ReminderRules(minute: 23 * 60, off: {ReminderKind.missed}),
      );
      // The one of three days before was for the 8th.
      expect(said, ['3/11 08:00 due 0']);
    });
  });

  group('put off', () {
    final later = Reminded(
      id: 'a',
      open: [_d(10), _d(10, 4)],
      snoozed: {_d(10): _d(8)},
    );

    test('it comes back then, and what comes after stays', () {
      expect(_wanted(later, rules: _noMissed), [
        '3/8 09:00 due later 2026-03-08',
        '3/10 09:00 due 0',
        '4/7 09:00 due 3',
        '4/10 09:00 due 0',
      ]);
    });

    test('until the day it is due, once', () {
      final one = Reminded(id: 'a', open: [_d(10)], snoozed: {_d(10): _d(10)});
      expect(_wanted(one, rules: _noMissed), [
        '3/10 09:00 due later 2026-03-10', //
      ]);
    });
  });

  test('nothing older than today, nothing after sixty days', () {
    final one = Reminded(
      id: 'a',
      isAutopay: true,
      open: [_d(1), _d(2), _d(3), _d(1).addDays(61), _d(1).addDays(62)],
    );
    expect(_wanted(one, today: _d(1), rules: _noMissed), [
      '3/1 09:00 due 1', '3/2 09:00 due 1', '4/30 09:00 due 1', //
    ]);
  });

  test('another hour leaves it the same reminder', () {
    final one = Reminded(id: 'a', open: [_d(10)]);
    final before = wantedReminders([one], today: _d(1));
    final after = wantedReminders(
      [one],
      today: _d(1),
      rules: const ReminderRules(minute: 18 * 60),
    );
    expect(after.map((one) => one.same), before.map((one) => one.same));
    expect(after.first.at.minute, 18 * 60);
  });

  group('the next hour that reminders come at', () {
    String next(
      int hour, {
      int minute = 0,
      ReminderRules rules = const ReminderRules(),
    }) {
      final (:day, minute: at) = rules.next((
        day: _d(10),
        minute: hour * 60 + minute,
      ));
      return '${day.day} ${at ~/ 60}h${at % 60}';
    }

    test('is of today until it came', () {
      expect(next(8, minute: 59), '10 9h0');
      expect(next(9), '11 9h0');
    });

    test('waits for the end of the quiet hours', () {
      const night = ReminderRules(minute: 23 * 60);
      expect(next(7, rules: night), '10 8h0');
      expect(next(8, rules: night), '11 8h0');
      expect(next(23, minute: 30, rules: night), '11 8h0');
    });
  });

  test('two kinds are announced only when asked', () {
    expect(const ReminderRules().off, {
      ReminderKind.pace,
      ReminderKind.accounts,
    });
  });
}
