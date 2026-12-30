import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
final Currency _usd = Currency.of('USD');
final Currency _tnd = Currency.of('TND');

Money _euros(int minor) => Money(minor, _eur);
Money _dollars(int minor) => Money(minor, _usd);

List<String> _days(Recurrence recurrence, Day anchor, Day until) => [
  for (final day in recurrence.days(anchor, until: until)) '$day',
];

/// A bill of 80,00 € due on the 5th.
Expected _bill({
  String id = 'bill',
  Day? dueOn,
  Money? amount,
  bool isAmountVariable = false,
  String? payeeId = 'energy',
  String? toAccountId,
  bool isIncome = false,
}) => Expected(
  id: id,
  dueOn: dueOn ?? Day(2026, 9, 5),
  amount: amount ?? _euros(8000),
  accountId: 'bank',
  payeeId: payeeId,
  toAccountId: toAccountId,
  isIncome: isIncome,
  isAmountVariable: isAmountVariable,
);

Settlement _paid(
  int minor, {
  String id = 'one',
  int late = 0,
  Money? charged,
  String accountId = 'bank',
  String? payeeId = 'energy',
  String? toAccountId,
  bool isIncome = false,
}) => Settlement(
  id: id,
  day: Day(2026, 9, 5).addDays(late),
  amount: _euros(minor),
  charged: charged,
  accountId: accountId,
  payeeId: payeeId,
  toAccountId: toAccountId,
  isIncome: isIncome,
);

