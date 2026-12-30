import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// Amounts that are to be checked (`ENG-035`).
Money _eur(int minor) => Money(minor, Currency.of('EUR'));

final _today = Day(2026, 7, 1);

Terms _terms(
  Day from,
  int price, {
  int? careful,
  bool isVariable = true,
  (Day, int)? trial,
}) => Terms(
  from: from,
  anchor: from,
  recurrence: Monthly(day: from.day),
  price: _eur(price),
  accountId: 'bank',
  payeeId: 'payee',
  isAmountVariable: isVariable,
  careful: careful == null ? null : _eur(careful),
  trialEndsOn: trial?.$1,
  trialPrice: trial == null ? null : _eur(trial.$2),
);

/// The dates of a series from the 28th of January on, each paid with one of the
/// [amounts].
List<DueDate> _paid(
  List<int> amounts, {
  int usual = 240000,
  bool isIncome = true,
  List<Terms>? terms,
}) => follow(
  [
    Series(
      id: 'series',
      isIncome: isIncome,
      terms: terms ?? [_terms(Day(2026, 1, 28), usual)],
    ),
  ],
  [
    for (final (at, minor) in amounts.indexed)
      Settlement(
        id: '$at',
        day: Day(2026, 1 + at, 28),
        amount: _eur(minor),
        accountId: 'bank',
        payeeId: 'payee',
        isIncome: isIncome,
      ),
  ],
  today: _today,
)['series']!;

/// The dates that wait on [on] of a salary, or of a bill, of the 28th.
List<ToCheck> _asked(
  Day on, {
  int price = 240000,
  int? careful,
  bool isIncome = true,
  bool isVariable = true,
  String? toAccountId,
  Day? from,
  Day? until,
  Map<Day, Said> said = const {},
  Day? putOff,
  String? code = 'EUR',
  bool isCounted = true,
  bool isSure = true,
  List<Settlement> payments = const [],
  List<Settlement> free = const [],
  Set<String> refused = const {},
  Stood? stood,
  Day? provenOn,
  String? categoryId,
}) {
  final first = Day(2026, 1, 28);
  final dates = follow(
    [
      Series(
        id: 'series',
        isIncome: isIncome,
        askedFrom: from ?? first,
        said: said,
        refused: refused,
        endedOn: until,
        terms: [
          Terms(
            from: first,
            anchor: first,
            recurrence: const Monthly(day: 28),
            price: _eur(price),
            accountId: 'bank',
            payeeId: toAccountId == null ? 'payee' : null,
            toAccountId: toAccountId,
            isAmountVariable: isVariable,
            careful: careful == null ? null : _eur(careful),
          ),
        ],
      ),
    ],
    payments,
    today: on,
  )['series']!;
  return toCheck(
    dates,
    today: on,
    putOff: {first: ?putOff},
    codeOf: (_) => code,
    isCounted: isCounted,
    isSure: isSure,
    free: free,
    stood: stood,
    provenOn: (_) => provenOn,
    categoryId: categoryId,
  );
}

Settlement _payment(
  int minor,
  Day day, {
  String id = 'payment',
  String? payee = 'payee',
  bool isIncome = false,
  String account = 'bank',
  String? category,
}) => Settlement(
  id: id,
  day: day,
  amount: _eur(minor),
  accountId: account,
  payeeId: payee,
  categoryId: category,
  isIncome: isIncome,
);

