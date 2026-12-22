import 'dart:io';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

typedef _Case = ({
  String group,
  String text,
  String account,
  String country,
  String expected,
  bool ambiguous,
  String rest,
});

List<_Case> _corpus() => [
  for (final line in File('test/fixtures/amounts.txt').readAsLinesSync())
    if (line.trim().isNotEmpty && !line.startsWith('#'))
      _read(line.split('|').map((cell) => cell.trim()).toList()),
];

_Case _read(List<String> cells) {
  if (cells.length != 7) throw FormatException('Not 7 cells', '$cells');
  return (
    group: cells[0],
    text: cells[1],
    account: cells[2],
    country: cells[3],
    expected: cells[4],
    ambiguous: cells[5] == 'ambiguous',
    rest: cells[6],
  );
}

void _check(_Case c) {
  final found = parseAmount(
    c.text,
    accountCurrency: c.account == '-' ? null : Currency.of(c.account),
    country: c.country,
  );
  if (c.expected == 'none') {
    expect(found, isNull, reason: c.text);
    return;
  }
  expect(found, isNotNull, reason: c.text);
  final money = found!.money;
  expect('${money.minor} ${money.currency.code}', c.expected, reason: c.text);
  expect(found.isAmbiguous, c.ambiguous, reason: 'ambiguous? ${c.text}');
  expect(found.rest, c.rest, reason: 'rest of ${c.text}');
}

void main() {
  final corpus = _corpus();

  void vector(int n) {
    final cases = corpus.where((c) => c.group == 'v$n');
    expect(cases, isNotEmpty);
    cases.forEach(_check);
  }

  test('eng_004_v_1', () => vector(1));
  test('eng_004_v_2', () => vector(2));
  test('eng_004_v_3', () => vector(3));
  test('eng_004_v_4', () => vector(4));
  test('eng_004_v_5', () => vector(5));
  test('eng_004_v_6', () => vector(6));
  test('eng_004_v_7', () => vector(7));
  test('eng_004_v_8', () => vector(8));

  group('corpus', () {
    for (final c in corpus.where((c) => c.group == '.')) {
      test('"${c.text}" in ${c.account}, ${c.country}', () => _check(c));
    }
  });

  test('a fixed currency of the template wins over the account', () {
    final found = parseAmount(
      '14,500',
      templateCurrency: Currency.of('TND'),
      accountCurrency: Currency.of('EUR'),
      country: 'FR',
    );
    expect(found!.money, Money(14500, Currency.of('TND')));
  });

  test('the app keypad is never ambiguous', () {
    final found = parseAmount('14,500', country: 'TN', fromKeypad: true);
    expect(found!.money.minor, 14500);
    expect(found.isAmbiguous, isFalse);
  });

  test('a long hostile text takes no time', () {
    for (final part in ['1.', '1 234 ', '٫1', 'dt ', '1-', '12;', '(-']) {
      final watch = Stopwatch()..start();
      parseAmount('${part * 20000}1a', country: 'TN');
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)), reason: part);
    }
  });

  test('a country with no known currency and no other clue gives nothing', () {
    expect(parseAmount('14', country: 'ZZ'), isNull);
  });

  group('what the app shows is read back as the same amount', () {
    void check(Money money, String locale, DigitsStyle digits, Currency other) {
      final text = formatMoney(money, locale: locale, digits: digits);
      final found = parseAmount(
        text,
        accountCurrency: other,
        country: 'FR',
        fromKeypad: true,
      );
      expect(found?.money, money, reason: '$locale "$text"');
    }

    for (final locale in supportedLocales) {
      test(locale, () {
        for (final currency in Currency.accountable) {
          // A currency that hides decimals cannot be read back from a screen.
          if (currency.displayDigits < currency.storageExponent) continue;
          for (final digits in DigitsStyle.values) {
            for (final minor in [1, 14500, 1234567, 100000000, -2550]) {
              check(Money(minor, currency), locale, digits, currency);
            }
          }
        }
      });
    }

    test('in an account of another currency too', () {
      for (final locale in supportedLocales) {
        for (final code in ['TND', 'EUR', 'JPY', 'GBP', 'CHF', 'CAD', 'KWD']) {
          final money = Money(-1234500, Currency.of(code));
          check(money, locale, DigitsStyle.latin, Currency.of('SEK'));
        }
      }
    });
  });

  group('the echo in words', () {
    String words(int minor, String code, String locale) =>
        echoInWords(Money(minor, Currency.of(code)), locale: locale);

    test('names both units of the dinar and the euro', () {
      expect(words(14500, 'TND', 'fr-TN'), '14 dinars 500 millimes');
      expect(words(1450000, 'TND', 'fr-FR'), '1\u202f450 dinars');
      expect(words(1001, 'TND', 'en-GB'), '1 dinar 1 millime');
      expect(words(1450, 'EUR', 'fr-FR'), '14 euros 50 centimes');
      expect(words(1450, 'EUR', 'en-GB'), '14 euros 50 cents');
      expect(words(50, 'EUR', 'fr-FR'), '50 centimes');
      expect(words(0, 'EUR', 'fr-FR'), '0 euro');
      expect(words(0, 'EUR', 'en-GB'), '0 euros');
      expect(words(-1450, 'EUR', 'en-GB'), '-14 euros 50 cents');
    });

    test('counts the small unit of any other currency as a fraction', () {
      expect(words(1450000, 'USD', 'en-US'), '14,500 US dollars');
      expect(words(1405, 'USD', 'en-US'), '14 US dollars 05/100');
      expect(words(1, 'CLF', 'en-US'), startsWith('0 Chilean'));
      expect(words(1, 'CLF', 'en-US'), endsWith('0001/10000'));
      expect(words(1000, 'JPY', 'fr-FR'), '1\u202f000 yens japonais');
    });

    test('the two readings of one text never sound the same', () {
      expect(words(14500, 'TND', 'fr-TN'), isNot(words(14500000, 'TND', 'fr')));
    });
  });
}
