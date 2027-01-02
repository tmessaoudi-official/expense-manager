import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// The vectors of `ENG-043`. What else the rules say is in `moving_test.dart`,
/// and those that need a ledger in `moving_repository_test.dart` of the store.
final Currency _eur = Currency.of('EUR');
final _today = Day(2027, 1, 10);

Money _euros(int minor) => Money(minor, _eur);

FormerRow _row(
  String id,
  FormerKind kind,
  String amount, {
  String day = '2026-05-06',
  String on = 'bank',
  String? category,
  String? pair,
  String text = '',
  String? typed,
}) => FormerRow(
  id: id,
  kind: kind,
  day: day,
  accountId: on,
  amount: amount,
  categoryId: category,
  pairId: pair,
  text: text,
  typed: typed,
  typedCurrencyCode: typed == null ? null : 'TND',
);

final class _File {
  new(List<FormerRow> rows, {List<FormerRepeat> repeats = const []})
    : former = FormerLedger(
        accounts: [
          for (final (id, name) in const [
            ('bank', 'Banque'),
            ('cash', 'Poche'),
            ('n1', 'Nora 1'),
            ('n2', 'Nora 2'),
          ])
            FormerAccount(
              id: id,
              name: name,
              currencyCode: 'EUR',
              kind: .current,
            ),
        ],
        categories: const [
          FormerCategory(id: 'food', name: 'Courses'),
          FormerCategory(id: 'nora', name: 'Nora'),
          FormerCategory(id: 'loan', name: 'Loan'),
          FormerCategory(id: 'karim', name: 'Karim', parentId: 'loan'),
          FormerCategory(id: 'bets', name: 'Bets'),
        ],
        rows: rows,
        repeats: repeats,
      );

  final FormerLedger former;
  late final FormerReading reading = readFormer(former, today: _today);

  MovingPlan plan([MovingChoices choices = const .new()]) =>
      Mover(
        former: former,
        reading: reading,
        proposals: proposeCategories(former, reading, known: const []),
        gifts: (given: const ToNothing(), received: const ToNothing()),
      ).plan(
        choices,
        today: _today,
        repeats: proposeRepeats(
          former,
          reading,
          isLoan: (_) => false,
          isHere: (_, _) => false,
        ),
      );
}

/// What is spent, loans and corrections left aside.
Money _spentBy(MovingPlan plan) => Money.sum([
  for (final one in plan.payments)
    if (one.target is! ToLoans && one.target is! ToCorrection)
      if (one.payment.amount.isNegative) -one.payment.amount,
], _eur);

Money _unexplained(MovingPlan plan) => Money.sum([
  for (final one in plan.payments)
    if (one.target is ToCorrection) one.payment.amount,
], _eur);