void main() {
  final day = Day(2026, 1, 28);

  group('what waits for its amount', () {
    test('eng_035_v_1', () {
      expect(_asked(day.addDays(-1)), isEmpty);
      for (final late in [0, 1, 20]) {
        final one = _asked(day.addDays(late)).single;
        expect((one.date.day, one.askedOn), (day, day));
        expect(one.estimate!.usual, _eur(240000));
      }
    });

    test('eng_035_v_2', () {
      final later = day.addDays(1);
      expect(_asked(day, putOff: later), isEmpty);
      final one = _asked(later, putOff: later).single;
      expect((one.askedOn, one.estimate), (later, null));
      final before = _asked(day, putOff: day.addDays(-2)).single;
      expect((before.askedOn, before.estimate!.usual), (day, _eur(240000)));
    });

    test('eng_035_v_3', () {
      for (final one in [
        _asked(day, isCounted: false),
        _asked(day, isSure: false),
        _asked(day, code: 'USD'),
        _asked(day, code: null),
      ]) {
        expect(one.single.estimate, isNull);
      }
      // Whether a bill is counted on makes no sense.
      final bill = _asked(day, isIncome: false, isSure: false).single;
      expect(bill.estimate!.usual, _eur(-240000));
    });

    test('eng_035_v_4', () {
      final next = day.addDays(1);
      expect(_asked(next, from: next), isEmpty);
      expect(_asked(Day(2026, 2, 28), from: next), hasLength(1));
    });

    test('eng_035_v_5', () {
      List<ToCheck> bill([List<Settlement> payments = const []]) => _asked(
        day.addDays(1),
        price: 8000,
        isIncome: false,
        payments: payments,
      );
      expect(bill().single.estimate!.usual, _eur(-8000));
      expect(bill([_payment(9640, day.addDays(1))]), isEmpty);
    });

    test('eng_035_v_6', () {
      bool isSettled(int minor, {int? careful}) => _asked(
        day,
        price: 8000,
        careful: careful,
        isIncome: false,
        payments: [_payment(minor, day)],
      ).isEmpty;
      expect([500, 1200, 3999, 16001].any(isSettled), isFalse);
      expect([4000, 8000, 16000].every(isSettled), isTrue);
      expect(isSettled(19000, careful: 20000), isTrue);
      expect(isSettled(20001, careful: 20000), isFalse);
      expect(isSettled(3999, careful: 20000), isFalse);

      // A small payment to who is paid may be the one.
      ToCheck asked({Set<String> refused = const {}}) => _asked(
        day,
        price: 8000,
        isIncome: false,
        free: [_payment(1200, day)],
        refused: refused,
      ).single;
      expect((asked().maybe!.id, asked().estimate), ('payment', null));
      final after = asked(refused: {'payment'});
      expect((after.maybe, after.estimate!.usual), (null, _eur(-8000)));
    });

    test('eng_035_v_8', () {
      ToCheck asked(int minor, {String? payee, Day? on, String? account}) =>
          _asked(
            day.addDays(20),
            free: [
              _payment(
                minor,
                on ?? day.addDays(2),
                payee: payee,
                isIncome: true,
                account: account ?? 'bank',
              ),
            ],
          ).single;
      for (final one in [
        asked(110000, payee: 'payee'),
        asked(231500, payee: 'another'),
        asked(231500),
        asked(231500, on: day.addDays(-5)),
        asked(231500, on: day.addDays(30)),
      ]) {
        expect((one.maybe?.id, one.estimate), ('payment', null));
      }
      for (final one in [
        asked(4500, payee: 'another'),
        asked(231500, on: day.addDays(-6)),
        asked(231500, on: day.addDays(31)),
        asked(231500, account: 'cash'),
      ]) {
        expect((one.maybe, one.estimate!.usual), (null, _eur(240000)));
      }
    });

    test('eng_035_v_9', () {
      for (final late in [0, 3]) {
        final one = _asked(
          day.addDays(4),
          price: 30000,
          provenOn: day.addDays(late),
        ).single;
        expect(one.estimate, isNull);
      }
      final before = _asked(day, provenOn: day.addDays(-1)).single;
      expect(before.estimate, isNotNull);
    });

    test('asks about the nearest entry first, and of no bill of another', () {
      final one = _asked(
        day.addDays(9),
        free: [
          _payment(200000, day.addDays(7), id: 'far', isIncome: true),
          _payment(200000, day.addDays(-1), id: 'near', isIncome: true),
          _payment(200000, day, id: 'out'),
        ],
      ).single;
      expect(one.maybe!.id, 'near');
      final bill = _asked(
        day,
        price: 8000,
        isIncome: false,
        free: [_payment(8000, day, payee: 'bakery')],
      ).single;
      expect((bill.maybe, bill.estimate!.usual), (null, _eur(-8000)));
    });

    test('eng_035_v_10', () {
      // A bill of its category, whoever was paid.
      ToCheck asked(int minor, {String? of = 'energy'}) => _asked(
        day,
        price: 8000,
        isIncome: false,
        categoryId: 'energy',
        free: [_payment(minor, day, payee: null, category: of)],
      ).single;
      expect((asked(9640).maybe?.id, asked(9640).estimate), ('payment', null));
      for (final one in [
        asked(1200),
        asked(9640, of: 'food'),
        asked(9640, of: null),
      ]) {
        expect((one.maybe, one.estimate!.usual), (null, _eur(-8000)));
      }
    });

    test('an entry stands for one of two dates', () {
      final stood = Stood();
      ToCheck asked(int price) => _asked(
        day,
        price: price,
        isIncome: false,
        categoryId: 'energy',
        free: [_payment(7500, day, payee: null, category: 'energy')],
        stood: stood,
      ).single;
      final (gas, power) = (asked(7000), asked(8000));
      expect((gas.maybe?.id, power.maybe?.id), ('payment', 'payment'));
      expect((gas.estimate, power.estimate!.usual), (null, _eur(-8000)));
    });

    test('two entries stand for two dates, whichever is nearest', () {
      final stood = Stood();
      ToCheck asked(int price, List<int> amounts) => _asked(
        day,
        price: price,
        isIncome: false,
        categoryId: 'energy',
        free: [
          for (final minor in amounts)
            _payment(minor, day, id: '$minor', payee: null, category: 'energy'),
        ],
        stood: stood,
      ).single;
      // Both may be the first: the bill of 20,00 takes only that one, and the
      // one before it moves to the other.
      final all = [3900, 9000];
      final large = asked(6000, all);
      final small = asked(2000, all);
      expect((large.maybe?.id, small.maybe?.id), ('3900', '3900'));
      expect((large.estimate, small.estimate), (null, null));
      expect(asked(6000, all).estimate!.usual, _eur(-6000));
    });

    test('is what the user has not answered', () {
      expect(_asked(day, said: {day: const Skipped()}), isEmpty);
      expect(_asked(day, isVariable: false), isEmpty);
      expect(_asked(day, toAccountId: 'savings'), isEmpty);
      expect(_asked(day.addDays(3), until: day.addDays(-1)), isEmpty);
    });

    test('is counted with care', () {
      final income = _asked(day, careful: 220000).single.estimate!;
      expect(income.careful, _eur(220000));
      final bill = _asked(day, isIncome: false, careful: 250000).single;
      expect(bill.estimate!.careful, _eur(-250000));
      expect(_asked(day).single.estimate!.careful, _eur(240000));
    });
  });

  test('before the app asked, the amount of what varies said nothing', () {
    expect(
      _asked(
        day,
        price: 8000,
        isIncome: false,
        from: day.addDays(1),
        payments: [_payment(500, day)],
      ),
      isEmpty,
    );
    final dates = _paid([12]);
    expect(dates.first.paidBy, isNotNull);
  });

  test('a careful amount is of a price that varies, in its currency', () {
    expect(
      () => _terms(day, 8000, careful: 9000, isVariable: false),
      throwsArgumentError,
    );
  });

  group('a better usual amount', () {
    BetterUsual? better(List<DueDate> dates) =>
        betterUsual(dates, today: _today);
    test('eng_035_v_7', () {
      final one = better(_paid([231000, 229000, 230500]))!;
      expect((one.before, one.now), (_eur(240000), _eur(230500)));
      expect(one.of, hasLength(3));
      expect(better(_paid([239000, 238000, 238500])), isNull);
      expect(better(_paid([231000, 229000])), isNull);
    });

    test('rests on the last six', () {
      final one = better(_paid([1, 2, 3, 30000, 30000, 30000]))!;
      expect(one.now, _eur(15002));
    });

    test('says it once: what was agreed since begins again', () {
      final terms = [
        _terms(Day(2026, 1, 28), 240000),
        _terms(Day(2026, 4, 28), 230500),
      ];
      expect(better(_paid([200000, 200000, 200000], terms: terms)), isNull);
      expect(
        better(_paid([1, 1, 1, 200000, 200000, 200000], terms: terms))!.now,
        _eur(200000),
      );
    });

    test('is of a price that varies, and of no trial', () {
      final fixed = [_terms(Day(2026, 1, 28), 10000, isVariable: false)];
      final trial = [
        _terms(Day(2026, 1, 28), 10000, trial: (Day(2026, 8, 1), 5000)),
      ];
      for (final terms in [fixed, trial]) {
        expect(better(_paid([9000, 9000, 9000], terms: terms)), isNull);
      }
    });

    test('is of a bill too', () {
      final all = _paid([9000, 9500, 9700], usual: 8000, isIncome: false);
      expect(better(all)!.now, _eur(9500));
    });
  });
}
