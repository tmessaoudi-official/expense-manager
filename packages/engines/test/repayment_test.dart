import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// What came back for a purchase (`LED-011`).
void main() {
  final eur = Currency.of('EUR');
  final tnd = Currency.of('TND');
  final day = Day(2026, 12, 22);
  final rates = [
    FxRate(
      base: eur,
      quote: tnd,
      value: Decimal.parse('3.4'),
      day: day,
      provider: FxProvider.bct,
    ),
  ];
  Conversion euros(int minor) => Converted(Money(minor, eur), null);
  CameBack back(int cost, List<Conversion> returned) => CameBack.of(
    Money(cost, eur),
    [for (final value in returned) (value: value, isEstimated: false)],
  );
  (int, int, int) figures(CameBack it) =>
      (it.back.minor, it.missing.minor, it.beyond.minor);

  // LED-011 acceptance 7.
  test('several repayments add up to the purchase', () {
    expect(figures(back(5000, [])), (0, 5000, 0));
    expect(figures(back(5000, [euros(3500)])), (3500, 1500, 0));
    final whole = back(5000, [euros(3500), euros(1500)]);
    expect(figures(whole), (5000, 0, 0));
    expect(whole.isEstimated, isFalse);
  });

  test('more than the purchase is money in, never a cost below zero', () {
    expect(figures(back(5000, [euros(6000)])), (5000, 0, 1000));
    expect(figures(back(5000, [euros(5000), euros(1)])), (5000, 0, 1));
  });

  test('another currency counts at its rate, and says so', () {
    // 136,000 TND at 3,4 are 40,00 €; one thousandth more changes nothing.
    final it = back(5000, [
      convert(Money(136000, tnd), eur, rates: rates, day: day),
      euros(500),
    ]);
    expect(figures(it), (4500, 500, 0));
    expect(it.isEstimated, isTrue);
    expect(it.unconverted, 0);
  });

  test('a repayment that is an estimate itself says so', () {
    final it = CameBack.of(Money(5000, eur), [
      (value: euros(5000), isEstimated: true),
    ]);
    expect((figures(it), it.isEstimated), ((5000, 0, 0), true));
  });

  test('a purchase that is an estimate itself says so', () {
    final it = CameBack.of(Money(5000, eur), [
      (value: euros(500), isEstimated: false),
    ], isEstimated: true);
    expect((figures(it), it.isEstimated), ((500, 4500, 0), true));
  });

  test('without a rate it lowers nothing, and is counted', () {
    final it = back(5000, [
      convert(Money(136000, tnd), eur, rates: const [], day: day),
      euros(500),
    ]);
    expect(figures(it), (500, 4500, 0));
    expect((it.isEstimated, it.unconverted), (false, 1));
  });

  test('money of another currency than the purchase is refused', () {
    expect(
      () => back(5000, [Converted(Money(1000, tnd), null)]),
      throwsA(isA<CurrencyMismatch>()),
    );
  });

  group('each part of a divided purchase', () {
    List<int> left(List<int> parts, int back) => [
      for (final part in lessBack([
        for (final minor in parts) Money(minor, eur),
      ], Money(back, eur)))
        part.minor,
    ];

    // LED-011 acceptance 5 and 7.
    test('is lowered by its share', () {
      expect(left([-3000, -2000], 2500), [-1500, -1000]);
      expect(left([-3000, -2000], 0), [-3000, -2000]);
      expect(left([-3000, -2000], 5000), [0, 0]);
    });

    test('adds up exactly, whatever the rounding', () {
      // 1,00 over three equal parts: 34, 33, 33.
      expect(left([-1000, -1000, -1000], 100), [-966, -967, -967]);
      for (var back = 0; back <= 107; back++) {
        final parts = left([-1, -99, -7], back);
        expect(parts.reduce((a, b) => a + b), back - 107);
        expect(parts, everyElement(lessThanOrEqualTo(0)));
      }
    });

    test('stays as it is when nothing was paid', () {
      expect(left([0, 0], 0), [0, 0]);
    });
  });
}