void main() {
  test('eng_043_v_1', () {
    final plan = _File([
      _row('1', .income, '2000'),
      _row('2', .expense, '45.20'),
      _row('3', .movedOut, '200', pair: 'p'),
      _row('4', .movedIn, '200', on: 'cash', pair: 'p'),
      _row('5', .lowered, '7.50'),
    ]).plan();
    expect(plan.balances['bank'], _euros(174730));
    expect(plan.balances['cash'], _euros(20000));
    expect(_spentBy(plan), _euros(4520));
    expect(_unexplained(plan), _euros(-750));
  });

  test('eng_043_v_2', () {
    final plan = _File([
      _row('1', .movedOut, '100', pair: 'p'),
      _row('2', .movedIn, '98.50', on: 'cash', pair: 'p'),
    ]).plan();
    final move = plan.moves.single;
    expect((move.sent, move.received), (_euros(9850), _euros(9850)));
    final gap = plan.payments.single;
    expect(gap.target, isA<ToCorrection>());
    expect(gap.payment.amount, _euros(-150));
    expect(gap.payment.row.accountId, 'bank');
  });

  test('eng_043_v_3', () {
    final paid = _File([_row('1', .expense, '10', typed: '33.500')])
        .reading
        .payments
        .single;
    expect(paid.amount, _euros(-1000));
    expect(paid.original, Money(-33500, Currency.of('TND')));
  });

  test('eng_043_v_4', () {
    final reading = _File([
      _row('1', .expense, '0'),
      _row('2', .expense, '5', day: '2027-01-11'),
      _row('3', .movedOut, '5', pair: 'p'),
    ]).reading;
    expect(
      {for (final one in reading.leftOut) one.row.id: one.reason},
      {
        '1': LeftOutReason.zero,
        '2': LeftOutReason.toCome,
        '3': LeftOutReason.sideMissing,
      },
    );
    expect(reading.balances.values.every((one) => one.isZero), isTrue);
  });

  test('eng_043_v_5', () {
    final file = _File([
      _row('1', .expense, '100', category: 'karim'),
      _row('2', .income, '60', category: 'karim'),
    ]);
    final plan = file.plan();
    for (final one in plan.payments) {
      expect(one.target, isA<ToLoans>());
      expect(one.person, 'Karim');
    }
    expect(plan.owed, isEmpty);
    expect(file.plan(const .new(stillOwed: {'KARIM'})).owed, {
      'Karim': {'EUR': _euros(4000)},
    });
  });

  test('two spellings of one name are one person', () {
    final plan =
        _File([
          _row('1', .expense, '40', category: 'karim'),
          _row('2', .expense, '5', category: 'nora'),
        ]).plan(
          const .new(
            people: {'karim': 'Ben-Ali', 'nora': 'Ben Ali'},
            rowPeople: {'2': 'Ben Ali'},
            targets: {(categoryId: 'nora', isIncome: false): ToLoans()},
          ),
        );
    expect(
      [for (final one in plan.payments) one.person],
      ['Ben-Ali', 'Ben-Ali'],
    );
  });

  test('eng_043_v_6', () {
    final plan = _File([
      _row('1', .expense, '40', category: 'nora'),
      _row('2', .income, '5', category: 'nora'),
    ]).plan();
    expect([for (final one in plan.payments) one.person], ['Nora', null]);
  });

  test('eng_043_v_7', () {
    final gift = _row('1', .income, '20', category: 'karim', text: 'Naissance');
    final [found] = proposeGifts(
      _File([gift]).reading.payments,
      nameOf: (_) => 'Karim',
    );
    expect((found.payment.row.id, found.isSure), ('1', true));
  });

  test('eng_043_v_8', () {
    final file = _File([
      _row('1', .expense, '12', category: 'food', text: 'pain'),
      _row('2', .expense, '12', category: 'food', text: 'pain'),
    ]);
    final [twice] = proposeDoubles(
      file.former,
      file.reading,
      someone: (_) => null,
    );
    expect(twice.payment.row.id, '2');
    final (all, less) = (file.plan(), file.plan(const .new(takenOut: {'2'})));
    expect(less.balances, all.balances);
    expect(_spentBy(all) - _spentBy(less), _euros(1200));
  });

  test('eng_043_v_9', () {
    final plan = _File(
      const [],
      repeats: const [
        FormerRepeat(
          id: 'b',
          kind: .expense,
          pace: .monthly,
          next: '2026-11-03',
          accountId: 'bank',
          amount: '30',
        ),
      ],
    ).plan(const .new(repeats: {'b'}));
    expect(plan.repeats.single.first, Day(2027, 2, 3));
  });

  test('eng_043_v_10', () {
    WrittenEntry written(String id, int day) =>
        (id: id, key: 'bank -1200', day: Day(2026, 5, day));
    final one = matchWritten([written('here', 5)], [written('there', 6)]);
    expect(one.of, {'here': 'there'});
    final two = matchWritten(
      [written('here', 5)],
      [written('a', 5), written('b', 5)],
    );
    expect(two.of, isEmpty);
    expect(two.several, {'here'});
  });

  test('eng_043_v_11', () {
    final plan = _File([_row('1', .income, '10', on: 'cash')])
        .plan(const .new(realBalances: {'cash': 900}));
    expect(plan.corrections, {'cash': _euros(-100)});
    expect(plan.balances['cash'], _euros(900));
  });

  test('eng_043_v_13', () {
    final file = _File([
      _row('1', .income, '2000'),
      _row('2', .expense, '52.70', category: 'food'),
      _row('3', .movedOut, '200', pair: 'p'),
      _row('4', .movedIn, '200', on: 'cash', pair: 'p'),
    ]);
    final plan = file.plan(const .new(door: .clean, left: {'n1', 'n2'}));
    final held = {'bank': _euros(174730), 'cash': _euros(20000)};
    expect(plan.openings, held);
    expect(plan.balances, held);
    expect(plan.payments, isEmpty);
    expect(plan.moves, isEmpty);
    expect(plan.corrections, isEmpty);
    // What the file holds is known all the same.
    expect(plan.leftPayments.length, 2);
    expect(plan.leftMoves.length, 1);
  });

  test('eng_043_v_15', () {
    final file = _File([
      _row('1', .income, '1000'),
      _row('2', .expense, '300', category: 'bets', text: 'Loto'),
      _row('3', .income, '80', category: 'bets'),
    ]);
    final all = file.plan();
    const out = MovingChoices(
      targets: {
        (categoryId: 'bets', isIncome: false): ToStart(),
        (categoryId: 'bets', isIncome: true): ToStart(),
      },
    );
    final plan = file.plan(out);
    expect(plan.openings['bank'], _euros(-22000));
    expect(plan.balances, all.balances);
    expect([for (final one in plan.payments) one.payment.ref], ['1']);
    expect(_spentBy(plan), _euros(0));
    // One text of it alone.
    final text = file.plan(
      const .new(
        texts: {
          (use: (categoryId: 'bets', isIncome: false), text: 'LOTO'): ToStart(),
        },
      ),
    );
    expect(text.openings['bank'], _euros(-30000));
    expect(text.payments.length, 2);
  });

  test('eng_043_v_16', () {
    final file = _File([
      _row('1', .movedOut, '200', pair: 'p'),
      _row('2', .movedIn, '200', on: 'n1', pair: 'p'),
      _row('3', .expense, '30', on: 'n1', category: 'food'),
    ]);
    final plan = file.plan(const .new(left: {'n1'}));
    expect(plan.openings['bank'], _euros(-20000));
    expect(plan.balances['bank'], _euros(-20000));
    expect(plan.balances.keys, isNot(contains('n1')));
    expect(plan.moves, isEmpty);
    expect(plan.payments, isEmpty);
    expect(file.plan(const .new(left: {'bank'})).openings['n1'], _euros(20000));
  });

  test('eng_043_v_17', () {
    final plan = _File([
      _row('1', .income, '40', on: 'n1'),
      _row('2', .expense, '25', on: 'n2'),
      _row('3', .movedOut, '30', on: 'n1', pair: 'p'),
      _row('4', .movedIn, '30', on: 'n2', pair: 'p'),
    ]).plan(const .new(joined: {'n2': 'n1'}));
    expect(plan.accounts['n2'], 'n1');
    expect(plan.balances['n1'], _euros(1500));
    expect(plan.openings['n1'], _euros(0));
    expect(plan.balances.keys, isNot(contains('n2')));
    expect(plan.moves, isEmpty);
    expect(plan.payments.length, 2);
  });
}
