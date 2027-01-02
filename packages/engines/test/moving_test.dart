import 'dart:convert';
import 'dart:math';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

final _today = Day(2026, 12, 31);

/// The day of an import is that of its file, or later.
final _planned = Day(2027, 1, 10);
final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

/// What the answers hold since there are two ways in.
const _since = {
  'door', 'account_names', 'account_types', 'joined', 'left', 'taken', //
  'left_people', 'repeat_names', 'learns_nothing', 'owed_in_all',
};

var _ids = 0;

FormerRow _row(
  FormerKind? kind,
  String day,
  String amount, {
  String on = 'bank',
  String? category,
  String? pair,
  String text = '',
  String memo = '',
  String? typed,
  String? typedIn,
}) => FormerRow(
  id: 'r${_ids++}',
  kind: kind,
  day: day,
  accountId: on,
  amount: amount,
  categoryId: category,
  pairId: pair,
  text: text,
  memo: memo,
  typed: typed,
  typedCurrencyCode: typedIn,
);

FormerLedger _ledger(
  List<FormerRow> rows, {
  List<(String, String, String?)> categories = const [],
  List<(String, String, String)> more = const [],
}) => FormerLedger(
  accounts: [
    for (final (id, name, code) in [
      ('bank', 'Banque', 'EUR'),
      ('cash', 'Poche', 'EUR'),
      ('tunis', 'Caisse Tunis', 'TND'),
      ('lost', 'Ailleurs', 'XX9'),
      ...more,
    ])
      FormerAccount(id: id, name: name, currencyCode: code, kind: .current),
  ],
  categories: [
    for (final (id, name, parent) in categories)
      FormerCategory(id: id, name: name, parentId: parent),
  ],
  rows: rows,
);

FormerReading _read(FormerLedger ledger) => readFormer(ledger, today: _today);

final List<KnownCategory> _known = [
  for (final group in startingCategories)
    for (final one in group.categories)
      (
        id: one.key,
        name: one.french,
        seedKey: one.key,
        isIncome: group.kind == .income,
      ),
  (id: 'mine', name: 'Jardin', seedKey: null, isIncome: false),
];

/// What is proposed for the one payment of a category.
CategoryProposal _propose(
  String name, {
  String? group,
  bool isIncome = false,
  int times = 1,
  List<(String, String, String)> more = const [],
}) {
  final ledger = _ledger(
    [
      for (var i = 0; i < times; i++)
        _row(isIncome ? .income : .expense, '2026-03-01', '5', category: 'c'),
      // What keeps one payment from being all there is.
      _row(.expense, '2026-03-01', '9000'),
    ],
    categories: [
      ('c', name, group == null ? null : 'g'),
      if (group != null) ('g', group, null),
    ],
    more: more,
  );
  return proposeCategories(
    ledger,
    _read(ledger),
    known: _known,
  ).singleWhere((one) => one.use.categoryId == 'c');
}

