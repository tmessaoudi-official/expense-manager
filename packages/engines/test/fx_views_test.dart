import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final Currency usd = Currency.of('USD');
final Currency xof = Currency.of('XOF');
final Day day = Day(2026, 12, 22);

FxRate rate(String id, Currency quote, String value, FxProvider provider) =>
    FxRate(
      id: id,
      base: eur,
      quote: quote,
      value: Decimal.parse(value),
      day: Day(2026, 12, 18),
      provider: provider,
    );

final List<FxRate> rates = [
  rate('bct', tnd, '3.2', FxProvider.bct),
  rate('ecb', usd, '1.1', FxProvider.ecb),
];

void main() {
  test('CUR-004: a combined total says what it leaves out', () {
    final seen = combine(
      [Money(10000, eur), Money(320000, tnd), Money(5000, xof), Money(0, xof)],
      eur,
      rates: rates,
      day: day,
    );
    expect(seen.total, Money(20000, eur));
    expect(seen.leftOut, 1);
    expect(seen.rates.keys, ['TND']);
    expect(seen.rates['TND']!.ageInDays, 4);
    expect(combine(const [], eur, rates: rates, day: day).total, Money(0, eur));
  });

  test('the yardstick shown is the one that is kept', () {
    FxRate? of(Currency from, Currency to) =>
        yardstickOf(from: from, to: to, rates: rates, day: day);
    expect(of(tnd, eur)!.id, 'bct');
    expect(of(xof, eur), isNull);
    final derived = of(usd, tnd)!;
    expect(derived.kind, RateKind.derived);
    expect('${derived.value}', '2.909090909');
  });

  test('a rate reads both ways', () {
    final applied = selectRate(from: tnd, to: eur, rates: rates, day: day)!;
    expect(('${applied.value}', '${applied.opposite}'), ('0.3125', '3.2'));
  });

  test('a rate is typed with a point or a comma', () {
    for (final (text, value) in [
      ('3,3353', '3.3353'),
      (' 3.3353 ', '3.3353'),
      ('655,957', '655.957'),
      ('0,0015', '0.0015'),
      ('٣٫٣٥', '3.35'),
      ('۳٫۳۵', '3.35'),
      ('3', '3'),
    ]) {
      expect('${parseRate(text)}', value, reason: text);
    }
    for (final text in ['', '0', '0,000', '3,', ',3', '-3', '3 3', '1.2.3']) {
      expect(parseRate(text), isNull, reason: text);
    }
  });

  test('a rate far from the known one is likely to be a mistake', () {
    for (final (typed, isFar) in [
      ('150', true),
      ('33,3', true),
      ('0,3', true),
      // The other way round.
      ('0,30', true),
      ('3,3', false),
      // Half as high again, then a little over, on both sides.
      ('4,8', false),
      ('4,81', true),
      ('2,14', false),
      ('2,13', true),
    ]) {
      expect(
        isFarFrom(parseRate(typed)!, Decimal.parse('3.2')),
        isFar,
        reason: typed,
      );
    }
  });

  test('a comma parts the thousands where the language writes them so', () {
    for (final (text, value) in [
      ('1,000', '1000'),
      ('1,234.50', '1234.5'),
      ('12,345,678', '12345678'),
      // It parts nothing: it is the point of another language.
      ('12,5', '12.5'),
      ('1234,567', '1234.567'),
      ('0,5', '0.5'),
    ]) {
      expect(
        '${parseNumber(text, commaPartsThousands: true)}',
        value,
        reason: text,
      );
    }
    expect('${parseNumber('1,000')}', '1');
    expect(parseNumber('1,000,5', commaPartsThousands: true), isNull);
  });
}