void main() {
  group('the vectors of the specification', () {
    test('eng_008_v_1', () {
      const last = Monthly(day: 31);
      expect(_days(last, Day(2027, 1, 31), Day(2027, 4, 30)), [
        '2027-01-31',
        '2027-02-28',
        '2027-03-31',
        '2027-04-30',
      ]);
      expect(_days(last, Day(2028, 1, 31), Day(2028, 3, 1)), [
        '2028-01-31',
        '2028-02-29',
      ]);
    });

    test('eng_008_v_2', () {
      expect(priceChangeBp(_euros(1599), _euros(1349)), 1853);
      expect(isPriceChange(_euros(1599), _euros(1349)), isTrue);
    });

    test('eng_008_v_3', () {
      expect(priceChangeBp(_dollars(1000), _dollars(1000)), 0);
      expect(isPriceChange(_dollars(1000), _dollars(1000)), isFalse);
      expect(
        fxEffectBp(
          (charged: _dollars(1000), paid: _euros(945)),
          (charged: _dollars(1000), paid: _euros(920)),
        ),
        272,
      );
    });

    test('eng_008_v_4', () {
      final due = Day(2026, 9, 5);
      ExpectedState on(int day) => expectedState(due, today: Day(2026, 9, day));
      expect(on(11), ExpectedState.missed);
      expect(on(10), ExpectedState.due);
      expect(on(5), ExpectedState.due);
      expect(on(4), ExpectedState.upcoming);
    });

    test('eng_008_v_5', () {
      expect(
        cancelBy(
          const Yearly(month: 9, day: 1),
          anchor: Day(2025, 9, 1),
          today: Day(2026, 7, 1),
          noticeDays: 30,
        ),
        Day(2026, 8, 2),
      );
    });

    test('eng_008_v_6', () {
      expect(settles(_paid(9640), _bill(isAmountVariable: true)), isTrue);
      expect(settles(_paid(30000), _bill(isAmountVariable: true)), isTrue);
      expect(settles(_paid(30000), _bill()), isFalse);
    });
  });

  group('what comes back', () {
    test('some days of the week, one week in two, from its first day', () {
      final gym = Weekly(weekdays: [4, 1, 4], every: 2);
      expect(gym.weekdays, [1, 4]);
      // A Wednesday: the Monday of that week is gone, its Thursday is not.
      expect(_days(gym, Day(2026, 9, 2), Day(2026, 10, 1)), [
        '2026-09-03',
        '2026-09-14',
        '2026-09-17',
        '2026-09-28',
        '2026-10-01',
      ]);
      expect(_days(Weekly(weekdays: [7]), Day(2026, 9, 6), Day(2026, 9, 13)), [
        '2026-09-06',
        '2026-09-13',
      ]);
      expect(() => Weekly(weekdays: []), throwsArgumentError);
    });

    test('one month in three, and the last day of each', () {
      expect(
        _days(
          const Monthly(day: 15, every: 3),
          Day(2026, 11, 15),
          Day(2027, 6, 1),
        ),
        ['2026-11-15', '2027-02-15', '2027-05-15'],
      );
      expect(
        _days(
          const Monthly(day: lastDayOfMonth),
          Day(2026, 9, 2),
          Day(2026, 11, 30),
        ),
        ['2026-09-30', '2026-10-31', '2026-11-30'],
      );
      expect(_days(const Monthly(day: 5), Day(2026, 9, 6), Day(2026, 10, 5)), [
        '2026-10-05',
      ], reason: 'the one before it began is not its own');
    });

    test('a year, on a day that not all of them have', () {
      expect(
        _days(
          const Yearly(month: 2, day: 29),
          Day(2027, 2, 28),
          Day(2028, 12, 31),
        ),
        ['2027-02-28', '2028-02-29'],
      );
      expect(
        _days(
          const Yearly(month: 6, day: 1, every: 2),
          Day(2026, 6, 2),
          Day(2028, 6, 1),
        ),
        ['2028-06-01'],
      );
    });

    test('once', () {
      final day = Day(2026, 9, 5);
      expect(_days(const Once(), day, Day(2030, 1, 1)), ['2026-09-05']);
      expect(_days(const Once(), day, Day(2026, 9, 4)), isEmpty);
      expect(const Once().after(day, anchor: day), isNull);
      expect(const Once().after(day.addDays(-1), anchor: day), day);
    });

    test('is kept as a rule, and read again', () {
      for (final (recurrence, rule) in [
        (const Once(), 'FREQ=DAILY;COUNT=1'),
        (Weekly(weekdays: [1]), 'FREQ=WEEKLY;BYDAY=MO'),
        (
          Weekly(weekdays: [7, 3], every: 2),
          'FREQ=WEEKLY;INTERVAL=2;BYDAY=WE,SU',
        ),
        (const Monthly(day: 31), 'FREQ=MONTHLY;BYMONTHDAY=31'),
        (
          const Monthly(day: lastDayOfMonth, every: 3),
          'FREQ=MONTHLY;INTERVAL=3;BYMONTHDAY=-1',
        ),
        (const Yearly(month: 9, day: 1), 'FREQ=YEARLY;BYMONTH=9;BYMONTHDAY=1'),
      ]) {
        expect(recurrence.rule, rule);
        expect(Recurrence.parse(rule), recurrence);
        expect(Recurrence.parse(rule).runtimeType, recurrence.runtimeType);
      }
    });

    test('is refused when this app does not write it', () {
      for (final rule in [
        '',
        'FREQ=DAILY',
        'FREQ=DAILY;COUNT=2',
        'FREQ=HOURLY',
        'FREQ=WEEKLY',
        'FREQ=WEEKLY;BYDAY=',
        'FREQ=WEEKLY;BYDAY=MO,XX',
        'FREQ=WEEKLY;INTERVAL=0;BYDAY=MO',
        'FREQ=MONTHLY',
        'FREQ=MONTHLY;BYMONTHDAY=0',
        'FREQ=MONTHLY;BYMONTHDAY=32',
        'FREQ=MONTHLY;BYMONTHDAY=-2',
        'FREQ=MONTHLY;BYMONTHDAY=1;BYMONTHDAY=2',
        'FREQ=MONTHLY;BYMONTHDAY=1;UNTIL=20270101',
        'FREQ=YEARLY;BYMONTHDAY=1',
        'FREQ=YEARLY;BYMONTH=13;BYMONTHDAY=1',
      ]) {
        expect(
          () => Recurrence.parse(rule),
          throwsFormatException,
          reason: rule,
        );
      }
    });
  });

  test('what is paid or skipped stays so', () {
    final due = Day(2026, 9, 5);
    for (final today in [due.addDays(-9), due, due.addDays(90)]) {
      expect(
        expectedState(due, today: today, isPaid: true),
        ExpectedState.paid,
      );
      expect(
        expectedState(due, today: today, isSkipped: true),
        ExpectedState.skipped,
      );
    }
  });

  group('a payment settles what was expected', () {
    test('from five days before to ten days after', () {
      bool on(int late) => settles(_paid(8000, late: late), _bill());
      expect(
        [on(-6), on(-5), on(0), on(10), on(11)],
        [false, true, true, true, false],
      );
    });

    test('at the same place, from the same account, the same way', () {
      expect(settles(_paid(8000, payeeId: 'water'), _bill()), isFalse);
      expect(settles(_paid(8000, payeeId: null), _bill()), isFalse);
      expect(settles(_paid(8000, accountId: 'cash'), _bill()), isFalse);
      expect(settles(_paid(8000, isIncome: true), _bill()), isFalse);
      expect(settles(_paid(8000), _bill(isIncome: true)), isFalse);
      expect(
        settles(_paid(8000, isIncome: true), _bill(isIncome: true)),
        isTrue,
      );
      // Two that name nobody are not of the same payee.
      expect(
        settles(_paid(8000, payeeId: null), _bill(payeeId: null)),
        isFalse,
      );
    });

    test('a transfer, to the same account', () {
      final savings = _bill(payeeId: null, toAccountId: 'savings');
      Settlement moved(String? to) =>
          _paid(8000, payeeId: null, toAccountId: to);
      expect(settles(moved('savings'), savings), isTrue);
      expect(settles(moved('other'), savings), isFalse);
      expect(settles(_paid(8000), savings), isFalse);
      expect(settles(moved('savings'), _bill()), isFalse);
    });

    test('of an amount that is near', () {
      bool of(int minor) => settles(_paid(minor), _bill());
      expect(
        [of(5599), of(5600), of(10400), of(10401)],
        [false, true, true, false],
      );
    });

    test('in the currency it is charged in', () {
      final abroad = _bill(amount: _dollars(8000));
      bool charged(Money? money) =>
          settles(_paid(7000, charged: money), abroad);
      expect(charged(_dollars(8000)), isTrue);
      expect(charged(_dollars(20000)), isFalse);
      // The amount in euros says nothing of a price in dollars.
      expect(charged(null), isTrue);
      expect(charged(Money(20000, _tnd)), isTrue);
      // One in euros, paid in euros by a merchant who charged dollars.
      expect(settles(_paid(8000, charged: _dollars(1)), _bill()), isTrue);
    });
  });

  group('among several', () {
    final september = _bill(id: 'september');
    final august = _bill(id: 'august', dueOn: Day(2026, 8, 29));

    Map<String, String> settled(
      Iterable<Expected> expected,
      Iterable<Settlement> payments,
    ) => {
      for (final MapEntry(:key, :value) in settle(expected, payments).entries)
        key: value.id,
    };

    test('the nearest day wins', () {
      expect(settled([august, september], [_paid(8000, late: -1)]), {
        'september': 'one',
      });
      expect(settled([august, september], [_paid(8000, late: -5)]), {
        'august': 'one',
      });
    });

    test('at the same distance, the oldest', () {
      final before = _bill(id: 'before', dueOn: Day(2026, 9, 3));
      final after = _bill(id: 'after', dueOn: Day(2026, 9, 7));
      expect(settled([after, before], [_paid(8000)]), {'before': 'one'});
    });

    test('each payment settles one, and each is settled once', () {
      expect(
        settled(
          [august, september],
          [_paid(8000), _paid(8000, id: 'two', late: -1)],
        ),
        {'september': 'one', 'august': 'two'},
      );
      expect(settled([september], [_paid(8000), _paid(8000, id: 'two')]), {
        'september': 'one',
      }, reason: 'the first that was recorded');
      expect(settled([september], []), isEmpty);
      // The order holds among many too, where a sort may move equal ones.
      expect(
        settled(
          [september],
          [for (var i = 0; i < 99; i++) _paid(8000, id: '$i')],
        ),
        {'september': '0'},
      );
    });
  });

  group('a price', () {
    test('is told from two percent, or from one whole unit', () {
      bool told(Money charged, Money baseline) =>
          isPriceChange(charged, baseline);
      expect(told(_euros(1020), _euros(1000)), isTrue);
      expect(told(_euros(1019), _euros(1000)), isFalse);
      expect(told(_euros(980), _euros(1000)), isTrue, reason: 'cheaper');
      expect(told(_euros(90100), _euros(90000)), isTrue);
      expect(told(_euros(90099), _euros(90000)), isFalse);
      // One dinar holds a thousand parts.
      expect(told(Money(901000, _tnd), Money(900000, _tnd)), isTrue);
      expect(told(Money(900999, _tnd), Money(900000, _tnd)), isFalse);
    });

    test('that was free has no change to tell', () {
      expect(priceChangeBp(_euros(999), _euros(0)), isNull);
      expect(isPriceChange(_euros(999), _euros(0)), isFalse);
    });

    test('is not the exchange rate, which is told alone', () {
      const none = null;
      final before = (charged: _dollars(1000), paid: _euros(920));
      // Twice the price at the same rate.
      expect(
        fxEffectBp((charged: _dollars(2000), paid: _euros(1840)), before),
        0,
      );
      expect(
        fxEffectBp((charged: _dollars(1000), paid: _euros(900)), before),
        -217,
      );
      expect(
        fxEffectBp((charged: _euros(1000), paid: _euros(1000)), before),
        none,
      );
      expect(
        fxEffectBp(
          (charged: _euros(1000), paid: _euros(1000)),
          (charged: _euros(900), paid: _euros(900)),
        ),
        none,
      );
      expect(
        fxEffectBp(before, (charged: Money(1000, _tnd), paid: _euros(320))),
        none,
      );
      expect(
        fxEffectBp(before, (charged: _dollars(1000), paid: Money(3000, _tnd))),
        none,
      );
      expect(
        fxEffectBp(before, (charged: _dollars(0), paid: _euros(920))),
        none,
      );
      expect(
        fxEffectBp(before, (charged: _dollars(1000), paid: _euros(0))),
        none,
      );
    });

    test('after a trial', () {
      final end = Day(2026, 9, 30);
      Money on(Day day, {Money? after}) =>
          priceOn(day, price: _euros(0), trialEndsOn: end, afterTrial: after);
      expect(on(end, after: _euros(999)), _euros(0));
      expect(on(end.addDays(1), after: _euros(999)), _euros(999));
      expect(on(end.addDays(1)), _euros(0));
      expect(priceOn(end, price: _euros(5)), _euros(5));
    });
  });

  group('the last day to cancel', () {
    Day? by(
      Day today, {
      int? notice = 30,
      Day? commitment,
      Recurrence recurrence = const Yearly(month: 9, day: 1),
    }) => cancelBy(
      recurrence,
      anchor: Day(2025, 9, 1),
      today: today,
      noticeDays: notice,
      commitmentEndsOn: commitment,
    );

    test('is today until it is over, then that of the next one', () {
      expect(by(Day(2026, 8, 2)), Day(2026, 8, 2));
      expect(by(Day(2026, 8, 3)), Day(2027, 8, 2));
    });

    test('is that of the commitment while there is one', () {
      const monthly = Monthly(day: 1);
      final end = Day(2026, 12, 31);
      expect(
        by(Day(2026, 7, 1), commitment: end, recurrence: monthly),
        Day(2026, 12, 1),
      );
      expect(
        by(Day(2026, 12, 3), commitment: end, recurrence: monthly),
        Day(2027, 1, 2),
      );
    });

    test('is not known without a notice, nor after the end', () {
      expect(by(Day(2026, 7, 1), notice: null), isNull);
      expect(by(Day(2026, 7, 1), recurrence: const Once()), isNull);
      expect(by(Day(2026, 9, 1), notice: 0), Day(2026, 9, 1));
    });
  });
}
