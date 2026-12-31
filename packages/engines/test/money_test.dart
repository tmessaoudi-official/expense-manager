import 'dart:math';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _tnd = Currency.of('TND');
final Currency _eur = Currency.of('EUR');

void main() {
  group('guard_basis_declared: two currencies never meet', () {
    final a = Money(1, _tnd);
    final b = Money(1, _eur);

    test('adding, subtracting and comparing are errors', () {
      for (final operation in <Object? Function()>[
        () => a + b,
        () => a - b,
        () => a < b,
        () => a >= b,
        () => a.compareTo(b),
        () => Money.sum([a, b], _tnd),
      ]) {
        expect(operation, throwsA(isA<CurrencyMismatch>()));
      }
    });

    test('they are not equal, even at zero', () {
      expect(Money(0, _tnd) == Money(0, _eur), isFalse);
    });
  });

  test('an amount too large is an error, never a wrong amount', () {
    const largest = 0x7FFFFFFFFFFFFFFF;
    expect(() => Money(largest, _tnd) + Money(1, _tnd), throwsRangeError);
    expect(() => Money(-largest, _tnd) - Money(2, _tnd), throwsRangeError);
    expect(Money(largest, _tnd) - Money(1, _tnd), Money(largest - 1, _tnd));
  });

  test('parts always add up, in the order of the weights', () {
    final random = Random(20261222);
    for (var i = 0; i < 2000; i++) {
      final money = Money(random.nextInt(1 << 32) - (1 << 31), _tnd);
      final weights = List.generate(
        1 + random.nextInt(7),
        (_) => random.nextInt(1000),
      );
      if (weights.every((w) => w == 0)) weights[0] = 1;
      final parts = money.allocate(weights);
      expect(Money.sum(parts, _tnd), money, reason: '$money by $weights');
      for (var p = 0; p < parts.length; p++) {
        if (weights[p] == 0) expect(parts[p].isZero, isTrue);
      }
    }
  });

  test('the parts left over go to the largest remainders, then the first', () {
    List<int> shares(int minor, List<int> weights) => [
      for (final part in Money(minor, _eur).allocate(weights)) part.minor,
    ];
    expect(shares(100, [1, 2]), [33, 67]);
    expect(shares(100, [1, 1, 4]), [17, 17, 66]);
    expect(shares(-100, [1, 1, 1]), [-34, -33, -33]);
  });

  test('impossible shares are refused', () {
    for (final weights in [
      <int>[],
      [0, 0],
      [1, -1],
    ]) {
      expect(() => Money(1, _eur).allocate(weights), throwsArgumentError);
    }
  });

  group('the currency table', () {
    test('holds the decimals of the standard', () {
      int stored(String code) => Currency.of(code).storageExponent;
      expect(stored('TND'), 3);
      expect(stored('EUR'), 2);
      expect(stored('JPY'), 0);
      expect(stored('CLF'), 4);
      expect(stored('IQD'), 3);
      expect(Currency.of('IQD').displayDigits, 0);
      expect(Currency.all, hasLength(178));
      expect(Currency.isoListVersion, '2026-09-17');
      expect(Currency.cldrVersion, '49.0.0');
    });

    test('the 13 codes without a minor unit cannot hold an account', () {
      final others = Currency.all.where((c) => !c.isAccountable);
      expect(others.map((c) => c.code).toSet(), {
        'XAG', 'XAU', 'XBA', 'XBB', 'XBC', 'XBD', 'XDR', 'XPD', 'XPT', //
        'XSU', 'XTS', 'XUA', 'XXX',
      });
      expect(Currency.accountable, hasLength(165));
    });

    test('the cash step is counted in stored units', () {
      expect(Currency.of('CHF').cashStep, 5);
      expect(Currency.of('HUF').cashStep, 500);
      expect(Currency.of('TND').cashStep, 0);
    });

    test('an unknown code is an error, or null when asked for', () {
      expect(() => Currency.of('ZZZ'), throwsArgumentError);
      expect(Currency.tryOf('ZZZ'), isNull);
    });
  });

  group('display', () {
    String show(int minor, String code, String locale) =>
        formatMoney(Money(minor, Currency.of(code)), locale: locale);

    test('follows the locale and the currency', () {
      expect(show(14500, 'TND', 'fr-TN'), '14,500\u00a0DT');
      expect(show(1450, 'EUR', 'fr-FR'), '14,50\u00a0€');
      expect(show(1234567, 'TND', 'fr-TN'), '1\u202f234,567\u00a0DT');
      expect(show(123456, 'EUR', 'en-GB'), '€1,234.56');
      expect(show(14500, 'TND', 'en-GB'), 'TND\u00a014.500');
      expect(show(-1450, 'EUR', 'fr-FR'), '-14,50\u00a0€');
      expect(show(-1450, 'EUR', 'en-GB'), '-€14.50');
      expect(show(5, 'EUR', 'en-GB'), '€0.05');
      expect(show(1000, 'JPY', 'fr-FR'), '1\u202f000\u00a0JPY');
    });

    test('keeps the direction marks in Arabic', () {
      expect(show(1234500, 'TND', 'ar-TN'), '\u200f1.234,500\u00a0د.ت.\u200f');
      expect(show(-1500, 'TND', 'ar-TN'), '\u200f\u200e-1,500\u00a0د.ت.\u200f');
      expect(CurrencyFormat.of('ar-TN', _tnd).bidiMarks, contains('\u200f'));
      expect(CurrencyFormat.of('fr-TN', _tnd).bidiMarks, isNull);
    });

    test('writes Arabic digits when the user asks for them', () {
      expect(
        formatMoney(
          Money(1234500, _tnd),
          locale: 'ar-TN',
          digits: DigitsStyle.arabicIndic,
        ),
        '\u200f١٬٢٣٤٫٥٠٠\u00a0د.ت.\u200f',
      );
    });

    test('never writes "din" for the dinar', () {
      for (final locale in supportedLocales) {
        expect(show(1500, 'TND', locale), isNot(contains('din')));
      }
    });

    test('an unknown region falls back to its language', () {
      expect(show(1450, 'EUR', 'fr-BE'), show(1450, 'EUR', 'fr-FR'));
      expect(show(1450, 'EUR', 'ar-EG'), show(1450, 'EUR', 'ar-TN'));
      expect(show(1450, 'EUR', 'de-DE'), show(1450, 'EUR', 'en-GB'));
    });

    test('hidden decimals are rounded half to even', () {
      expect(show(1500, 'IQD', 'en-GB'), 'IQD\u00a02');
      expect(show(2500, 'IQD', 'en-GB'), 'IQD\u00a02');
      expect(show(2501, 'IQD', 'en-GB'), 'IQD\u00a03');
      expect(show(-400, 'IQD', 'en-GB'), 'IQD\u00a00');
    });

    test('a currency format says where its symbol goes', () {
      expect(
        CurrencyFormat.of('fr-TN', _tnd).symbolPosition,
        SymbolPosition.after,
      );
      expect(
        CurrencyFormat.of('en-GB', _eur).symbolPosition,
        SymbolPosition.before,
      );
    });
  });

  group('calendar days', () {
    test('count across months, years and leap days', () {
      expect(Day.parse('2026-12-31').addDays(1).toString(), '2027-01-01');
      expect(Day.parse('2028-02-28').addDays(1).toString(), '2028-02-29');
      expect(Day.parse('2026-12-20').daysSince(Day.parse('2026-12-18')), 2);
      expect(Day.parse('2026-01-01') < Day.parse('2026-01-02'), isTrue);
    });

    test('refuse a day that does not exist', () {
      for (final bad in ['2026-02-29', '2026-13-01', '26-01-01', 'today']) {
        expect(() => Day.parse(bad), throwsFormatException, reason: bad);
      }
    });
  });
}
