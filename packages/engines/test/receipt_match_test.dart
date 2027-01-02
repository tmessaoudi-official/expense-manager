import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// Whether the purchase of a receipt is in the ledger already (`ENG-006` rule
/// 9), and the name of a way to pay (`CAP-007` acceptance 11).
final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
final _day = Day(2026, 12, 31);

Payment _paid(
  String id,
  int minor, {
  Day? day,
  String? payee,
  String? rawText,
  String? feeOfId,
  ForeignAmount? foreign,
}) => Payment(
  id: id,
  accountId: 'bank',
  day: day ?? _day,
  amount: Money(minor, _eur),
  splits: [Split(amount: Money(minor, _eur))],
  payee: payee,
  rawText: rawText,
  feeOfId: feeOfId,
  foreign: foreign,
);

List<String> _found(
  List<Payment> known, {
  String? shop,
  Money? total,
  List<int> ways = const [],
}) => [
  for (final one in paidAlready(
    known,
    day: _day,
    total: total ?? Money(2350, _eur),
    shop: shop,
    ways: [for (final minor in ways) Money(minor, _eur)],
  ))
    [one.entry.id, ?one.part?.minor].join(' '),
];

void main() {
  test('eng_006_v_8', () {
    expect(
      _found([
        _paid('typed', -2350, payee: 'Lidl'),
        _paid('another amount', -2351, payee: 'Lidl'),
      ], shop: 'LIDL LYON'),
      ['typed'],
    );
    expect(_found([_paid('booked', -2350, day: _day.addDays(3))]), ['booked']);
    expect(_found([_paid('later', -2350, day: _day.addDays(4))]), isEmpty);
  });

  test('eng_006_v_9', () {
    final bank = _paid('bank', -1000, rawText: 'CB CHEZ LEA');
    expect(_found([bank], total: Money(1800, _eur), ways: [800, 1000]), [
      'bank 1000',
    ]);
    // Without the two, nothing says that it is a part of this purchase.
    expect(_found([bank], total: Money(1800, _eur)), isEmpty);
    expect(_found([bank], total: Money(1800, _eur), ways: [1000]), isEmpty);
    expect(
      _found([bank], total: Money(1800, _eur), ways: [1000, 700]),
      isEmpty,
    );
  });

  test('money given back is no way to pay', () {
    final known = [
      _paid('all', -1800),
      _paid('cinema', -2000),
      _paid('came in', 200),
    ];
    expect(_found(known, total: Money(1800, _eur), ways: [2000, -200]), [
      'all',
    ]);
  });

  test('a part that names the shop comes before all of it that does not', () {
    expect(
      _found(
        [_paid('all', -1800), _paid('part', -1000, payee: 'Chez Lea')],
        total: Money(1800, _eur),
        shop: 'CHEZ LEA',
        ways: [800, 1000],
      ),
      ['part 1000', 'all'],
    );
  });

  test('all of the purchase comes before a part of it', () {
    expect(
      _found(
        [
          _paid('part', -1350, day: _day),
          _paid('all', -2350, day: _day.addDays(1)),
        ],
        ways: [1350, 1000],
      ),
      ['all', 'part 1350'],
    );
  });

  test('looks one day before and three after', () {
    expect(
      _found([
        for (var i = -3; i <= 5; i++) _paid('$i', -2350, day: _day.addDays(i)),
      ]),
      ['0', '-1', '1', '2', '3'],
    );
  });

  test('puts the shop of the receipt first, then the nearest day', () {
    expect(
      _found([
        _paid('other shop', -2350, payee: 'Boulangerie'),
        _paid('late', -2350, rawText: 'CB LIDL 1234', day: _day.addDays(2)),
        _paid('near', -2350, payee: 'Lidl', day: _day.addDays(1)),
      ], shop: 'LIDL'),
      ['near', 'late', 'other shop'],
    );
  });

  test('money that came in, or a fee, is no purchase', () {
    expect(
      _found([_paid('refund', 2350), _paid('fee', -2350, feeOfId: 'other')]),
      isEmpty,
    );
  });

  test('knows a purchase by what the shop charged in its currency', () {
    final abroad = _paid(
      'abroad',
      -2990,
      foreign: ForeignAmount(
        original: Money(-100000, _tnd),
        status: FxStatus.estimated,
      ),
    );
    expect(_found([abroad], total: Money(100000, _tnd)), ['abroad']);
    expect(_found([abroad], total: Money(100000, _eur)), isEmpty);
  });

  test('a way to pay has one name, however it is printed', () {
    expect(paymentNameKey('Titres-Restaurant 1234'), 'TITRESRESTAURANT');
    expect(paymentNameKey('TITRES RESTAURANT :'), 'TITRESRESTAURANT');
    expect(paymentNameKey('Carte Déjeuner'), 'CARTEDEJEUNER');
    expect(paymentNameKey('*** 1234'), isEmpty);
  });
}
