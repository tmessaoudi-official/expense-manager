import 'package:engines/engines.dart';
import 'package:test/test.dart';

const _january = Month(2027, 1);
const _february = Month(2027, 2);

Day _jan(int day) => Day(2027, 1, day);

CardPayment _pay(
  Day day, {
  String id = 'one',
  UseKind kind = .purchase,
  bool? said,
  String? text,
  String? name,
}) => (
  id: id,
  day: day,
  kind: kind,
  isSaidByCard: said,
  way: text == null ? null : wayOf(text),
  name: name,
);

/// "by one", "said" or "no", then what is asked about.
String _of(
  List<CardPayment> payments, {
  MonthlyUse rule = .purchase,
  Day? saidOn,
  Day? today,
  Month month = _january,
}) {
  final use = cardUse(
    payments,
    rule: rule,
    saidOn: saidOn,
    month: month,
    today: today ?? _jan(20),
  );
  final done = switch (use) {
    CardUse(:final by?) => 'by $by',
    CardUse(isDone: true) => 'said',
    _ => 'no',
  };
  return [done, for (final one in use.unknown) '$one?'].join(', ');
}

void main() {
  test('eng_039_v_1', () {
    expect(_of([_pay(_jan(4), said: true)]), 'by one');
    expect(_of([_pay(_jan(25), said: true)]), 'no');
  });

  test('eng_039_v_2', () {
    expect(_of([_pay(Day(2026, 12, 31), said: true)]), 'no');
  });

  test('eng_039_v_3', () {
    expect(_of([_pay(_jan(3), name: 'netflix')]), 'no, one?');
    final answered = _pay(_jan(3), name: 'netflix', said: true);
    expect(_of([answered]), 'by one');
    final next = _pay(Day(2027, 2, 3), id: 'two', name: 'netflix');
    expect(
      _of([answered, next], month: _february, today: Day(2027, 2, 3)),
      'by two',
    );
    // And the one after, of which nothing was said since.
    expect(
      _of(
        [answered, next, _pay(Day(2027, 3, 3), id: 'three', name: 'netflix')],
        month: const Month(2027, 3),
        today: Day(2027, 3, 3),
      ),
      'by three',
    );
  });

  test('eng_039_v_4', () {
    final rent = _pay(_jan(4), name: 'rent', said: false);
    expect(_of([rent]), 'no');
    expect(
      _of(
        [rent, _pay(Day(2027, 2, 4), id: 'two', name: 'rent')],
        month: _february,
        today: Day(2027, 2, 4),
      ),
      'no',
    );
  });

  test('eng_039_v_5', () {
    final cash = [_pay(_jan(5), kind: .withdrawal)];
    expect(_of(cash), 'no');
    expect(_of(cash, rule: .purchaseOrWithdrawal), 'by one');
  });

  test('eng_039_v_6', () {
    expect(_of([], saidOn: _jan(7), today: _jan(31)), 'said');
    expect(
      _of([], saidOn: _jan(7), month: _february, today: Day(2027, 2, 1)),
      'no',
    );
  });

  // The part of another account's purchase is a purchase of this one: what it
  // is told of is that purchase.
  test('eng_039_v_7', () {
    expect(_of([_pay(_jan(4), id: 'lunch', said: true)]), 'by lunch');
  });

  test('eng_039_v_8', () {
    expect(_of([_pay(_jan(4), kind: .fee)]), 'no');
    expect(_of([_pay(_jan(4), kind: .fee, said: true)]), 'no');
  });

  test('eng_039_v_9', () {
    expect(_of([_pay(_jan(4), text: 'PRLV SEPA EDF')]), 'no');
    expect(_of([_pay(_jan(4), text: 'CB CARREFOUR 03/01')]), 'by one');
  });

  test('eng_039_v_10', () {
    final payments = [_pay(_jan(4), said: true), _pay(_jan(5), id: 'two')];
    expect(_of(payments, month: _february, today: _jan(31)), 'no');
  });

  test('eng_039_v_11', () {
    final edf = _pay(_jan(4), said: true, text: 'PRLV SEPA EDF', name: 'edf');
    expect(_of([edf]), 'no');
    // The next one learns from the bank, not from the switch.
    expect(
      _of(
        [edf, _pay(Day(2027, 2, 4), id: 'two', name: 'edf')],
        month: _february,
        today: Day(2027, 2, 4),
      ),
      'no',
    );
  });

  test('eng_039_v_12', () {
    String bills(bool? said) => _of(
      [
        _pay(_jan(4), name: 'name orange', said: true),
        _pay(Day(2027, 2, 9), id: 'two', name: 'series orange', said: said),
        _pay(Day(2027, 3, 9), id: 'three', name: 'series orange'),
      ],
      month: said == null ? _february : const Month(2027, 3),
      today: said == null ? Day(2027, 2, 9) : Day(2027, 3, 9),
    );
    expect(bills(null), 'no, two?');
    expect(bills(false), 'no');
  });

  test('eng_039_v_13', () {
    final cash = [_pay(_jan(5), said: true, text: 'CB RETRAIT DAB PARIS')];
    expect(_of(cash), 'no');
    expect(_of(cash, rule: .purchaseOrWithdrawal), 'by one');
  });

  test('the first of a month is the one that is said, before the word of the '
      'user', () {
    expect(
      _of([
        _pay(_jan(9), id: 'nine', said: true),
        _pay(_jan(4), id: 'four', said: true),
        _pay(_jan(4), id: 'after', said: true),
        _pay(_jan(2), id: 'who'),
      ], saidOn: _jan(1)),
      'by four, who?',
    );
  });

  test('an answer holds for a year, and never for what has no name', () {
    final old = _pay(Day(2026, 1, 3), id: 'old', name: 'gym', said: true);
    final now = _pay(_jan(3), name: 'gym');
    expect(_of([old, now]), 'by one');
    expect(_of([old, _pay(_jan(4), name: 'gym')]), 'no, one?');
    expect(
      _of([_pay(_jan(2), id: 'a', said: true), _pay(_jan(3), id: 'b')]),
      'by a, b?',
    );
  });

  test('a later answer does not change what came before it', () {
    expect(
      _of([
        _pay(_jan(3), name: 'gym'),
        _pay(_jan(9), id: 'two', name: 'gym', said: true),
      ]),
      'by two, one?',
    );
  });

  test('what was said last of a name', () {
    final payments = [
      _pay(_jan(3), name: 'gym', said: false),
      _pay(_jan(9), id: 'two', name: 'gym', said: true),
    ];
    expect(lastSaid(payments, name: 'gym', on: _jan(20)), isTrue);
    expect(lastSaid(payments, name: 'gym', on: _jan(5)), isFalse);
    expect(lastSaid(payments, name: 'gym', on: Day(2028, 1, 10)), isNull);
    expect(lastSaid(payments, name: 'shop', on: _jan(20)), isNull);
  });

  group('the text of a bank tells', () {
    for (final (text, way) in [
      ('CB LIDL 31/12', BankWay.card),
      ('PAIEMENT PAR CARTE X1234 MONOPRIX', BankWay.card),
      ('PRLV SEPA EDF CLIENTS', BankWay.other),
      ('Prélèvement Free Mobile', BankWay.other),
      ('VIR INST M DUPONT', BankWay.other),
      ('VIREMENT LOYER', BankWay.other),
      ('CHEQUE 1234567', BankWay.other),
      ('DIRECT DEBIT VODAFONE', BankWay.other),
      ('RETRAIT DAB 30/12', BankWay.withdrawal),
      ('CB RETRAIT DAB PARIS', BankWay.withdrawal),
      ('CB RETRAIT DU 10/12', BankWay.withdrawal),
      ('CB RETRAIT PARIS 12/12', BankWay.withdrawal),
      ('CARTE X1234 RETRAIT 12/12 TUNIS', BankWay.withdrawal),
      ('CARTE VISA RETRAIT 12/12', BankWay.withdrawal),
      ('CARTE VISA PREMIER RETRAIT 12/12 PARIS', BankWay.withdrawal),
      ('CB LE RETRAITE CLUB', BankWay.card),
      // What the bank takes for the card is no payment with it.
      ('CB COTISATION MENSUELLE', null),
      ('CARTE VISA COTISATION MENSUELLE', null),
      ('CARTE BANCAIRE FRAIS DE TENUE', null),
      ('CB X1234 COMMISSION RETRAIT DAB', null),
      ('CB X1234 COMMISSIONS CHANGE', null),
      ('CARTE COTISATIONS', null),
      ('CB COTIS MENSUELLE', null),
      ('CARTE VISA PREMIER COTISATION', null),
      ('CARTE BANCAIRE GOLD MASTERCARD COTIS. ANNUELLE', null),
      ('CARTE DEBIT INTERNATIONALE FRAIS HORS ZONE', null),
      ('CARTE VISA DEBIT DIFFERE COTISATION', null),
      ('CARTE A DEBIT DIFFERE COTISATION', null),
      ('CB CREDIT MUTUEL COTISATION', null),
      ('CB A LA BONNE HEURE', BankWay.card),
      ('CARTE MASTERCARD STANDARD COTISATION', null),
      ('CB PREMIER CRU', BankWay.card),
      ('CB GOLD BIJOUX', BankWay.card),
      ('CB FRAISE ET CIE', BankWay.card),
      ('FRAIS RETRAIT DAB 12/12', null),
      ('PRLV COTISATION CARTE', BankWay.other),
      ('LIDL 1234', null),
      ('VIRGIN ATLANTIC', null),
      ('LE CHEQUE DEJEUNER', null),
    ]) {
      test('$text: ${way?.name}', () => expect(wayOf(text), way));
    }
  });
}
