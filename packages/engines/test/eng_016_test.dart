import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');

Money _of(int minor) => Money(minor, _eur);

/// Amounts in whole euros.
Usual _usual(List<int> euros) =>
    Usual.of([for (final e in euros) _of(e * 100)]);

/// Typical values (`ENG-016`). The vectors 1 and 3 are of the weeks of a
/// pocket, which come with the forecast.
void main() {
  test('eng_016_v_2', () {
    final typical = _usual([12, 13, 12, 14, 13, 13]) as Typical;
    expect(typical.count, 6);
    expect(typical.median, _of(1300));
    expect(typical.isUnusual(_of(5800)), isTrue);
    expect(typical.isUnusual(_of(1400)), isFalse);
  });

  test('eng_016_v_4', () {
    final typical = _usual([10, 10, 10, 10, 10, 10]) as Typical;
    expect(typical.isUnusual(_of(1200)), isFalse);
    expect(typical.isUnusual(_of(1500)), isFalse, reason: 'just 50 %');
    expect(typical.isUnusual(_of(1501)), isTrue);
    expect(typical.isUnusual(_of(1600)), isTrue);
    expect(typical.isUnusual(_of(499)), isTrue);
    expect(typical.isMuchMore(_of(499)), isFalse);
  });

  test('the edge is where the rule puts it', () {
    // Median 100, deviations 10, 10, 10, 10, 10, 0, 0: MAD 10. The edge is at
    // 3,5 × 10 ÷ 0,6745 = 51,89 away.
    final typical = _usual([90, 90, 110, 110, 90, 100, 100]) as Typical;
    expect(typical.median, _of(10000));
    expect(typical.isUnusual(_of(15189)), isFalse);
    expect(typical.isUnusual(_of(15190)), isTrue);
    expect(typical.isUnusual(_of(4811)), isFalse);
    expect(typical.isUnusual(_of(4810)), isTrue);
  });

  test('just at the edge is not beyond it', () {
    // Median 100,00, MAD 13,49: the edge is a whole number, 70,00 away.
    final typical = Usual.of([
      for (final minor in [8651, 8651, 8651, 11349, 11349, 11349]) _of(minor),
    ]) as Typical;
    expect(typical.isUnusual(_of(17000)), isFalse);
    expect(typical.isUnusual(_of(17001)), isTrue);
  });

  test('where prices go up and down, a quarter more is nothing', () {
    final typical = _usual([10, 20, 30, 40, 50, 60]) as Typical;
    expect(typical.isMuchMore(_of(5500)), isFalse);
  });

  test('a few cents more are nothing to tell', () {
    // Median 1,20, MAD 0,01: 1,30 is unusual, and is no news.
    final typical = Usual.of([
      for (final minor in [119, 120, 120, 121, 121, 119]) _of(minor),
    ]) as Typical;
    expect(typical.isUnusual(_of(130)), isTrue);
    expect(typical.isMuchMore(_of(130)), isFalse);
    expect(typical.isMuchMore(_of(149)), isFalse);
    expect(typical.isMuchMore(_of(150)), isTrue, reason: 'a quarter more');
  });

  test('one large purchase does not move it, and the order does not count', () {
    final typical = _usual([620, 12, 13, 12, 14, 13, 13]) as Typical;
    expect(typical.median, _of(1300));
  });

  test('with an even count it lies between the two in the middle', () {
    final typical = Usual.of([
      for (final minor in [1, 2, 3, 8, 9, 10]) _of(minor),
    ]) as Typical;
    expect(typical.median, _of(6), reason: '5,5 rounded for the eye');
  });

  test('with too few there is no value, and it says how many', () {
    final few = _usual([12, 13, 12, 14, 13]) as NotEnough;
    expect((few.count, few.needed), (5, 6));
    expect(Usual.of(const []), isA<NotEnough>());
    expect(Usual.of(const [], enough: 0), isA<NotEnough>());
  });

  test('two currencies never meet', () {
    expect(
      () => Usual.of([_of(1), Money(1, Currency.of('TND'))], enough: 1),
      throwsA(isA<CurrencyMismatch>()),
    );
    final typical = _usual([10, 10, 10, 10, 10, 10]) as Typical;
    expect(
      () => typical.isUnusual(Money(1, Currency.of('TND'))),
      throwsA(isA<CurrencyMismatch>()),
    );
  });

  group('odd charges:', () {
    final today = Day(2026, 12, 30);
    var count = 0;
    setUp(() => count = 0);

    Charge charge(
      int daysAgo,
      int minor, {
      String payee = 'shop',
      String account = 'card',
      String currency = 'EUR',
      bool isHistory = false,
      bool isOccasional = false,
    }) => Charge(
      id: '${++count}',
      day: today.addDays(-daysAgo),
      cost: Money(minor, Currency.of(currency)),
      payeeId: payee,
      accountId: account,
      isHistory: isHistory,
      isOccasional: isOccasional,
    );
    List<Charge> six({String currency = 'EUR'}) => [
      for (final (at, minor) in [1200, 1300, 1210, 1400, 1310, 1290].indexed)
        charge(100 - at * 7, minor, currency: currency),
    ];
    List<OddCharge> odd(List<Charge> all) => oddCharges(all, today: today);
    List<List<String>> ids(List<OddCharge> all) => [
      for (final one in all) [for (final charge in one.charges) charge.id],
    ];

    test('far more than usual is told, with what it rests on', () {
      final all = odd([...six(), charge(2, 5800)]);
      final one = all.single as UnusualAmount;
      expect(one.last.id, '7');
      expect(
        [for (final charge in one.before) charge.id],
        [for (var id = 1; id <= 6; id++) '$id'],
      );
      expect(one.typical.count, 6);
    });

    test('what was occasional among them is told', () {
      final [first, ...others] = six();
      final all = odd([
        charge(150, 70000, isOccasional: true),
        first,
        charge(90, 4000, isOccasional: true),
        ...others,
        charge(3, 1500, isOccasional: true),
        charge(2, 5800),
        charge(1, 9900, isOccasional: true),
      ]);
      final one = all.single as UnusualAmount;
      expect((one.before.length, one.occasional?.minor), (6, 5500));
    });

    test('what was usual long ago does not count', () {
      final all = odd([
        for (var day = 200; day > 150; day--) charge(day, 1000 + day),
        for (var day = 90; day > 40; day--) charge(day, 3000 + day),
        charge(2, 3500),
        charge(1, 9000),
      ]);
      final one = all.single as UnusualAmount;
      expect((one.typical.count, one.before.length), (50, 50));
      expect(one.typical.median.minor, inInclusiveRange(3040, 3090));
    });

    test('far less is not, nor is the sixth payment', () {
      expect(odd([...six(), charge(2, 100)]), isEmpty);
      expect(odd([...six().skip(1), charge(2, 5800)]), isEmpty);
    });

    test('what is judged is no part of what it is judged by', () {
      final all = odd([...six(), charge(3, 5800), charge(2, 5900)]);
      expect(ids(all), [
        ['8'],
        ['7'],
      ]);
      expect((all.first as UnusualAmount).typical.count, 7);
    });

    test('nothing is told of history, of a month ago, or of tomorrow', () {
      expect(odd([...six(), charge(2, 5800, isHistory: true)]), isEmpty);
      expect(odd([...six(), charge(30, 5800)]), isEmpty);
      expect(odd([...six(), charge(29, 5800)]), hasLength(1));
      expect(odd([...six(), charge(-1, 5800)]), isEmpty);
      expect(
        odd([
          for (final one in six())
            Charge(
              id: one.id,
              day: one.day,
              cost: one.cost,
              payeeId: one.payeeId,
              accountId: one.accountId,
              isHistory: true,
            ),
          charge(2, 5800),
        ]),
        hasLength(1),
        reason: 'history teaches',
      );
    });

    test('an occasional one is neither judged nor counted', () {
      expect(odd([...six(), charge(2, 5800, isOccasional: true)]), isEmpty);
      expect(
        odd([
          ...six().skip(1),
          charge(10, 1200, isOccasional: true),
          charge(2, 5800),
        ]),
        isEmpty,
      );
    });

    test('another currency is another payee', () {
      expect(odd([...six(currency: 'TND'), charge(2, 5800)]), isEmpty);
    });

    test('the same twice within two days', () {
      expect(ids(odd([charge(5, 999), charge(3, 999)])), [
        ['1', '2'],
      ]);
      expect(odd([charge(6, 999), charge(3, 999)]), isEmpty);
      expect(odd([charge(5, 999), charge(3, 998)]), isEmpty);
      expect(odd([charge(5, 999), charge(3, 999, account: 'cash')]), isEmpty);
      expect(odd([charge(5, 999), charge(3, 999, payee: 'other')]), isEmpty);
      expect(odd([charge(5, 999), charge(3, 999, isHistory: true)]), isEmpty);
    });

    test('three times is told once', () {
      final all = odd([charge(5, 999), charge(5, 999), charge(4, 999)]);
      expect(ids(all).single, hasLength(3));
    });

    test('a subscription charged twice is told, bread each day is not', () {
      expect(
        odd([charge(33, 999), charge(3, 999), charge(3, 999)]),
        hasLength(1),
      );
      expect(
        odd([
          for (var day = 12; day > 4; day -= 3) charge(day, 120),
          charge(3, 120),
          charge(3, 120),
        ]),
        isEmpty,
      );
      expect(
        odd([for (var day = 9; day > 0; day--) charge(day, 120)]),
        isEmpty,
      );
    });

    test('a habit is two other days of the two weeks before', () {
      List<OddCharge> told(List<int> days) => odd([
        for (final day in [...days, 3, 3]) charge(day, 120),
      ]);
      expect(told([10]), hasLength(1));
      expect(told([10, 10]), hasLength(2), reason: 'one day');
      expect(told([10, 6]), isEmpty);
      expect(told([17, 10]), isEmpty, reason: '14 days before');
      expect(told([18, 10]), hasLength(1));
    });

    test('one that is planned for tomorrow hides nothing', () {
      expect(
        ids(odd([charge(1, 999), charge(0, 999), charge(-1, 999)])).single,
        ['1', '2'],
      );
    });

    test('of the same day, in the order they were made', () {
      final all = odd([
        for (var i = 0; i < 40; i++) ...[
          charge(1, 500, payee: '$i'),
          charge(1, 500, payee: '$i'),
        ],
      ]);
      expect(
        [for (final one in all) one.last.payeeId],
        [for (var i = 0; i < 40; i++) '$i'],
      );
    });

    test('the newest first', () {
      expect(
        ids(
          odd([
            charge(9, 500, payee: 'a'),
            charge(9, 500, payee: 'a'),
            charge(4, 700, payee: 'b'),
            charge(4, 700, payee: 'b'),
          ]),
        ),
        [
          ['3', '4'],
          ['1', '2'],
        ],
      );
    });
  });
}
