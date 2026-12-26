import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

void main() {
  group('a number of Excel', () {
    test('ENG-015 vector 6: its noise is cut, and no more', () {
      expect(moneyOfExcel('12.499999999999998', _eur), Money(1250, _eur));
      expect(moneyOfExcel('14.5', _tnd), Money(14500, _tnd));
      expect(moneyOfExcel('12.345', _eur), isNull);
    });

    test('is read in every way Excel stores it', () {
      expect(moneyOfExcel('-5.0000000000000003E-2', _eur), Money(-5, _eur));
      expect(moneyOfExcel('1.2E3', _eur), Money(120000, _eur));
      expect(
        moneyOfExcel('120', Currency.of('JPY')),
        Money(120, Currency.of('JPY')),
      );
      expect(moneyOfExcel('0', _eur), Money(0, _eur));
      expect(moneyOfExcel('', _eur), isNull);
      expect(moneyOfExcel('abc', _eur), isNull);
      expect(moneyOfExcel('1E40', _eur), isNull);
      expect(moneyOfExcel('1E999999999', _eur), isNull);
    });
  });

  group('a date of Excel', () {
    test('ENG-015 vector 7: days are counted from 1900', () {
      expect(dayOfExcel('46093', from1904: false), Day(2026, 3, 12));
    });

    test('or from 1904, and an hour is left out', () {
      // The two systems are 1,462 days apart.
      expect(dayOfExcel('44631', from1904: true), Day(2026, 3, 12));
      expect(dayOfExcel('46093.75', from1904: false), Day(2026, 3, 12));
      expect(dayOfExcel('0', from1904: true), Day(1904, 1, 1));
    });

    test('has a 29 February 1900 that never was', () {
      expect(dayOfExcel('1', from1904: false), Day(1900, 1, 1));
      expect(dayOfExcel('59', from1904: false), Day(1900, 2, 28));
      expect(dayOfExcel('60', from1904: false), isNull);
      expect(dayOfExcel('61', from1904: false), Day(1900, 3, 1));
    });

    test('is none when the number cannot be one', () {
      expect(dayOfExcel('-1', from1904: false), isNull);
      expect(dayOfExcel('0', from1904: false), isNull);
      expect(dayOfExcel('2958466', from1904: false), isNull);
      expect(dayOfExcel('x', from1904: false), isNull);
    });
  });

  group('a written date', () {
    test('is read in the order asked for, whatever separates it', () {
      final twelfth = Day(2026, 3, 12);
      for (final text in [
        '12/03/2026',
        '12-03-2026',
        '12.03.26',
        '12 3 2026',
      ]) {
        expect(DayOrder.dayFirst.read(text), twelfth, reason: text);
      }
      expect(DayOrder.monthFirst.read('3/12/2026'), twelfth);
      expect(DayOrder.yearFirst.read('2026-03-12'), twelfth);
      expect(DayOrder.yearFirst.read('20260312'), twelfth);
      expect(DayOrder.yearFirst.read('2026-03-12T08:15:00Z'), twelfth);
      expect(DayOrder.dayFirst.read(' 12/03/2026 08:15 '), twelfth);
    });

    test('that does not exist is none', () {
      expect(DayOrder.dayFirst.read('31/02/2026'), isNull);
      expect(DayOrder.monthFirst.read('13/01/2026'), isNull);
      expect(DayOrder.dayFirst.read('2026-03-12'), isNull);
      expect(DayOrder.yearFirst.read('12/03/2026'), isNull);
      expect(DayOrder.dayFirst.read('12/03/2026 Pain'), isNull);
      expect(DayOrder.dayFirst.read('12/03-2026'), isNull);
      expect(DayOrder.dayFirst.read(''), isNull);
    });
  });

  group('an amount whose decimal mark is known', () {
    ParsedAmount? read(String text, Currency currency, String mark) =>
        parseAmount(
          text,
          country: 'FR',
          accountCurrency: currency,
          decimalMark: mark,
        );

    test('has one meaning', () {
      final dinars = read('14,500', _tnd, ',')!;
      expect((dinars.money.minor, dinars.isAmbiguous), (14500, false));
      final grouped = read('14,500', _eur, '.')!;
      expect((grouped.money.minor, grouped.isAmbiguous), (1450000, false));
      expect(read('1.234,56', _eur, ',')!.money.minor, 123456);
      expect(read('-1 234,56', _eur, ',')!.money.minor, -123456);
      expect(read('1234', _eur, ',')!.money.minor, 123400);
    });

    test('is refused when it is written the other way', () {
      expect(read('14.50', _eur, ','), isNull);
      expect(read('1,234.56', _eur, ','), isNull);
      expect(read('1,2,3', _eur, ','), isNull);
      expect(read('1,234,56', _eur, ','), isNull);
      expect(read('1,234.567', _eur, ','), isNull);
      expect(read('1,5.000', _eur, ','), isNull);
      expect(read('12,345', _eur, ','), isNull);
    });

    test('may end with zeros that the currency does not have', () {
      expect(read('12,5000', _eur, ',')!.money.minor, 1250);
      expect(read('12,000', Currency.of('JPY'), ',')!.money.minor, 12);
    });
  });
}
