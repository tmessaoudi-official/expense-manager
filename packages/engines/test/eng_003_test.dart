import 'package:engines/engines.dart';
import 'package:test/test.dart';

Money _m(int minor, String code) => Money(minor, Currency.of(code));

final _day = Day(2026, 12, 18);

final _reference = FxRate(
  base: Currency.of('EUR'),
  quote: Currency.of('TND'),
  value: Decimal.parse('3.3565'),
  day: _day,
  provider: FxProvider.bct,
);

void main() {
  test('eng_003_v_1', () {
    final cost = costOfTransfer(
      sent: _m(50000, 'EUR'),
      received: _m(1650000, 'TND'),
      reference: _reference,
      day: _day,
    ) as KnownCost;
    expect(cost.reference, _m(1678250, 'TND'));
    expect(cost.amount, _m(28250, 'TND'));
    expect(cost.basisPoints, 168);
  });

  test('eng_003_v_2', () {
    final cost = costOfPayment(
      amount: _m(-3055, 'EUR'),
      original: _m(-100000, 'TND'),
      reference: _reference,
      day: _day,
    ) as KnownCost;
    expect(cost.reference, _m(2979, 'EUR'));
    expect(cost.amount, _m(76, 'EUR'));
    expect(cost.basisPoints, 255);
  });

  test('eng_003_v_3', () {
    final cost = costOfPayment(
      amount: _m(-3055, 'EUR'),
      original: _m(-100000, 'TND'),
      reference: null,
      day: _day,
    );
    expect(cost, isA<UnknownCost>());
  });

  test('better than the reference is a gain, not hidden', () {
    final cost = costOfTransfer(
      sent: _m(50000, 'EUR'),
      received: _m(1700000, 'TND'),
      reference: _reference,
      day: _day,
    ) as KnownCost;
    expect(cost.amount, _m(-21750, 'TND'));
    expect(cost.basisPoints, -130);
  });

  test('money back in another currency costs what is missing from it', () {
    final cost = costOfPayment(
      amount: _m(2900, 'EUR'),
      original: _m(100000, 'TND'),
      reference: _reference,
      day: _day,
    ) as KnownCost;
    expect(cost.amount, _m(79, 'EUR'));
  });

  test('fees of the same currency join the total, the others stand apart', () {
    final cost = costOfTransfer(
      sent: _m(50000, 'EUR'),
      received: _m(1650000, 'TND'),
      reference: _reference,
      day: _day,
      fees: [_m(1000, 'TND'), _m(250, 'EUR')],
    ) as KnownCost;
    expect(cost.total, _m(29250, 'TND'));
    expect(cost.otherFees, [_m(250, 'EUR')]);
    // The share is that of the rate alone.
    expect(cost.basisPoints, 168);
  });

  test('fees are known even when the cost is not', () {
    final cost = costOfTransfer(
      sent: _m(50000, 'EUR'),
      received: _m(1650000, 'TND'),
      reference: null,
      day: _day,
      fees: [_m(250, 'EUR')],
    );
    expect(cost, isA<UnknownCost>());
    expect(cost.otherFees, [_m(250, 'EUR')]);
  });

  test('several are added by currency, each with its fees, and never one '
      'that nobody knows', () {
    ConversionCost sent(
      int received, {
      FxRate? at,
      List<Money> fees = const [],
    }) => costOfTransfer(
      sent: _m(50000, 'EUR'),
      received: _m(received, 'TND'),
      reference: at,
      day: _day,
      fees: fees,
    );
    final all = costTogether([
      sent(1650000, at: _reference, fees: [_m(250, 'EUR')]),
      sent(1680000, at: _reference, fees: [_m(1000, 'TND')]),
      costOfPayment(
        amount: _m(-3100, 'EUR'),
        original: _m(-100000, 'TND'),
        reference: _reference,
        day: _day,
      ),
      sent(1, fees: [_m(999, 'EUR')]),
    ]);
    expect(all.costs, [_m(28250 - 1750 + 1000, 'TND'), _m(250 + 121, 'EUR')]);
    expect((all.known, all.unknown), (3, 1));
    final none = costTogether([sent(1678250, at: _reference)]);
    expect(none.costs, isEmpty);
    expect(none.known, 1);
  });

  test('an entry has a cost once it was converted for good, without the fees '
      'that wait, or are estimated', () {
    Payment paid(FxStatus status) => Payment(
      accountId: 'bank',
      day: _day,
      amount: _m(-3100, 'EUR'),
      splits: [Split(amount: _m(-3100, 'EUR'))],
      foreign: ForeignAmount(
        original: _m(-100000, 'TND'),
        status: status,
        reference: _reference,
      ),
      fees: [
        Fee(accountId: 'bank', amount: _m(200, 'EUR')),
        // Taken in another currency: the reference gave what it comes to.
        Fee(accountId: 'bank', amount: _m(90, 'EUR'), isEstimated: true),
      ],
    );
    final cost = costOfEntry(paid(.realised))! as KnownCost;
    expect(cost.total, _m(200 + 121, 'EUR'));
    expect(costOfEntry(paid(.estimated)), isNull);
    Transfer moved(Money received) => Transfer(
      fromId: 'bank',
      toId: 'tunis',
      day: _day,
      sent: _m(50000, 'EUR'),
      received: received,
      reference: _reference,
    );
    final sent = costOfEntry(moved(_m(1650000, 'TND')))! as KnownCost;
    expect(sent.total, _m(28250, 'TND'));
    expect(costOfEntry(moved(_m(50000, 'EUR'))), isNull);
  });

  test('a yardstick older than the conversion says its age', () {
    final cost = costOfTransfer(
      sent: _m(50000, 'EUR'),
      received: _m(1650000, 'TND'),
      reference: _reference,
      day: _day.addDays(3),
    ) as KnownCost;
    expect(cost.rate.ageInDays, 3);
  });

  test('a reference too small to compare gives no share', () {
    final cost = costOfPayment(
      amount: _m(-1, 'EUR'),
      original: _m(-1, 'TND'),
      reference: _reference,
      day: _day,
    ) as KnownCost;
    expect(cost.amount, _m(1, 'EUR'));
    expect(cost.basisPoints, isNull);
  });

  test('the rate got is what arrived divided by what left', () {
    expect(
      realisedRate(from: _m(50000, 'EUR'), to: _m(1650000, 'TND')),
      Decimal.parse('3.3'),
    );
    expect(
      realisedRate(from: _m(-3055, 'EUR'), to: _m(-100000, 'TND')),
      Decimal.parse('3.273322422'),
    );
    // Ten digits that count, however small the rate is.
    expect(
      realisedRate(from: _m(100000, 'IDR'), to: _m(55, 'EUR')),
      Decimal.parse('0.00055'),
    );
    expect(
      realisedRate(from: _m(300000, 'IDR'), to: _m(17, 'EUR')),
      Decimal.parse('0.00005666666667'),
    );
  });
}