void main() {
  test('an account is what its name says, or what the other app says', () {
    expect(
      [
        for (final (name, said) in const [
          ('Cash (drawer)', FormerAccountKind.current),
          ('Espèces (poche)', FormerAccountKind.other),
          ('Our savings', FormerAccountKind.other),
          ('Carte repas', FormerAccountKind.other),
          ('Cashback Bank', FormerAccountKind.current),
          ('Poche', FormerAccountKind.cash),
        ])
          formerAccountKind(name, said).name,
      ],
      ['cash', 'cash', 'savings', 'card', 'current', 'cash'],
    );
  });

  group('reading', () {
    test('an expense is below zero, an income above', () {
      final read = _read(
        _ledger([
          _row(.expense, '2026-01-02', '12.3'),
          _row(.income, '2026-01-03', '1500'),
          _row(.expense, '2026-01-04', '4.25', on: 'tunis'),
        ]),
      );
      expect(
        [for (final one in read.payments) one.amount],
        [Money(-1230, _eur), Money(150000, _eur), Money(-4250, _tnd)],
      );
      expect(read.leftOut, isEmpty);
    });

    test('a correction is neither, and moves the balance', () {
      final read = _read(
        _ledger([
          _row(.raised, '2026-01-02', '10'),
          _row(.lowered, '2026-01-03', '4'),
        ]),
      );
      expect(read.payments.every((one) => one.isCorrection), isTrue);
      expect(read.balances['bank'], Money(600, _eur));
    });

    test('the two sides of a transfer are one', () {
      final read = _read(
        _ledger([
          _row(.movedOut, '2026-01-02', '100', pair: 'p'),
          _row(.movedIn, '2026-01-02', '335', on: 'tunis', pair: 'p'),
        ]),
      );
      final move = read.moves.single;
      expect(move.sent, Money(10000, _eur));
      expect(move.received, Money(335000, _tnd));
      expect(read.balances['bank'], Money(-10000, _eur));
      expect(read.balances['tunis'], Money(335000, _tnd));
    });

    test('an amount typed in another currency is kept beside', () {
      final read = _read(
        _ledger([
          _row(.expense, '2026-01-02', '9.1', typed: '10', typedIn: 'USD'),
          _row(.expense, '2026-01-02', '9.1', typed: '9.1', typedIn: 'EUR'),
        ]),
      );
      expect(
        [for (final one in read.payments) one.original],
        [Money(-1000, Currency.of('USD')), null],
      );
    });

    for (final (what, rows, reason) in [
      ('nothing moved', [_row(.expense, '2026-01-02', '0.0')], 'zero'),
      (
        'it is dated after today',
        [_row(.expense, '2027-01-01', '5')],
        'toCome', //
      ),
      (
        'the transfer goes nowhere',
        [
          _row(.movedOut, '2026-01-02', '5', pair: 'p'),
          _row(.movedIn, '2026-01-02', '5', pair: 'p'),
        ],
        'sameAccount',
      ),
      (
        'the other side is missing',
        [_row(.movedOut, '2026-01-02', '5', pair: 'p')],
        'sideMissing',
      ),
      (
        'the transfer names no other side',
        [_row(.movedIn, '2026-01-02', '5')],
        'sideMissing',
      ),
      ('the kind is not known', [_row(null, '2026-01-02', '5')], 'unknownKind'),
      ('the day is none', [_row(.expense, '2026-02-30', '5')], 'badDay'),
      (
        'the cents have cents',
        [_row(.expense, '2026-01-02', '5.001')],
        'badAmount',
      ),
      ('the amount is none', [_row(.expense, '2026-01-02', 'x')], 'badAmount'),
      (
        'the amount is below zero',
        [_row(.expense, '2026-01-02', '-5')],
        'badAmount',
      ),
      (
        'the amount is beyond any',
        [_row(.expense, '2026-01-02', '1e999999999')],
        'badAmount',
      ),
      (
        'the account has no currency',
        [_row(.expense, '2026-01-02', '5', on: 'lost')],
        'badAccount',
      ),
      (
        'the account is not there',
        [_row(.expense, '2026-01-02', '5', on: 'nowhere')],
        'badAccount',
      ),
    ]) {
      test('left out: $what', () {
        final read = _read(_ledger(rows));
        expect(
          [for (final one in read.leftOut) one.reason.name],
          [for (final _ in rows) reason],
        );
        expect(read.payments, isEmpty);
        expect(read.moves, isEmpty);
      });
    }

    test('half a transfer that is to come takes the other half along', () {
      final read = _read(
        _ledger([
          _row(.movedOut, '2026-12-31', '5', pair: 'p'),
          _row(.movedIn, '2027-01-01', '5', on: 'cash', pair: 'p'),
        ]),
      );
      expect(read.leftOut, hasLength(2));
      expect(read.balances['bank'], Money.zero(_eur));
    });
  });

  group('limits', () {
    test('sides of one currency that differ keep both balances', () {
      for (final (out, into, gap, on) in [
        ('100', '98', -200, 'bank'), ('98', '100', 200, 'cash'), //
      ]) {
        final reading = _read(
          _ledger([
            _row(.movedOut, '2026-01-01', out, pair: 'p'),
            _row(.movedIn, '2026-01-01', into, on: 'cash', pair: 'p'),
          ]),
        );
        expect(reading.moves.single.sent, Money(9800, _eur));
        expect(reading.moves.single.received, Money(9800, _eur));
        final rest = reading.payments.single;
        expect(rest.isCorrection, isTrue);
        expect(rest.amount, Money(gap, _eur));
        expect(rest.row.accountId, on);
        expect(rest.ref, '${rest.row.id}:gap');
        expect(reading.balances['bank'], Money(int.parse(out) * -100, _eur));
        expect(reading.balances['cash'], Money(int.parse(into) * 100, _eur));
      }
    });

    test('what an entry cannot hold is left out', () {
      final reading = _read(
        _ledger(
          [
            _row(.expense, '2026-01-01', '10000000000000'),
            _row(.expense, '2026-01-01', '10000000000000.01'),
            _row(.expense, '2026-01-01', '1', on: 'gold'),
          ],
          more: [('gold', 'Or', 'XAU')],
        ),
      );
      expect(reading.payments, hasLength(1));
      expect(
        [for (final one in reading.leftOut) one.reason],
        [LeftOutReason.tooLarge, LeftOutReason.badAccount],
      );
    });

    test('sums that do not fit refuse the file', () {
      List<FormerRow> rows(int count) => [
        for (var i = 0; i < count; i++)
          _row(.expense, '2026-01-01', '10000000000000'),
      ];
      expect(_read(_ledger(rows(1000))).payments, hasLength(1000));
      expect(() => _read(_ledger(rows(1001))), throwsA(isA<FormerTooLarge>()));
    });
  });

  group('repeats', () {
    RepeatProposal repeat({
      FormerKind? kind = .expense,
      FormerPace? pace = .monthly,
      String next = '2027-01-05',
      String on = 'bank',
      String? to,
      String amount = '9.99',
      bool isLoan = false,
      bool isHere = false,
    }) {
      final ledger = FormerLedger(
        accounts: _ledger(const []).accounts,
        categories: const [],
        rows: const [],
        repeats: [
          FormerRepeat(
            id: 'p',
            kind: kind,
            pace: pace,
            next: next,
            accountId: on,
            toAccountId: to,
            amount: amount,
          ),
        ],
      );
      return proposeRepeats(
        ledger,
        _read(ledger),
        isLoan: (_) => isLoan,
        isHere: (_, _) => isHere,
      ).single;
    }

    test('one that can be made', () {
      final one = repeat();
      expect(one.fault, isNull);
      expect(one.amount, Money(999, _eur));
      expect(one.next, Day(2027, 1, 5));
      expect(one.isHere, isFalse);
      expect(repeat(isHere: true).isHere, isTrue);
      expect(repeat(kind: .movedOut, to: 'cash').fault, isNull);
      expect(repeat(kind: .income).fault, isNull);
    });

    test('one that cannot says why', () {
      expect(repeat(kind: null).fault, RepeatFault.unknownKind);
      expect(repeat(kind: .raised).fault, RepeatFault.unknownKind);
      expect(repeat(pace: null).fault, RepeatFault.unknownPace);
      expect(repeat(next: 'soon').fault, RepeatFault.badDay);
      expect(repeat(amount: '0').fault, RepeatFault.badAmount);
      expect(repeat(amount: '-1').fault, RepeatFault.badAmount);
      expect(repeat(on: 'lost').fault, RepeatFault.badAccount);
      expect(repeat(kind: .movedOut).fault, RepeatFault.badAccount);
      expect(
        repeat(kind: .movedOut, to: 'bank').fault, //
        RepeatFault.badAccount,
      );
      expect(repeat(isLoan: true).fault, RepeatFault.loan);
      expect(repeat(pace: null, isHere: true).isHere, isFalse);
    });
  });

  group('categories', () {
    for (final (name, group, key, origin, isToLookAt) in [
      ('Courses', null, 'food.groceries', 'same', false),
      ('Lunch', 'Food', 'food.restaurants', 'name', false),
      ('Food', null, 'food.groceries', 'general', true),
      ('Beverages/Water', 'Food', 'food.coffee', 'word', false),
      (
        'Vidange/berline', 'Transportation', 'transport.car_upkeep', 'word', //
        false,
      ),
      ('Steg', 'Bills', 'housing.energy', 'starter', false),
      ('With friends', 'Food', 'food.groceries', 'parent', true),
      // Its own group says another thing.
      ('Baby', 'Health', 'family.childcare', 'name', true),
      (
        'Assurance habitation studio', 'Bills', 'housing.home_insurance', //
        'word', false,
      ),
    ]) {
      test('${group ?? ''} > $name', () {
        final found = _propose(name, group: group);
        expect(found.target, ToCategory(key));
        expect(found.origin.name, origin);
        expect(found.isToLookAt, isToLookAt);
      });
    }

    test('one that is here under the same name is that one', () {
      expect(_propose('JARDIN').target, const ToCategory('mine'));
    });

    test('a category that is not here any more is not proposed', () {
      final ledger = _ledger(
        [_row(.expense, '2026-03-01', '5', category: 'c')],
        categories: [('c', 'Fuel', null)],
      );
      final found = proposeCategories(
        ledger,
        _read(ledger),
        known: const [],
      ).single;
      expect(found.target, isNot(isA<ToCategory>()));
    });

    test('one that is used enough stays, one that is not goes', () {
      expect(
        _propose('Poterie', times: 10).target, //
        const ToNewCategory('Poterie'),
      );
      expect(_propose('Poterie', times: 9).target, isA<ToNothing>());
    });

    test('a share of the money is one of its own currency', () {
      final ledger = _ledger(
        [
          _row(.expense, '2026-03-01', '20', category: 'c', on: 'tunis'),
          _row(.expense, '2026-03-01', '900', on: 'tunis'),
          _row(.expense, '2026-03-01', '90000'),
        ],
        categories: [('c', 'Poterie', null)],
      );
      final found = proposeCategories(ledger, _read(ledger), known: _known);
      expect(
        found.singleWhere((one) => one.use.categoryId == 'c').target,
        const ToNewCategory('Poterie'),
      );
    });

    test('a rent below a wedding is the wedding', () {
      final found = _propose('Rent', group: 'Mariage', times: 12);
      expect(found.target, const ToNewCategory('Mariage'));
    });

    test('a blank name says nothing', () {
      final found = _propose('Unknown', times: 40);
      expect(found.target, isA<ToNothing>());
      expect(found.isToLookAt, isTrue);
    });

    test('what comes in and what goes out are two', () {
      expect(_propose('Gift').target, const ToCategory('family.gifts'));
      expect(
        _propose('Gift', isIncome: true).target,
        const ToCategory('income.other_income'),
      );
    });

    test('a group of loans is loans', () {
      expect(_propose('Karim', group: 'Loan').target, isA<ToLoans>());
      expect(_propose('Prêts').target, isA<ToLoans>());
    });

    test('a name that two accounts hold is somebody', () {
      const accounts = [
        ('a', 'Livret Nora', 'EUR'),
        ('b', 'Nora - courant', 'EUR'),
      ];
      expect(_propose('Nora', more: accounts).target, const ToSomeone('Nora'));
      expect(
        _propose('Nora', more: accounts.sublist(1)).target,
        isA<ToNothing>(),
      );
      // A bank is nobody.
      expect(
        _propose(
          'Bank',
          more: [('a', 'Bank 1', 'EUR'), ('b', 'Bank 2', 'EUR')],
        ).target,
        const ToCategory('money.bank_fees'),
      );
    });

    test('a text says what was bought for somebody', () {
      const accounts = [
        ('a', 'Livret Nora', 'EUR'),
        ('b', 'Nora - courant', 'EUR'),
      ];
      FormerRow row(String text, String category) =>
          _row(.expense, '2026-03-01', '5', category: category, text: text);
      final ledger = _ledger(
        [
          row('Tailleur', 'nora'),
          row('todo courses', 'nora'),
          row('a dress for the school of her niece', 'nora'),
          row('Nora', 'nora'),
          row('Essence', 'unknown'),
          // Its category says it already.
          row('Essence', 'food'),
        ],
        categories: [
          ('nora', 'Nora', null),
          ('unknown', 'Unknown', null),
          ('food', 'Food', null),
        ],
        more: accounts,
      );
      final reading = _read(ledger);
      expect(
        proposeTexts(
          ledger,
          reading,
          known: _known,
          proposals: proposeCategories(ledger, reading, known: _known),
        ),
        {
          (use: (categoryId: 'nora', isIncome: false), text: 'TAILLEUR'):
              const ToCategory('personal.clothes'),
          (use: (categoryId: 'unknown', isIncome: false), text: 'ESSENCE'):
              const ToCategory('transport.fuel'),
        },
      );
    });

    test('a correction counts for no category', () {
      final ledger = _ledger(
        [_row(.lowered, '2026-03-01', '5', category: 'c')],
        categories: [('c', 'Food', null)],
      );
      expect(proposeCategories(ledger, _read(ledger), known: _known), isEmpty);
    });
  });

  group('people', () {
    const categories = [
      ('l', 'Loan', null),
      ('k1', 'Karim (voisin)', 'l'),
      ('k2', 'karim', 'l'),
      ('s1', 'Salma Ayari', 'l'),
      ('s2', 'Selma Ayari', 'l'),
      ('a1', 'Ines', 'l'),
      ('a2', 'Ines B', 'l'),
    ];

    test('one line for each, with both ways', () {
      final ledger = _ledger([
        _row(.expense, '2026-01-01', '50', category: 'k1'),
        _row(.income, '2026-02-01', '20', category: 'k2'),
        _row(.income, '2026-02-01', '9', category: 's1'),
        _row(.expense, '2026-02-01', '9', category: 's2'),
        _row(.expense, '2026-02-01', '7', category: 'l'),
        _row(.expense, '2026-02-01', '7', category: 'a1'),
        _row(.expense, '2026-02-01', '7', category: 'a2'),
      ], categories: categories);
      final found = proposePeople(
        ledger,
        _read(ledger).payments,
        isOfPerson: (_) => true,
      );
      final karim = found.people.singleWhere((one) => one.name == 'Karim');
      expect(karim.categoryIds, {'k1', 'k2'});
      expect(karim.given['EUR'], Money(5000, _eur));
      expect(karim.taken['EUR'], Money(2000, _eur));
      expect(found.alike, hasLength(1));
      expect(found.alike.single.$1, 'Salma Ayari');
      expect(found.alike.single.$2, 'Selma Ayari');
      expect(found.unnamed, hasLength(1));
    });

    test('nobody is called by a blank name, or by what was bought', () {
      final ledger = _ledger(
        [
          _row(.expense, '2026-01-01', '5', category: 'b'),
          _row(.expense, '2026-01-01', '5', category: 'f'),
        ],
        categories: [
          ('l', 'Loan', null),
          ('b', '  ', 'l'),
          ('f', 'Food', null),
        ],
      );
      final found = proposePeople(
        ledger,
        _read(ledger).payments,
        isOfPerson: (one) => one.row.categoryId != 'f',
      );
      expect(found.people, isEmpty);
      expect(found.unnamed, hasLength(2));
    });
  });

  group('gifts', () {
    List<GiftProposal> gifts(List<FormerRow> rows) => proposeGifts(
      _read(_ledger(rows)).payments,
      nameOf: (one) => one.row.categoryId,
    );

    test('by what is written beside, both ways', () {
      final found = gifts([
        _row(.income, '2026-01-01', '50', category: 'a', text: 'Naissance'),
        _row(.expense, '2026-01-01', '50', category: 'b', memo: '3ers Sami'),
        _row(.income, '2026-01-01', '50', category: 'c', text: 'Loyer'),
      ]);
      expect([for (final one in found) one.isSure], [true, true]);
    });

    test('maybe, where five people gave within two months', () {
      List<FormerRow> from(List<String> names) => [
        for (final name in names)
          _row(.income, '2026-01-01', '50', category: name),
      ];
      expect(gifts(from(['a', 'b', 'c', 'd'])), isEmpty);
      final found = gifts(from(['a', 'b', 'c', 'd', 'e']));
      expect([for (final one in found) one.isSure], List.filled(5, false));
      expect(
        gifts([
          ...from(['a', 'b', 'c', 'd']),
          _row(.income, '2026-04-01', '50', category: 'e'),
        ]),
        isEmpty,
      );
    });

    test('not from one who had been lent to', () {
      final found = gifts([
        _row(.expense, '2025-11-01', '50', category: 'a'),
        for (final name in ['a', 'b', 'c', 'd', 'e', 'f'])
          _row(.income, '2026-01-01', '50', category: name),
      ]);
      expect(
        [for (final one in found) one.payment.row.categoryId],
        ['b', 'c', 'd', 'e', 'f'],
      );
    });

    test('a list as long as a file can be is read at once', () {
      final clock = Stopwatch()..start();
      final found = gifts([
        for (var at = 0; at < 60000; at++)
          _row(.income, '2026-01-01', '50', category: 'a${at % 3}'),
      ]);
      expect(found, isEmpty);
      expect(clock.elapsed, lessThan(const Duration(seconds: 5)));
    });

    test('not one that says another thing', () {
      final found = gifts([
        _row(.income, '2026-01-01', '50', category: 'a', text: 'Frigo'),
        for (final name in ['b', 'c', 'd', 'e', 'f'])
          _row(.income, '2026-01-01', '50', category: name),
      ]);
      expect(found, hasLength(5));
    });
  });

  group('events', () {
    List<EventProposal> events(String name, List<String> days) {
      final ledger = _ledger(
        [for (final day in days) _row(.expense, day, '5', category: 'c')],
        categories: [('g', name, null), ('c', 'Repas', 'g')],
      );
      return proposeEvents(ledger, _read(ledger));
    }

    test('a wedding is one, however long it is paid', () {
      final found = events('Mariage', [
        '2025-01-01',
        '2025-06-01',
        '2025-12-01',
      ]);
      expect(found.single.name, 'Mariage');
      expect(found.single.kind, EventKind.party);
      expect(found.single.first, Day(2025, 1, 1));
      expect(found.single.last, Day(2025, 12, 1));
      expect(found.single.isSure, isTrue);
    });

    test('trips are as many as there were', () {
      final found = events('Voyages / Voyage', [
        '2024-02-01', '2024-03-17', //
        '2024-05-02',
        '2025-07-01', '2025-07-02', '2025-07-03', //
      ]);
      expect(
        [for (final one in found) one.name],
        [
          'Voyages / Voyage 2024',
          'Voyages / Voyage 2024 (2)',
          'Voyages / Voyage 2025',
        ],
      );
      expect([for (final one in found) one.isSure], [false, false, true]);
    });

    test('a category that says none has none', () {
      expect(events('Food', ['2025-01-01']), isEmpty);
    });
  });

  group('doubles', () {
    test('the second of two that say the same', () {
      final rows = [
        for (var i = 0; i < 2; i++)
          _row(.expense, '2026-01-01', '11.99', category: 'c', text: 'Ligne'),
        _row(.expense, '2026-01-01', '11.99', category: 'c', text: 'Autre'),
      ];
      final ledger = _ledger(rows);
      final found = proposeDoubles(ledger, _read(ledger), someone: (_) => null);
      expect(found.single.payment.row, same(rows[1]));
      expect(found.single.reason, DoubleReason.same);
    });

    test('a correction is in no spending: it is no double', () {
      final ledger = _ledger([
        for (var i = 0; i < 2; i++) _row(.lowered, '2026-01-01', '7'),
      ]);
      expect(
        proposeDoubles(ledger, _read(ledger), someone: (_) => null),
        isEmpty,
      );
    });

    test('are looked for at once among thousands', () {
      final ledger = _ledger(
        [
          for (var i = 0; i < 12000; i++) ...[
            _row(.expense, '2026-01-01', '${i + 6001}', category: 'c'),
            _row(.movedOut, '2026-01-02', '${i + 1}', on: 'cash', pair: 'p$i'),
            _row(.movedIn, '2026-01-02', '${i + 1}', on: 'n', pair: 'p$i'),
          ],
        ],
        more: [('n', 'Livret Nora', 'EUR')],
      );
      final reading = _read(ledger);
      final clock = Stopwatch()..start();
      final found = proposeDoubles(ledger, reading, someone: (_) => 'Nora');
      expect(found, hasLength(6000));
      expect(clock.elapsed, lessThan(const Duration(seconds: 1)));
    });

    test('money given that also arrived on their account', () {
      List<DoubleProposal> found(String day, String amount, String on) {
        final ledger = _ledger(
          [
            _row(.expense, '2026-01-01', '80', category: 'c'),
            _row(.movedOut, day, amount, on: 'cash', pair: 'p'),
            _row(.movedIn, day, amount, on: on, pair: 'p'),
          ],
          more: [('n', 'Livret Nora', 'EUR')],
        );
        return proposeDoubles(ledger, _read(ledger), someone: (_) => 'Nora');
      }

      expect(
        found('2026-01-04', '80', 'n').single.reason, //
        DoubleReason.alsoMoved,
      );
      expect(found('2026-01-05', '80', 'n'), isEmpty);
      expect(found('2026-01-04', '81', 'n'), isEmpty);
      expect(found('2026-01-04', '80', 'bank'), isEmpty);
    });

    test('each finds its own, whatever the order of the file', () {
      final late = _row(.expense, '2026-01-05', '80', category: 'c');
      final early = _row(.expense, '2026-01-01', '80', category: 'c');
      final ledger = _ledger(
        [
          late,
          early,
          for (final (pair, day) in const [
            ('p', '2026-01-04'),
            ('q', '2026-01-08'),
          ]) ...[
            _row(.movedOut, day, '80', on: 'cash', pair: pair),
            _row(.movedIn, day, '80', on: 'n', pair: pair),
          ],
        ],
        more: [('n', 'Livret Nora', 'EUR')],
      );
      final found = proposeDoubles(
        ledger,
        _read(ledger),
        someone: (_) => 'Nora',
      );
      expect([for (final one in found) one.payment.row], [late, early]);
    });
  });

  group('choices', () {
    test('come back as they were written', () {
      final choices = MovingChoices(
        accounts: const {'bank': 'ours'},
        targets: const {
          (categoryId: 'a', isIncome: false): ToCategory('food'),
          (categoryId: 'b', isIncome: true): ToNewCategory('Ventes'),
          (categoryId: 'c', isIncome: false): ToLoans(),
          (categoryId: 'd', isIncome: false): ToNothing(),
          (categoryId: 'e', isIncome: false): ToStart(),
          (categoryId: null, isIncome: false): ToCorrection(),
        },
        texts: const {
          (use: (categoryId: 'a', isIncome: false), text: 'PAIN'): //
          ToSomeone(
            'Nora',
          ),
        },
        people: const {'k1': 'Karim'},
        rowPeople: const {'r1': 'Ines'},
        stillOwed: const {'KARIM'},
        gifts: const {'r2'},
        events: [
          (
            name: 'Noces',
            kind: .party,
            first: Day(2025, 1, 1),
            last: Day(2025, 2, 1),
            rowIds: const {'r3'},
          ),
        ],
        takenOut: const {'r4'},
        repeats: const {'p1'},
        realBalances: const {'bank': -120},
        habitsSince: Day(2025, 3, 1),
        door: .history,
        accountNames: const {'cash': 'Poche'},
        accountTypes: const {'cash': .wallet},
        joined: const {'old': 'bank'},
        left: const {'n1'},
        taken: const {'n2'},
        leftPeople: const {'INES'},
        repeatNames: const {'p1': 'Loyer'},
        learnsNothing: true,
        owedInAll: const {
          'KARIM': {'EUR': -5000},
        },
      );
      final text = jsonEncode(choices.toJson());
      final back = MovingChoices.of(jsonDecode(text));
      expect(jsonEncode(back.toJson()), text);
      expect(back.targets, choices.targets);
      expect(back.texts, choices.texts);
      expect(back.events.single.rowIds, {'r3'});
      expect(back.habitsSince, Day(2025, 3, 1));
      expect(back.door, MovingDoor.history);
      expect(back.accountTypes, choices.accountTypes);
      expect(back.owedInAll, choices.owedInAll);
      final none = jsonEncode(const MovingChoices().toJson());
      expect(
        jsonEncode(MovingChoices.of(jsonDecode(none)).toJson()),
        none, //
      );
    });

    test('what the version before wrote is read', () {
      final former = const MovingChoices(left: {'bank'}).toJson()
        ..removeWhere((key, _) => _since.contains(key));
      final read = MovingChoices.of(jsonDecode(jsonEncode(former)));
      expect(read.door, isNull);
      expect(read.left, isEmpty);
      expect(read.learnsNothing, isFalse);
    });

    test('anything else is refused', () {
      final right = const MovingChoices().toJson();
      for (final wrong in <Object?>[
        null,
        'text',
        const <String, Object?>{},
        {...right, 'gifts': 3},
        {
          ...right,
          'gifts': [3], //
        },
        {
          ...right,
          'targets': [
            {'category': 'a', 'income': false, 'to': 'elsewhere'}, //
          ],
        },
        {...right, 'habits_since': '2025-02-30'},
        {
          ...right,
          'real_balances': {'bank': '5'}, //
        },
        {
          ...right,
          'real_balances': {'bank': largestAmount + 1}, //
        },
        {
          ...right,
          'accounts': {'bank': 'ours', 'cash': 'ours'}, //
        },
        {...right, 'door': 'window'},
        {
          ...right,
          'joined': {'a': 'b', 'b': 'c'}, //
        },
        {
          ...right,
          'joined': {'a': 'a'}, //
        },
        {
          ...right,
          'account_types': {'a': 'sock'}, //
        },
        {...right, 'learns_nothing': 'yes'},
        {
          ...right,
          'owed_in_all': {
            'A': {'EUR': '5'},
          },
        },
      ]) {
        expect(() => MovingChoices.of(wrong), throwsFormatException);
      }
    });
  });

  group('plan', () {
    final rows = [
      _row(.expense, '2026-01-01', '30', category: 'food', text: 'Pain'),
      _row(.expense, '2026-01-02', '40', category: 'nora'),
      _row(.expense, '2026-01-03', '50', category: 'nora', text: 'Dentiste'),
      _row(.income, '2026-01-04', '5', category: 'nora'),
      _row(.expense, '2026-01-05', '100', category: 'k1', memo: '@todo'),
      _row(.income, '2026-01-06', '60', category: 'k2'),
      _row(.income, '2026-01-07', '20', category: 'k1', text: 'Naissance'),
      _row(.expense, '2026-01-08', '8', category: 'loan'),
      _row(.lowered, '2026-01-09', '3'),
      _row(.movedOut, '2026-01-10', '10', pair: 'p'),
      _row(.movedIn, '2026-01-10', '10', on: 'cash', pair: 'p'),
    ];
    final ledger = _ledger(
      rows,
      categories: [
        ('eat', 'Food', null),
        ('food', 'Snacks', 'eat'),
        ('nora', 'Nora', null),
        ('loan', 'Loan', null),
        ('k1', 'Karim', 'loan'),
        ('k2', 'Karim bis', 'loan'),
      ],
      more: [('n1', 'Nora 1', 'EUR'), ('n2', 'Nora 2', 'EUR')],
    );
    final reading = _read(ledger);
    final mover = Mover(
      former: ledger,
      reading: reading,
      proposals: proposeCategories(ledger, reading, known: _known),
      gifts: (
        given: const ToCategory('family.gifts'),
        received: const ToCategory('income.other_income'),
      ),
    );
    MovingPayment made(int at, [MovingChoices choices = const .new()]) => mover
        .plan(choices, today: _planned)
        .payments
        .singleWhere((one) => one.payment.row == rows[at]);

    test('what nobody touched is as proposed, with its old name', () {
      final one = made(0);
      expect(one.target, const ToCategory('food.groceries'));
      expect(one.formerCategory, 'Food › Snacks');
      expect(one.person, isNull);
      expect(made(1).formerCategory, 'Nora');
      expect(made(8).formerCategory, isNull);
      expect(made(8).target, isA<ToCorrection>());
    });

    test('money given to somebody is for them, never what came in', () {
      expect(made(1).target, const ToSomeone('Nora'));
      expect(made(1).person, 'Nora');
      expect(made(3).person, isNull);
    });

    test('one text goes elsewhere, and is still for them', () {
      const use = (categoryId: 'nora', isIncome: false);
      const choices = MovingChoices(
        texts: {(use: use, text: 'DENTISTE'): ToCategory('health.doctor')},
      );
      expect(made(2, choices).target, const ToCategory('health.doctor'));
      expect(made(2, choices).person, 'Nora');
      expect(made(1, choices).target, const ToSomeone('Nora'));
      final texts = mover.textsOf(use, choices);
      expect([for (final one in texts) one.key], ['', 'DENTISTE']);
      expect(texts.last.target, const ToCategory('health.doctor'));
      expect(texts.last.totals['EUR'], Money(5000, _eur));
    });

    test('a person is written as among the loans', () {
      // What was paid for them comes first in the file.
      const choices = MovingChoices(
        targets: {(categoryId: 'food', isIncome: false): ToSomeone('karim')},
      );
      expect(made(0, choices).person, 'Karim');
      expect(made(4, choices).person, 'Karim');
    });

    group('who is here since an import before', () {
      final said = MovingChoices(
        stillOwed: {formerKey('Karim')},
        owedInAll: {
          formerKey('Karim bis'): const {'EUR': 100},
        },
      );

      MovingChoices here(
        Map<String, String> names, [
        MovingChoices choices = const .new(),
        Set<String> except = const {},
      ]) {
        final once = mover.withPeopleHere(names, choices, except: except);
        // Read again, nothing moves.
        expect(
          mover.withPeopleHere(names, once, except: except).toJson(),
          once.toJson(),
        );
        return once;
      }

      test('each is told by what is theirs in the file', () {
        expect(
          [for (final row in _read(ledger).payments) mover.whoOf(row, said)],
          [
            null,
            (id: 'for:nora', name: 'Nora'),
            (id: 'for:nora', name: 'Nora'),
            null,
            (id: 'loan:k1', name: 'Karim'),
            (id: 'loan:k2', name: 'Karim bis'),
            (id: 'loan:k1', name: 'Karim'),
            (id: 'row:${rows[7].id}', name: null),
            null,
          ],
        );
        expect(mover.plan(said, today: _planned).people, {
          'for:nora': 'Nora',
          'loan:k1': 'Karim',
          'loan:k2': 'Karim bis',
        });
      });

      test('eng_043_v_24', () {
        final now = here({'loan:k1': 'Karim Ali', 'loan:k2': 'Karim'}, said);
        expect(made(4, now).person, 'Karim Ali');
        expect(made(5, now).person, 'Karim');
        expect(now.stillOwed, {formerKey('Karim Ali')});
        expect(now.owedInAll, {
          formerKey('Karim'): {'EUR': 100},
        });
      });

      test('is one with whom they were made one', () {
        final now = here({'loan:k1': 'Ali', 'loan:k2': 'Ali'}, said);
        expect(made(4, now).person, 'Ali');
        expect(made(5, now).person, 'Ali');
        expect(now.stillOwed, {formerKey('Ali')});
        // Sami was settled, and is so still: here the parts say it.
        expect(now.settledParts, {'loan:k2'});
        // What is owed in all was said of one of the two.
        expect(now.owedInAll, isEmpty);
        // Nor when it was said of the first of them.
        expect(
          here(
            {'loan:k1': 'Karim Ali', 'loan:k2': 'Karim Ali'},
            MovingChoices(
              owedInAll: {
                formerKey('Karim'): const {'EUR': 100},
              },
            ),
          ).owedInAll,
          isEmpty,
        );
      });

      test('stays away when all that are one stay away', () {
        final one = MovingChoices(leftPeople: {formerKey('Karim')});
        expect(
          here({'loan:k1': 'Ali', 'loan:k2': 'Ali'}, one).leftPeople,
          isEmpty,
        );
        expect(here({'loan:k1': 'Ali'}, one).leftPeople, {formerKey('Ali')});
      });

      test('is the one for whom something was paid, in a text too', () {
        final now = here(
          {'for:nora': 'Nora B', 'text:food:PAIN': 'Lina B'},
          const MovingChoices(
            texts: {
              (use: (categoryId: 'food', isIncome: false), text: 'PAIN'):
                  ToSomeone('Lina'),
            },
          ),
        );
        expect(made(0, now).person, 'Lina B');
        expect(made(1, now).person, 'Nora B');
        expect(made(2, now).person, 'Nora B');
      });

      test('is with the loan that named nobody', () {
        final id = 'row:${rows[7].id}';
        expect(made(7, here({id: 'Omar'})).person, 'Omar');
      });

      test('takes along who had the same name', () {
        final now = here(
          {'loan:k1': 'Karim Ali'},
          const MovingChoices(
            targets: {
              (categoryId: 'food', isIncome: false): ToSomeone('karim'),
            },
          ),
        );
        expect(made(0, now).person, 'Karim Ali');
        expect(made(5, now).person, 'Karim bis');
      });

      test('is somebody else when the user says so', () {
        final now = here(
          {'loan:k1': 'Karim Ali', 'for:nora': 'Nora B'},
          const MovingChoices(
            targets: {(categoryId: 'nora', isIncome: false): ToSomeone('Lina')},
          ),
          {'for:nora'},
        );
        expect(made(1, now).person, 'Lina');
        expect(made(4, now).person, 'Karim Ali');
      });
    });

    test('a loan is with a person, and is to check where it says so', () {
      expect(made(4).target, isA<ToLoans>());
      expect(made(4).person, 'Karim');
      expect(made(4).isToReview, isTrue);
      expect(made(0).isToReview, isFalse);
    });

    test('a loan that names nobody stays a loan', () {
      expect(made(7).target, isA<ToLoans>());
      expect(made(7).person, isNull);
      final named = MovingChoices(rowPeople: {rows[7].id: 'Ines'});
      expect(made(7, named).person, 'Ines');
    });

    test('one text that is a loan asks with whom', () {
      const use = (categoryId: 'food', isIncome: false);
      const choices = MovingChoices(
        texts: {(use: use, text: 'PAIN'): ToLoans()},
      );
      expect(made(0, choices).target, isA<ToLoans>());
      expect(made(0, choices).person, isNull);
      final whole = made(0, const MovingChoices(targets: {use: ToLoans()}));
      expect(whole.person, 'Snacks');
    });

    test('a gift leaves the loans', () {
      final choices = MovingChoices(gifts: {rows[6].id, rows[4].id});
      expect(made(6, choices).target, const ToCategory('income.other_income'));
      expect(made(6, choices).person, isNull);
      expect(made(6, choices).isGift, isTrue);
      expect(made(4, choices).target, const ToCategory('family.gifts'));
      expect(made(4, choices).person, 'Karim');
    });

    test('who still owes, by the one name of two', () {
      final plan = mover.plan(
        const .new(people: {'k2': 'Karim'}, stillOwed: {'KARIM'}),
        today: _planned,
      );
      // 100 given, 60 and 20 came back.
      expect(plan.owed, {
        'Karim': {'EUR': Money(2000, _eur)},
      });
      expect(mover.plan(const .new(), today: _planned).owed, isEmpty);
    });

    test('an event holds what was bought, and no loan', () {
      final choices = MovingChoices(
        events: [
          (
            name: 'Noces',
            kind: .party,
            first: Day(2026, 1, 1),
            last: Day(2026, 1, 9),
            rowIds: {rows[0].id, rows[4].id, rows[8].id},
          ),
        ],
      );
      expect(made(0, choices).event, 0);
      expect(made(4, choices).event, isNull);
      expect(made(8, choices).event, isNull);
      expect(made(1, choices).event, isNull);
    });

    test('a double stays in the balance, and is spent no more', () {
      final choices = MovingChoices(takenOut: {rows[0].id});
      expect(made(0, choices).target, isA<ToCorrection>());
      expect(made(0, choices).formerCategory, 'Food › Snacks');
      expect(
        mover.plan(choices, today: _planned).balances, //
        mover.plan(const .new(), today: _planned).balances,
      );
    });

    test('what is owed is in the currency it was lent in', () {
      final lent = _row(
        .expense,
        '2026-01-01',
        '30',
        category: 'k',
        typed: '100',
        typedIn: 'TND',
      );
      final ledger = _ledger(
        [lent],
        categories: [('l', 'Loan', null), ('k', 'Karim', 'l')],
      );
      final reading = _read(ledger);
      final plan = Mover(
        former: ledger,
        reading: reading,
        proposals: proposeCategories(ledger, reading, known: _known),
        gifts: (given: const ToNothing(), received: const ToNothing()),
      ).plan(const .new(stillOwed: {'KARIM'}), today: _planned);
      expect(plan.owed, {
        'Karim': {'TND': Money(100000, _tnd)},
      });
    });

    test('a balance that was counted corrects its account', () {
      final held = mover.plan(const .new(), today: _planned).balances['cash']!;
      expect(held, Money(1000, _eur));
      final plan = mover.plan(
        const .new(realBalances: {'cash': 900, 'gone': 5}),
        today: _planned,
      );
      expect(plan.corrections, {'cash': Money(-100, _eur)});
      expect(plan.balances['cash'], Money(900, _eur));
      final same = mover.plan(
        const .new(realBalances: {'cash': 1000}),
        today: _planned,
      );
      expect(same.corrections, isEmpty);
    });

    test('a person who is removed takes their gifts along', () {
      final choices = MovingChoices(
        leftPeople: const {'KARIM'},
        stillOwed: const {'KARIM', 'KARIM BIS'},
        gifts: {rows[6].id},
      );
      final plan = mover.plan(choices, today: _planned);
      expect(plan.openings['bank'], Money(-10000 + 2000, _eur));
      expect(plan.owed.keys, ['Karim bis']);
      expect(plan.owedBefore, isEmpty);
      expect(plan.balances, mover.plan(const .new(), today: _planned).balances);
    });

    test('what was lent from an account that is removed is still lent', () {
      final plan = mover.plan(
        const .new(left: {'bank'}, stillOwed: {'KARIM'}),
        today: _planned,
      );
      final owed = {
        'Karim': {'EUR': Money(8000, _eur)},
      };
      expect(plan.owed, owed);
      expect(plan.owedBefore, owed);
      expect(plan.openings['cash'], Money(1000, _eur));
    });

    test('a clean start says who owes what, as the user says it', () {
      final plan = mover.plan(
        const .new(
          door: .clean,
          stillOwed: {'KARIM', 'KARIM BIS'},
          owedInAll: {
            'KARIM': {'EUR': 7000, 'TND': -500},
          },
          realBalances: {'bank': 12345},
        ),
        today: _planned,
      );
      expect(plan.owedBefore, {
        'Karim': {'EUR': Money(7000, _eur), 'TND': Money(-500, _tnd)},
        'Karim bis': {'EUR': Money(-6000, _eur)},
      });
      expect(plan.openings['bank'], Money(12345, _eur));
      expect(plan.corrections, isEmpty);
    });

    test('what is here after the file is part of what an account holds', () {
      final later = {'bank': Money(-500, _eur), 'cash': Money(300, _eur)};
      for (final door in MovingDoor.values) {
        final plan = mover
            .plan(
              .new(door: door, realBalances: const {'cash': 900}),
              today: _planned,
            )
            .withLater(later);
        final held = plan.held['bank']! - Money(500, _eur);
        expect(plan.balances['bank'], held);
        expect(plan.balances['cash'], Money(900, _eur));
        expect(plan.corrections, {
          if (door == .history) 'cash': Money(900 - 1000 - 300, _eur),
        });
      }
    });

    test('a door that is clean leaves closed accounts out', () {
      final ledger = FormerLedger(
        accounts: [
          for (final (id, isClosed) in [('bank', false), ('cash', true)])
            FormerAccount(
              id: id,
              name: id,
              currencyCode: 'EUR',
              kind: .current,
              isClosed: isClosed,
            ),
        ],
        categories: const [],
        rows: [
          _row(.income, '2026-01-01', '30'),
          _row(.income, '2026-01-01', '5', on: 'cash'),
        ],
      );
      final reading = _read(ledger);
      Iterable<String> kept(MovingChoices choices) => Mover(
        former: ledger,
        reading: reading,
        proposals: const [],
        gifts: (given: const ToNothing(), received: const ToNothing()),
      ).plan(choices, today: _planned).balances.keys;
      expect(kept(const .new(door: .clean)), ['bank']);
      expect(kept(const .new(door: .clean, taken: {'cash'})), ['bank', 'cash']);
      expect(kept(const .new(door: .history)), ['bank', 'cash']);
      expect(kept(const .new(joined: {'cash': 'bank'}, door: .clean)), [
        'bank',
      ]);
    });

    test('whatever is removed or made one, each account holds the same', () {
      final random = Random(43);
      const accounts = ['bank', 'cash', 'n1', 'n2', 'tunis'];
      for (var turn = 0; turn < 300; turn++) {
        bool some() => random.nextInt(3) == 0;
        final all = <FormerRow>[];
        for (var i = 0; i < 30; i++) {
          final on = accounts[random.nextInt(5)];
          final amount = '${1 + random.nextInt(90)}';
          const day = '2026-03-04';
          if (some()) {
            final pair = 'p$turn-$i';
            all
              ..add(_row(.movedOut, day, amount, on: on, pair: pair))
              ..add(
                _row(
                  .movedIn,
                  day,
                  some() ? '7' : amount,
                  on: accounts[random.nextInt(5)],
                  pair: pair,
                ),
              );
            continue;
          }
          final kinds = [
            FormerKind.expense,
            FormerKind.income,
            FormerKind.lowered,
          ];
          const categories = ['food', 'nora', 'k1', 'k2', null];
          all.add(
            _row(
              kinds[random.nextInt(3)],
              day,
              amount,
              on: on,
              category: categories[random.nextInt(5)],
              text: some() ? 'x' : '',
            ),
          );
        }
        final file = FormerLedger(
          accounts: ledger.accounts,
          categories: ledger.categories,
          rows: all,
        );
        final read = _read(file);
        final choices = MovingChoices(
          door: some() ? .clean : .history,
          joined: {if (some()) 'n2': 'n1', if (some()) 'tunis': 'bank'},
          left: {if (some()) 'n1', if (some()) 'cash'},
          leftPeople: {if (some()) 'KARIM'},
          stillOwed: {if (some()) 'KARIM BIS'},
          gifts: {if (some()) all.last.id},
          takenOut: {if (some()) all.first.id},
          targets: {
            if (some()) (categoryId: 'food', isIncome: false): const ToStart(),
            if (some()) (categoryId: 'nora', isIncome: true): const ToStart(),
          },
          texts: {
            if (some())
              (use: (categoryId: 'food', isIncome: true), text: 'X'): //
                  const ToStart(),
          },
          realBalances: {if (some()) 'bank': 123},
        );
        final plan = Mover(
          former: file,
          reading: read,
          proposals: proposeCategories(file, read, known: _known),
          gifts: (given: const ToNothing(), received: const ToNothing()),
        ).plan(choices, today: _planned);
        final sums = plan.openings;
        void add(String account, Money amount) {
          final root = plan.accounts[account]!;
          sums[root] = sums[root]! + amount;
        }

        for (final one in plan.payments) {
          add(one.payment.row.accountId, one.payment.amount);
        }
        for (final one in plan.moves) {
          add(one.out.accountId, -one.sent);
          add(one.into.accountId, one.received);
        }
        for (final MapEntry(:key, :value) in plan.corrections.entries) {
          add(key, value);
        }
        expect(sums, plan.balances, reason: 'turn $turn');
        // And what it holds is what the file says, all of it together.
        final said = read.balances;
        for (final MapEntry(:key, :value) in plan.held.entries) {
          final whole = Money.sum([
            for (final MapEntry(key: from, value: to) in plan.accounts.entries)
              if (to == key) said[from]!,
          ], value.currency);
          expect(value, whole);
        }
        expect(plan.accounts['tunis'], 'tunis');
        expect(
          plan.payments.length + plan.leftPayments.length,
          read.payments.length,
        );
        expect(plan.moves.length + plan.leftMoves.length, read.moves.length);
      }
    });
  });

  group('repeats of a plan', () {
    MovingRepeat? made(
      FormerPace pace,
      String next, {
      bool isAsked = true,
      Set<String> left = const {},
    }) {
      final ledger = FormerLedger(
        accounts: _ledger(const []).accounts,
        categories: [const .new(id: 'food', name: 'Courses')],
        rows: const [],
        repeats: [
          .new(
            id: 'x',
            kind: .expense,
            pace: pace,
            next: next,
            accountId: 'bank',
            amount: '9.99',
            categoryId: 'food',
            text: 'Panier',
          ),
        ],
      );
      final reading = _read(ledger);
      return Mover(
            former: ledger,
            reading: reading,
            proposals: proposeCategories(ledger, reading, known: _known),
            gifts: (given: const ToNothing(), received: const ToNothing()),
          )
          .plan(
            MovingChoices(repeats: {if (isAsked) 'x'}, left: left),
            today: _planned,
            repeats: proposeRepeats(
              ledger,
              reading,
              isLoan: (_) => false,
              isHere: (_, _) => false,
            ),
          )
          .repeats
          .singleOrNull;
    }

    test('one that was ticked, and no other', () {
      final one = made(.monthly, '2027-01-15')!;
      expect(one.amount, Money(999, _eur));
      expect(one.target, isNotNull);
      expect(made(.monthly, '2027-01-15', isAsked: false), isNull);
      // Nothing comes back on an account that is removed.
      expect(made(.monthly, '2027-01-15', left: {'bank'}), isNull);
      expect(made(.monthly, '2027-01-15', left: {'cash'}), isNotNull);
    });

    test('its first date is never before the import', () {
      Day? first(FormerPace pace, String next) => made(pace, next)?.first;
      expect(first(.monthly, '2027-01-15'), Day(2027, 1, 15));
      expect(first(.monthly, '2027-01-10'), Day(2027, 1, 10));
      expect(first(.monthly, '2027-01-09'), Day(2027, 2, 9));
      expect(first(.monthly, '2026-08-31'), Day(2027, 1, 31));
      expect(first(.weekly, '2027-01-01'), Day(2027, 1, 15));
      expect(first(.everyFourWeeks, '2027-01-01'), Day(2027, 1, 29));
      expect(first(.everySixMonths, '2026-12-03'), Day(2027, 6, 3));
      expect(first(.yearly, '2026-02-20'), Day(2027, 2, 20));
    });

    test('each pace says when it comes back', () {
      final day = Day(2027, 1, 15);
      expect(
        [for (final one in FormerPace.values) formerRecurrence(one, day).rule],
        [
          'FREQ=WEEKLY;BYDAY=FR',
          'FREQ=WEEKLY;INTERVAL=4;BYDAY=FR',
          'FREQ=MONTHLY;BYMONTHDAY=15',
          'FREQ=MONTHLY;INTERVAL=6;BYMONTHDAY=15',
          'FREQ=YEARLY;BYMONTH=1;BYMONTHDAY=15',
        ],
      );
    });
  });

  group('matches', () {
    WrittenEntry at(String id, int day, [String key = 'a']) =>
        (id: id, key: key, day: Day(2026, 3, day));

    test('the same money on the same day, before the day beside it', () {
      final found = matchWritten(
        [at('o1', 2)],
        [at('t1', 1), at('t2', 2), at('t3', 3), at('t4', 2, 'b')],
      );
      expect(found.of, {'o1': 't2'});
      expect(found.several, isEmpty);
    });

    test('one day apart, never two', () {
      expect(matchWritten([at('o1', 2)], [at('t1', 3)]).of, {'o1': 't1'});
      expect(matchWritten([at('o1', 2)], [at('t1', 1)]).of, {'o1': 't1'});
      final far = matchWritten([at('o1', 2)], [at('t1', 4)]);
      expect(far.of, isEmpty);
      expect(far.several, isEmpty);
    });

    test('as many here as there are paired in order', () {
      expect(
        matchWritten([at('o1', 2), at('o2', 2)], [at('t1', 2), at('t2', 2)]).of,
        {'o1': 't1', 'o2': 't2'},
      );
      // A run of days, each written a day late.
      expect(
        matchWritten([at('o1', 2), at('o2', 3)], [at('t1', 3), at('t2', 4)]).of,
        // The one of the same day goes first, then nothing is beside the other.
        {'o2': 't1'},
      );
    });

    test('one that could be two is a question', () {
      final found = matchWritten(
        [at('o1', 2), at('o9', 20)],
        [at('t1', 2), at('t2', 2)],
      );
      expect(found.of, isEmpty);
      expect(found.several, {'o1'});
      final beside = matchWritten([at('o1', 2)], [at('t1', 1), at('t2', 3)]);
      expect(beside.several, {'o1'});
    });

    test('nothing is given twice', () {
      final found = matchWritten([at('o1', 2), at('o2', 3)], [at('t1', 2)]);
      expect(found.of, {'o1': 't1'});
      expect(found.several, isEmpty);
    });
  });

  group('habits', () {
    Day? habits(String months) => proposeHabits(
      _read(
        _ledger([
          for (final (at, code) in months.split('').indexed)
            for (var i = 0; i < 3; i++)
              _row(
                .expense,
                '${const Month(2025, 1).plus(at).first}',
                '5',
                on: code == 'E' ? 'bank' : 'tunis',
              ),
        ]),
      ),
    );

    test('from the month most is paid in the other currency', () {
      expect(habits('TTTTEEEE'), Day(2025, 5, 1));
      // Holidays there change nothing.
      expect(habits('TTTTEETEEE'), Day(2025, 5, 1));
    });

    test('none for a life in one currency, or for a moment', () {
      expect(habits('EEEEEEEE'), isNull);
      expect(habits('EEEETEEE'), isNull);
      expect(habits('TTEEEEE'), isNull);
      expect(habits(''), isNull);
    });
  });
}
