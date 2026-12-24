import 'package:engines/engines.dart';
import 'package:test/test.dart';

Money _m(int minor, String code) => Money(minor, Currency.of(code));

FxRate _rate(
  String base,
  String quote,
  String value, {
  String day = '2026-12-18',
  FxProvider provider = FxProvider.bct,
}) => FxRate(
  base: Currency.of(base),
  quote: Currency.of(quote),
  value: Decimal.parse(value),
  day: Day.parse(day),
  provider: provider,
);

Conversion _convert(
  Money money,
  String target,
  List<FxRate> rates, {
  String day = '2026-12-18',
}) => convert(money, Currency.of(target), rates: rates, day: Day.parse(day));

int? _minor(Conversion c) => switch (c) {
  Converted(:final money) => money.minor,
  Unconverted() => null,
};

void main() {
  final eurTnd = _rate('EUR', 'TND', '3.3565');

  test('eng_002_v_1', () {
    expect(_minor(_convert(_m(1250, 'EUR'), 'TND', [eurTnd])), 41956);
  });

  test('eng_002_v_2', () {
    expect(_minor(_convert(_m(41956, 'TND'), 'EUR', [eurTnd])), 1250);
  });

  test('eng_002_v_3', () {
    // Half to even goes down here, and up on the next odd cent.
    final rate = _rate('EUR', 'USD', '1.01', provider: FxProvider.ecb);
    expect(_minor(_convert(_m(250, 'EUR'), 'USD', [rate])), 252);
    expect(_minor(_convert(_m(350, 'EUR'), 'USD', [rate])), 354);
    expect(_minor(_convert(_m(-250, 'EUR'), 'USD', [rate])), -252);
  });

  test('eng_002_v_4', () {
    final rate = _rate('JPY', 'TND', '0.0189938');
    expect(_minor(_convert(_m(5000, 'JPY'), 'TND', [rate])), 94969);
  });

  test('eng_002_v_5', () {
    expect(_m(10000, 'TND').split(3).map((part) => part.minor), [
      3334,
      3333,
      3333,
    ]);
  });

  test('eng_002_v_6', () {
    final later = _rate('EUR', 'TND', '3.3565', day: '2026-12-19');
    for (final rates in [
      <FxRate>[],
      [later],
    ]) {
      final result = _convert(_m(1250, 'EUR'), 'TND', rates);
      expect(result, isA<Unconverted>());
      expect(_minor(result), isNot(1250));
      expect((result as Unconverted).source, _m(1250, 'EUR'));
    }
  });

  test('eng_002_v_7', () {
    final money = _m(1500250, 'IQD');
    expect(money.minor, 1500250);
    expect(formatMoney(money, locale: 'en-GB'), 'IQD\u00a01,500');
  });

  test('eng_002_v_8', () {
    // The database half of this vector is repeated in packages/store.
    for (final money in [_m(12345, 'CLF'), _m(500, 'XOF')]) {
      final saved = (minor: money.minor, code: money.currency.code);
      expect(Money(saved.minor, Currency.of(saved.code)), money);
    }
  });

  group('which rate is used', () {
    AppliedRate? find(
      String from,
      String to,
      List<FxRate> rates, {
      String day = '2026-12-18',
    }) => selectRate(
      from: Currency.of(from),
      to: Currency.of(to),
      rates: rates,
      day: Day.parse(day),
    );

    test(
      'the day itself, else the latest earlier one, flagged with its age',
      () {
        final rates = [
          _rate('EUR', 'TND', '3.30', day: '2026-12-16'),
          _rate('EUR', 'TND', '3.35'),
          _rate('EUR', 'TND', '3.40', day: '2026-12-21'),
        ];
        expect(find('EUR', 'TND', rates)!.ageInDays, 0);
        expect(find('EUR', 'TND', rates)!.isCarriedForward, isFalse);
        final carried = find('EUR', 'TND', rates, day: '2026-12-20')!;
        expect(carried.day, Day.parse('2026-12-18'));
        expect(carried.ageInDays, 2);
        expect(carried.isCarriedForward, isTrue);
        final yesterday = find('EUR', 'TND', rates, day: '2026-12-19')!;
        expect(yesterday.isCarriedForward, isTrue);
      },
    );

    test('a dinar pair ignores every provider but the central bank', () {
      final rates = [
        _rate('EUR', 'TND', '9', provider: FxProvider.blend),
        _rate('EUR', 'TND', '3.35', day: '2026-12-10'),
      ];
      expect(find('EUR', 'TND', rates)!.provider, FxProvider.bct);
      expect(find('EUR', 'TND', [rates.first]), isNull);
    });

    test('a pair without the euro is the ratio of its two euro rates', () {
      final rates = [
        _rate('EUR', 'USD', '1.20', provider: FxProvider.ecb),
        _rate('EUR', 'JPY', '180', provider: FxProvider.ecb),
      ];
      final found = find('USD', 'JPY', rates)!;
      expect(found.isDerived, isTrue);
      expect(found.provider, FxProvider.ecb);
      expect(_minor(_convert(_m(1000, 'USD'), 'JPY', rates)), 1500);
    });

    test('the two halves of a derived rate are from the same day', () {
      final rates = [
        _rate('EUR', 'USD', '1.20', provider: FxProvider.ecb),
        _rate(
          'EUR',
          'USD',
          '1.10',
          provider: FxProvider.ecb,
          day: '2026-12-17',
        ),
        _rate('EUR', 'JPY', '165', provider: FxProvider.ecb, day: '2026-12-17'),
      ];
      final found = find('USD', 'JPY', rates)!;
      expect(found.day, Day.parse('2026-12-17'));
      expect(_minor(_convert(_m(1000, 'USD'), 'JPY', rates)), 1500);
    });

    test('anything else uses the blended rate, labelled indicative', () {
      final rates = [_rate('EUR', 'DZD', '150', provider: FxProvider.blend)];
      expect(find('EUR', 'DZD', rates)!.isIndicative, isTrue);
    });

    test('with no rate of its own, a pair goes through the euro, then the '
        'dinar', () {
      final viaEuro = [
        _rate('EUR', 'DZD', '150', provider: FxProvider.blend),
        _rate('EUR', 'USD', '1.20', provider: FxProvider.ecb),
      ];
      final found = find('USD', 'DZD', viaEuro)!;
      expect(found.isDerived, isTrue);
      expect(found.isIndicative, isTrue);
      expect(_minor(_convert(_m(120, 'USD'), 'DZD', viaEuro)), 15000);

      final viaDinar = [_rate('LYD', 'TND', '0.5'), _rate('SAR', 'TND', '0.8')];
      expect(find('SAR', 'LYD', viaDinar)!.isDerived, isTrue);
      expect(_minor(_convert(_m(100, 'SAR'), 'LYD', viaDinar)), 1600);

      // Both ways are open, and they disagree.
      final both = [
        _rate('EUR', 'SAR', '4', provider: FxProvider.blend),
        _rate('EUR', 'LYD', '8', provider: FxProvider.blend),
        ...viaDinar,
      ];
      expect(_minor(_convert(_m(100, 'SAR'), 'LYD', both)), 2000);
    });

    test('a rate of two banks is not told as the rate of one', () {
      final rates = [
        _rate('EUR', 'TRY', '40', provider: FxProvider.ecb),
        _rate('EUR', 'TND', '3.2'),
      ];
      for (final (from, to) in [('TRY', 'TND'), ('TND', 'TRY')]) {
        final found = find(from, to, rates)!;
        expect(found.provider, FxProvider.blend);
        expect(found.isDerived, isTrue);
        // Both are official.
        expect(found.isIndicative, isFalse);
      }
    });

    test('the same currency needs no rate', () {
      expect(_minor(_convert(_m(1250, 'EUR'), 'EUR', [])), 1250);
    });

    test('a rate of zero or below is refused', () {
      expect(() => _rate('EUR', 'TND', '0'), throwsArgumentError);
      expect(() => _rate('EUR', 'TND', '-1'), throwsArgumentError);
    });
  });

  test('the stored direction is used before the opposite one', () {
    final direct = _rate('EUR', 'TND', '3.3565');
    final opposite = _rate('TND', 'EUR', '0.2979');
    for (final rates in [
      [direct, opposite],
      [opposite, direct],
    ]) {
      expect(_minor(_convert(_m(100000, 'EUR'), 'TND', rates)), 3356500);
      expect(_minor(_convert(_m(1000000, 'TND'), 'EUR', rates)), 29790);
    }
    // A newer rate still wins, whatever its direction.
    final older = _rate('EUR', 'TND', '3', day: '2026-12-17');
    expect(
      _minor(_convert(_m(100000, 'EUR'), 'TND', [older, opposite])),
      3356831,
    );
  });

  test('a blended rate never stands in for a missing official one', () {
    final dollar = _rate(
      'EUR',
      'USD',
      '1.2',
      day: '2026-12-10',
      provider: FxProvider.ecb,
    );
    final yen = _rate('EUR', 'JPY', '180', provider: FxProvider.ecb);
    final blend = _rate(
      'EUR',
      'JPY',
      '100',
      day: '2026-12-10',
      provider: FxProvider.blend,
    );
    final result = _convert(_m(10000, 'USD'), 'JPY', [dollar, yen, blend]);
    expect(result, isA<Unconverted>());
  });
}
