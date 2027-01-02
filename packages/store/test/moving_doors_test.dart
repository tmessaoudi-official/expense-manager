import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/src/repositories/categoriser.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';
import 'whole.dart';

final Currency _eur = Currency.of('EUR');
Money _euros(int minor) => Money(minor, _eur);

var _rowIds = 0;

FormerRow _row(
  FormerKind kind,
  String day,
  String amount, {
  String on = 'bank',
  String? category,
  String? pair,
  String text = '',
}) => FormerRow(
  id: 'r${++_rowIds}',
  kind: kind,
  day: day,
  accountId: on,
  amount: amount,
  categoryId: category,
  pairId: pair,
  text: text,
);

List<FormerRow> _moved(String day, String amount, String from, String to) => [
  _row(.movedOut, day, amount, on: from, pair: 'm$_rowIds'),
  _row(.movedIn, day, amount, on: to, pair: 'm${_rowIds - 1}'),
];

FormerLedger _former(
  List<FormerRow> rows, {
  List<FormerRepeat> repeats = const [],
}) => FormerLedger(
  accounts: const [
    FormerAccount(
      id: 'bank',
      name: 'Compte',
      currencyCode: 'EUR',
      kind: .current,
    ),
    FormerAccount(id: 'cash', name: 'Poche', currencyCode: 'EUR', kind: .cash),
    FormerAccount(
      id: 'old',
      name: 'Livret',
      currencyCode: 'EUR',
      kind: .savings,
      isClosed: true,
    ),
  ],
  categories: const [
    FormerCategory(id: 'food', name: 'Courses'),
    FormerCategory(id: 'bets', name: 'Paris'),
    FormerCategory(id: 'pay', name: 'Salaire'),
    FormerCategory(id: 'karim', name: 'Karim'),
    FormerCategory(id: 'sami', name: 'Sami'),
  ],
  rows: rows,
  repeats: repeats,
);

late StoreDatabase _db;
late Store _store;
late String _groceries;
late String _salary;
var _minute = 0;
Day _day = today;
Change _change() => changeAt(++_minute, on: _day);

const _words = MovingWords(
  language: 'fr',
  somebody: "Quelqu'un",
  countryOf: _countryOf,
);
String _countryOf(Currency currency) => 'FR';

/// What the user says: each account is made, unless [accounts] says otherwise.
MovingChoices _said({
  MovingDoor door = .history,
  Map<String, String> accounts = const {},
  Map<FormerUse, MovingTarget> targets = const {},
  Map<String, int> realBalances = const {},
  Set<String> stillOwed = const {},
  Set<String> settledParts = const {},
  Map<String, Map<String, int>> owedInAll = const {},
  Map<String, String> joined = const {},
  Map<String, String> accountNames = const {},
  Map<String, AccountType> accountTypes = const {},
  Set<String> left = const {},
  Set<String> taken = const {},
  Set<String> leftPeople = const {},
  Set<String> repeats = const {},
  Map<String, String> repeatNames = const {},
  Map<String, String> people = const {},
  bool learnsNothing = false,
}) => MovingChoices(
  door: door,
  accounts: accounts,
  targets: {
    (categoryId: 'food', isIncome: false): ToCategory(_groceries),
    (categoryId: 'bets', isIncome: false): ToCategory(_groceries),
    (categoryId: 'bets', isIncome: true): ToCategory(_salary),
    (categoryId: 'pay', isIncome: true): ToCategory(_salary),
    for (final id in ['karim', 'sami'])
      for (final isIncome in [true, false])
        (categoryId: id, isIncome: isIncome): const ToLoans(),
    ...targets,
  },
  people: {'karim': 'Karim', 'sami': 'Sami', ...people},
  realBalances: realBalances,
  stillOwed: stillOwed,
  settledParts: settledParts,
  owedInAll: owedInAll,
  joined: joined,
  accountNames: accountNames,
  accountTypes: accountTypes,
  left: left,
  taken: taken,
  leftPeople: leftPeople,
  repeats: repeats,
  repeatNames: repeatNames,
  learnsNothing: learnsNothing,
);

/// [readOn] is when the file was first read: now, when nothing is said.
MovingFile _file(FormerLedger former, MovingChoices choices, {Change? readOn}) {
  final on = readOn ?? changeAt(_minute, on: _day);
  final reading = readFormer(former, today: on.today);
  return (
    name: 'history.mmbak',
    sha256: 'abc',
    readAt: on.at,
    former: former,
    reading: reading,
    plan:
        Mover(
          former: former,
          reading: reading,
          proposals: proposeCategories(former, reading, known: const []),
          gifts: (given: const ToNothing(), received: const ToNothing()),
        ).plan(
          choices,
          today: on.today,
          repeats: proposeRepeats(
            former,
            reading,
            isLoan: (_) => false,
            isHere: (_, _) => false,
          ),
        ),
    choices: choices,
  );
}

Future<String> _save(MovingFile file) async => await _store.moving.save(
  file,
  _change(),
  stamp: (await _store.moving.preview(
    file,
    today: _day,
    somebody: _words.somebody,
  )).stamp,
  words: _words,
);

Future<String> _open(
  String name,
  int opening,
  Day day, {
  AccountType type = .current,
}) => _store.accounts.save(
  Account(
    name: name,
    type: type,
    country: 'FR',
    opening: _euros(opening),
    openingDay: day,
  ),
  _change(),
);

Future<String> _pay(
  String account,
  int minor,
  Day day, {
  String? payee,
}) async => (await _store.entries.save([
  Payment(
    accountId: account,
    day: day,
    amount: _euros(minor),
    splits: [
      Split(
        amount: _euros(minor),
        categoryId: minor < 0 ? _groceries : _salary,
      ),
    ],
    payee: payee,
  ),
], _change())).single;

Future<String> _lend(String account, int minor, Day day, String name) async =>
    (await _store.entries.save([
      Payment(
        accountId: account,
        day: day,
        amount: _euros(minor),
        splits: [Split(amount: _euros(minor), person: name)],
        isLoan: true,
      ),
    ], _change())).single;

/// What each account holds, but for those that hold nothing.
Future<Map<String, int>> _holds() async => {
  for (final one in await _store.accounts.balancesOn(_day))
    if (!one.balance.isZero) one.account.name: one.balance.minor,
};

Future<Map<String, Account>> _accounts() async => {
  for (final one in await _store.accounts.all()) one.name: one,
};

Future<Map<String, int>> _owed() async => {
  for (final one in await _store.loans.all(_day)) one.name: one.trail.now.minor,
};

Future<Set<String?>> _ids() async => {
  for (final one in await _store.entries.readAll()) one.id,
};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUp(() async {
    _minute = 0;
    _rowIds = 0;
    _day = today;
    _db = StoreDatabase(memory());
    _store = Store(_db);
    addTearDown(_store.close);
    addTearDown(() async => expect(await _store.health.check(), isEmpty));
    await _store.identity.createOwner(owner, _change());
    final all = await _store.categories.watch().first;
    String of(String key) => all.singleWhere((one) => one.nameKey == key).id!;
    _groceries = of('food.groceries');
    _salary = of('income.salary');
  });

  group('a clean start', () {
    List<FormerRow> rows() => [
      _row(.income, '2024-01-05', '2000', category: 'pay'),
      _row(.expense, '2024-01-06', '52.70', category: 'food'),
      ..._moved('2024-02-10', '200', 'bank', 'cash'),
    ];

    test('eng_043_v_13', () async {
      final categories = (await _store.categories.all()).length;
      await _save(_file(_former(rows()), _said(door: .clean)));
      expect(await _holds(), {'Compte': 174730, 'Poche': 20000});
      expect(await _store.entries.readAll(), isEmpty);
      for (final one in (await _accounts()).values) {
        expect((one.openingDay, one.isOpeningKnown), (today, true));
      }
      expect(await _store.categories.all(), hasLength(categories));
      final months = await _store.months
          .watch(
            first: const Month(2024, 1),
            last: const Month(2026, 12),
            until: today,
          )
          .first;
      expect(months.recorded, isEmpty);
      expect((await _store.moving.watch().first)!.isClean, isTrue);
    });

    test('eng_043_v_14', () async {
      final here = await _open('Banque', 5000, Day(2026, 12, 1));
      final paid = await _pay(here, -2000, Day(2026, 12, 4));
      await _save(
        _file(
          _former(rows()),
          _said(
            door: .clean,
            accounts: {'bank': here},
            realBalances: {'bank': 10000},
          ),
        ),
      );
      final account = (await _store.accounts.read(here))!;
      expect(
        (account.opening, account.openingDay),
        (_euros(12000), Day(2026, 12, 1)),
      );
      expect((await _holds())['Banque'], 10000);
      expect(await _ids(), {paid});
    });

    test('takes nothing out, and tells so first', () async {
      final here = await _open('Banque', 5000, Day(2026, 12, 1));
      await _pay(here, -2000, Day(2024, 1, 6));
      final file = _file(
        _former(rows()),
        _said(door: .clean, accounts: {'bank': here}),
      );
      expect(
        (await _store.moving.preview(
          file,
          today: today,
          somebody: _words.somebody,
        )).entries,
        isEmpty,
      );
    });

    test('leaves out what is closed, but for one that is taken', () async {
      final former = _former([
        ...rows(),
        ..._moved('2024-02-12', '50', 'bank', 'old'),
      ]);
      await _save(_file(former, _said(door: .clean)));
      expect(await _holds(), {'Compte': 169730, 'Poche': 20000});
      await _store.moving.undo(
        (await _store.moving.watch().first)!.id,
        _change(),
      );
      await _save(_file(former, _said(door: .clean, taken: {'old'})));
      expect(await _holds(), {
        'Compte': 169730,
        'Poche': 20000,
        'Livret': 5000,
      });
      expect((await _accounts())['Livret']!.isArchived, isTrue);
    });

    test('opens under the name and the kind that the user gave', () async {
      await _save(
        _file(
          _former(rows()),
          _said(
            door: .clean,
            accountNames: {'bank': ' Courant '},
            accountTypes: {'bank': .savings},
          ),
        ),
      );
      expect((await _accounts())['Courant']!.type, AccountType.savings);
    });

    test('starts from the first entry when nothing else was known', () async {
      final here = await _store.accounts.save(
        Account(
          name: 'Banque',
          type: .current,
          country: 'FR',
          opening: _euros(0),
          openingDay: today,
          isOpeningKnown: false,
        ),
        _change(),
      );
      await _pay(here, -2000, Day(2026, 12, 4));
      await _save(
        _file(
          _former(rows()),
          _said(
            door: .clean,
            accounts: {'bank': here},
            realBalances: {'bank': 10000},
          ),
        ),
      );
      final account = (await _store.accounts.read(here))!;
      expect(
        (account.isOpeningKnown, account.opening, account.openingDay),
        (true, _euros(12000), Day(2026, 12, 4)),
      );
    });

    test('forgets a statement where a balance moves, and there only', () async {
      final bank = await _open('Banque', 5000, Day(2026, 12, 1));
      final pocket = await _open(
        'Ma poche',
        20000,
        Day(2026, 12, 1),
        type: .cash,
      );
      final else_ = await _open('Autre', 700, Day(2026, 12, 1));
      for (final (id, minor) in [(bank, 5000), (else_, 700)]) {
        await _store.accounts.reconcile(
          id,
          day: today,
          stated: _euros(minor),
          change: _change(),
        );
      }
      await _store.counts.save(
        pocket,
        counted: _euros(20000),
        expected: _euros(20000),
        change: _change(),
      );
      await _save(
        _file(
          _former(rows()),
          _said(door: .clean, accounts: {'bank': bank, 'cash': pocket}),
        ),
      );
      final held = {
        for (final one in await _store.accounts.balancesOn(today))
          one.account.name: one,
      };
      expect(held['Banque']!.statement, isNull);
      expect(held['Autre']!.statement, isNotNull);
      // It held what the file says already.
      expect(held['Ma poche']!.count, isNotNull);
    });

    test('is undone, and nothing is left of it', () async {
      final bank = await _open('Banque', 5000, Day(2026, 12, 1));
      await _pay(bank, -2000, Day(2026, 12, 4));
      await _store.accounts.reconcile(
        bank,
        day: today,
        stated: _euros(3000),
        change: _change(),
      );
      await _store.loans.start('Karim', _euros(2000), today, _change());
      final before = await wholeOf(_db);
      final batch = await _save(
        _file(
          _former([
            ...rows(),
            _row(.expense, '2024-03-01', '50', category: 'karim'),
          ]),
          _said(
            door: .clean,
            accounts: {'bank': bank},
            stillOwed: {formerKey('Karim')},
          ),
        ),
      );
      final undone = await _store.moving.undo(batch, _change());
      expect(undone.hasLost, isFalse);
      expect([...undone.accounts, ...undone.people], isEmpty);
      await expectAs(_db, before);
    });

    test('eng_043_v_19', () async {
      final here = await _open('Banque', 50000, Day(2026, 12, 1));
      await _lend(here, -2000, Day(2026, 12, 4), 'Karim');
      final former = _former([
        ...rows(),
        _row(.expense, '2024-03-01', '50', category: 'karim'),
      ]);
      for (final (all, before) in [(7000, 5000), (5000, 3000)]) {
        final batch = await _save(
          _file(
            former,
            _said(
              door: .clean,
              accounts: {'bank': here},
              stillOwed: {formerKey('Karim')},
              owedInAll: {
                formerKey('Karim'): {'EUR': all},
              },
            ),
          ),
        );
        final karim = (await _store.loans.all(today)).single;
        expect(karim.trail.now, _euros(all));
        expect(
          [
            for (final line in karim.trail.lines)
              if (line.move.from == .start) line.move.amount,
          ],
          [_euros(before)],
        );
        await _store.moving.undo(batch, _change());
      }
    });

    test('brings back what was ticked, in a category that is here', () async {
      FormerRepeat repeat(String id, String category) => FormerRepeat(
        id: id,
        kind: .expense,
        pace: .monthly,
        next: '2027-01-03',
        accountId: 'bank',
        amount: '12',
        categoryId: category,
      );
      await _save(
        _file(
          _former(
            rows(),
            repeats: [repeat('p1', 'food'), repeat('p2', 'bets')],
          ),
          _said(
            door: .clean,
            repeats: {'p1', 'p2'},
            repeatNames: {'p1': 'Panier'},
            targets: {
              (categoryId: 'bets', isIncome: false): const ToNewCategory(
                'Jeux',
              ),
            },
          ),
        ),
      );
      final all = {
        for (final one in await _store.series.all(today))
          one.facts.name: one.facts.categoryId,
      };
      expect(all, {'Panier': _groceries, 'Paris': null});
      expect(
        (await _store.categories.all()).map((one) => one.name),
        isNot(contains('Jeux')),
      );
    });
  });

  group('the whole history', () {
    test('puts what is removed into what the accounts start with', () async {
      final file = _file(
        _former([
          _row(.income, '2024-01-05', '1000', category: 'pay'),
          _row(.expense, '2024-01-06', '300', category: 'bets'),
          _row(.income, '2024-01-07', '80', category: 'bets'),
          ..._moved('2024-02-10', '200', 'bank', 'cash'),
          _row(.expense, '2024-02-11', '30', on: 'cash', category: 'karim'),
        ]),
        _said(
          targets: {
            for (final isIncome in [true, false])
              (categoryId: 'bets', isIncome: isIncome): const ToStart(),
          },
          left: {'cash'},
          stillOwed: {formerKey('Karim')},
        ),
      );
      await _save(file);
      final bank = (await _accounts())['Compte']!;
      expect(bank.opening, _euros(-22000 - 20000));
      expect(await _holds(), {'Compte': 58000});
      // It was lent from an account that is not here.
      expect(await _owed(), {'Karim': 3000});
      expect(await _store.entries.readAll(), hasLength(1));
    });

    test('makes one of two accounts', () async {
      await _save(
        _file(
          _former([
            _row(.income, '2024-01-05', '40', category: 'pay'),
            ..._moved('2024-02-10', '30', 'bank', 'cash'),
            _row(.expense, '2024-02-11', '25', on: 'cash', category: 'food'),
          ]),
          _said(joined: {'cash': 'bank'}),
        ),
      );
      expect(await _holds(), {'Compte': 1500});
      expect(await _store.entries.readAll(), hasLength(2));
    });

    test('eng_043_v_18', () async {
      final last = Day(2026, 12, 31);
      _day = last;
      final here = await _open('Banque', 100000, Day(2026, 12, 1));
      final same = await _pay(here, -1200, last);
      final before = await _pay(here, -900, last);
      final read = _change();
      final after = await _pay(here, -700, last);
      _day = Day(2027, 1, 3);
      final later = await _pay(here, -800, _day);
      final former = _former([
        _row(.income, '2024-01-05', '500', category: 'pay'),
        _row(.expense, '2026-12-31', '12', category: 'food'),
      ]);
      final file = _file(former, _said(accounts: {'bank': here}), readOn: read);
      final seen = await _store.moving.preview(
        file,
        today: _day,
        somebody: _words.somebody,
      );
      expect({for (final one in seen.staying) one.id}, {after, later});
      expect(seen.later, {'bank': _euros(-1500)});
      expect(
        {for (final one in seen.entries) one.entry.id: one.found},
        {same: HereFound.once, before: HereFound.never},
      );
      await _save(file);
      expect(await _ids(), containsAll([after, later]));
      expect(await _ids(), isNot(contains(before)));
      expect(await _holds(), {'Banque': 48800 - 1500});
    });

    test('takes out what is one of its rows that the user removed', () async {
      final here = await _open('Banque', 100000, Day(2026, 11, 1));
      final bet = await _pay(here, -3000, Day(2026, 12, 10));
      final file = _file(
        _former([
          _row(.expense, '2026-12-10', '30', category: 'bets'),
          _row(.expense, '2026-12-11', '12', category: 'food'),
        ]),
        _said(
          accounts: {'bank': here},
          targets: {(categoryId: 'bets', isIncome: false): const ToStart()},
        ),
      );
      final seen = await _store.moving.preview(
        file,
        today: _day,
        somebody: _words.somebody,
      );
      expect(
        {for (final one in seen.entries) one.entry.id: one.found},
        {bet: HereFound.removed},
      );
      final batch = await _save(file);
      expect(await _ids(), isNot(contains(bet)));
      expect(await _holds(), {'Banque': -4200});
      // It is in what the account starts with: it is told as taken out by none.
      expect(await _store.moving.takenOut(batch), isEmpty);
    });

    test('does not keep the difference that a count wrote', () async {
      final pocket = await _open(
        'Ma poche',
        10000,
        Day(2026, 12, 1),
        type: .cash,
      );
      await _store.counts.save(
        pocket,
        counted: _euros(9000),
        expected: _euros(10000),
        change: _change(),
      );
      await _save(
        _file(
          _former([
            _row(.income, '2024-01-05', '70', on: 'cash', category: 'pay'),
          ]),
          _said(accounts: {'cash': pocket}),
        ),
      );
      expect(await _holds(), containsPair('Ma poche', 7000));
    });

    test('a row is paid back by what stays and paid back the entry', () async {
      final here = await _open('Banque', 100000, Day(2026, 11, 1));
      final bought = await _pay(here, -3000, Day(2026, 12, 10));
      final back = await _pay(here, 1000, Day(2026, 12, 20));
      await _store.repayments.link(bought, back, _change());
      final file = _file(
        _former([_row(.expense, '2026-12-10', '30', category: 'food')]),
        _said(accounts: {'bank': here}),
      );
      final seen = await _store.moving.preview(
        file,
        today: _day,
        somebody: _words.somebody,
      );
      expect(seen.entries.single.losses, isEmpty);
      await _save(file);
      final repaid = await _store.repayments.watchRepaid(back).first;
      final row = (await _store.entries.readAll()).singleWhere(
        (one) => one.source == EntrySource.migration,
      );
      expect(repaid?.purchase.id, row.id);
    });

    test('is settled on its last day, and not what was lent since', () async {
      final here = await _open('Banque', 100000, Day(2026, 11, 1));
      await _lend(here, -2000, Day(2026, 12, 20), 'Karim');
      await _lend(here, -1000, Day(2026, 12, 20), 'Sami');
      await _store.loans.settle(
        (await _store.loans.all(today))
            .singleWhere((one) => one.name == 'Sami')
            .personId,
        _eur,
        _change(),
      );
      final before = await wholeOf(_db);
      final batch = await _save(
        _file(
          _former([
            _row(.expense, '2026-03-01', '50', category: 'karim'),
            _row(.expense, '2026-03-02', '60', category: 'sami'),
            _row(.expense, '2026-12-10', '30', category: 'food'),
          ]),
          _said(accounts: {'bank': here}),
        ),
      );
      expect(await _owed(), {'Karim': 2000, 'Sami': 0});
      // What was said before the import is there again with the rest.
      await _store.moving.undo(batch, _change());
      await expectAs(_db, before);
    });
  });

  group('undone', () {
    test('a line of a statement that stayed is none that came again', () async {
      final here = await _open('Banque', 100000, Day(2026, 11, 1));
      final typed = await _pay(here, -1234, Day(2026, 12, 10));
      final seen = await _store.imports.judge(here, [
        StatementLine(
          line: 1,
          day: Day(2026, 12, 12),
          amount: _euros(-1234),
          label: 'CB AILLEURS',
        ),
      ]);
      await _store.imports.save(
        StatementImport(
          accountId: here,
          fileName: 'releve.csv',
          sha256: 'releve',
          lines: [(seen: seen.single, choice: const CreateEntry())],
        ),
        _change(),
      );
      final before = await wholeOf(_db);
      final file = _file(
        _former([_row(.expense, '2026-12-11', '5', category: 'food')]),
        _said(accounts: {'bank': here}),
      );
      final batch = await _save(file);
      expect(await _ids(), isNot(contains(typed)));
      // Counted, for the app shows it as what is out.
      expect(await _store.moving.takenOut(batch), hasLength(1));
      await _store.moving.undo(batch, _change());
      await expectAs(_db, before);
    });

    test('what was used since stays, and is told', () async {
      final batch = await _save(
        _file(
          _former([
            _row(.income, '2024-01-05', '100', category: 'pay'),
            _row(.expense, '2024-03-01', '40', category: 'karim'),
          ]),
          _said(door: .clean, stillOwed: {formerKey('Karim')}),
        ),
      );
      final made = (await _accounts())['Compte']!.id!;
      await _pay(made, -500, today);
      await _lend(made, 1000, today, 'Karim');
      final undone = await _store.moving.undo(batch, _change());
      expect(undone.accounts, ['Compte']);
      expect(undone.people, ['Karim']);
      expect(await _holds(), {'Compte': 6000 - 500 + 1000});
      expect(await _owed(), {'Karim': 3000});
      expect(await _store.moving.knownAccounts(), {'bank': made});
    });

    test('eng_043_v_20', () async {
      _day = Day(2026, 12, 31);
      final former = _former([
        _row(.income, '2024-01-05', '140', category: 'pay'),
        _row(.expense, '2024-03-01', '40', category: 'karim'),
      ]);
      final read = _change();
      final first = await _save(
        _file(
          former,
          _said(door: .clean, stillOwed: {formerKey('Karim')}),
          readOn: read,
        ),
      );
      final made = (await _accounts())['Compte']!;
      _day = Day(2027, 1, 20);
      await _store.accounts.save(
        Account(
          id: made.id,
          name: 'Mon compte',
          type: made.type,
          country: made.country,
          opening: made.opening,
          openingDay: made.openingDay,
        ),
        _change(),
      );
      final spent = await _pay(made.id!, -3000, Day(2027, 1, 10));
      final back = await _lend(made.id!, 1000, Day(2027, 1, 12), 'Karim');
      _day = Day(2027, 2, 1);
      await _store.moving.undo(first, _change());
      await _save(
        _file(
          former,
          _said(
            accounts: await _store.moving.knownAccounts()
              ..removeWhere((former, _) => former != 'bank'),
            stillOwed: {formerKey('Karim')},
          ),
          readOn: read,
        ),
      );
      expect(await _holds(), containsPair('Mon compte', 10000 - 3000 + 1000));
      expect(await _owed(), {'Karim': 3000});
      expect(await _ids(), containsAll([spent, back]));
    });
  });

  group('who owes what, whatever their name is', () {
    FormerLedger former() => _former([
      _row(.income, '2024-01-05', '140', category: 'pay'),
      _row(.expense, '2024-03-01', '40', category: 'karim'),
    ]);
    final owing = {formerKey('Karim')};

    /// A clean start, 10,00 that came back since, then [named], and the undo.
    Future<void> started(Future<void> Function(String person) named) async {
      _day = Day(2026, 12, 31);
      final first = await _save(
        _file(former(), _said(door: .clean, stillOwed: owing)),
      );
      _day = Day(2027, 1, 20);
      final made = (await _accounts())['Compte']!;
      await _lend(made.id!, 1000, Day(2027, 1, 12), 'Karim');
      await named((await _store.people.watch().first).single.id);
      _day = Day(2027, 2, 1);
      await _store.moving.undo(first, _change());
    }

    Future<void> history() async {
      final known = await _store.moving.knownPeople();
      await _save(
        _file(
          former(),
          _said(
            accounts: await _store.moving.knownAccounts(),
            people: {'karim': known['loan:karim']!},
            stillOwed: {formerKey(known['loan:karim']!)},
          ),
          readOn: changeAt(1, on: Day(2026, 12, 31)),
        ),
      );
    }

    test('eng_043_v_22', () async {
      await started((id) => _store.people.rename(id, 'Karim Ali', _change()));
      expect(await _store.moving.knownPeople(), {'loan:karim': 'Karim Ali'});
      await history();
      expect(await _owed(), {'Karim Ali': 3000});
    });

    test('they are known by each place that the file has them in', () async {
      _day = Day(2026, 12, 31);
      const use = (categoryId: 'food', isIncome: false);
      await _save(
        _file(
          _former([
            _row(.income, '2024-01-05', '140', category: 'pay'),
            _row(.expense, '2024-03-01', '40', category: 'karim'),
            _row(.expense, '2024-03-02', '5', category: 'food'),
            _row(
              .expense,
              '2024-03-03',
              '6',
              category: 'food',
              text: 'Cantine',
            ),
          ]),
          _said().copyWith(
            texts: const {(use: use, text: 'CANTINE'): ToSomeone('Sami')},
          ),
        ),
      );
      expect(await _store.moving.knownPeople(), {
        'loan:karim': 'Karim',
        'text:food:CANTINE': 'Sami',
      });
      final people = await _store.people.watch().first;
      final sami = people.singleWhere((one) => one.name == 'Sami');
      await _store.people.rename(sami.id, 'Sami B.', _change());
      expect(
        await _store.moving.knownPeople(),
        containsPair('text:food:CANTINE', 'Sami B.'),
      );
    });

    test('and with somebody they were made one with', () async {
      await started((id) async {
        final account = (await _accounts())['Compte']!;
        await _lend(account.id!, -500, Day(2027, 1, 13), 'Ali');
        final all = await _store.people.watch().first;
        await _store.people.merge(
          from: id,
          into: all.singleWhere((one) => one.name == 'Ali').id,
          change: _change(),
        );
      });
      await history();
      expect(await _owed(), {'Ali': 3500});
    });

    test('eng_043_v_26', () async {
      _day = Day(2026, 12, 31);
      final here = await _open('Banque', 100000, Day(2026, 11, 1));
      final both = _former([
        _row(.expense, '2026-12-01', '40', category: 'karim'),
        _row(.expense, '2026-12-02', '25', category: 'sami'),
      ]);
      final first = await _save(
        _file(both, _said(accounts: {'bank': here}, stillOwed: owing)),
      );
      expect(await _owed(), {'Karim': 4000, 'Sami': 0});
      _day = Day(2027, 1, 20);
      await _lend(here, 1000, Day(2027, 1, 12), 'Karim');
      final all = await _store.people.watch().first;
      String of(String name) => all.singleWhere((one) => one.name == name).id;
      await _store.people.merge(
        from: of('Sami'),
        into: of('Karim'),
        change: _change(),
      );
      expect(await _owed(), {'Karim': 3000});
      await _store.moving.undo(first, _change());
      final known = await _store.moving.knownPeople();
      expect(known, {'loan:karim': 'Karim', 'loan:sami': 'Karim'});
      for (final door in MovingDoor.values) {
        final again = await _save(
          _file(
            both,
            _said(
              door: door,
              accounts: {'bank': here},
              people: const {'sami': 'Karim'},
              stillOwed: owing,
              settledParts: const {'loan:sami'},
            ),
            readOn: changeAt(1, on: Day(2026, 12, 31)),
          ),
        );
        expect(await _owed(), {'Karim': door == .clean ? 4000 : 3000});
        await _store.moving.undo(again, _change());
      }
    });

    test('who was put right is not who they were before', () async {
      _day = Day(2026, 12, 31);
      final here = await _open('Banque', 100000, Day(2026, 11, 1));
      await _lend(here, -2000, Day(2026, 12, 2), 'Lina');
      // With Sara it is not over: she was written, and went with the undo.
      // Nabil never was.
      for (final name in ['Sara', 'Nabil']) {
        for (final one in ['Lina', name]) {
          final batch = await _save(
            _file(
              former(),
              _said(
                door: .clean,
                people: {'karim': one},
                stillOwed: {formerKey('Sara')},
              ),
            ),
          );
          await _store.moving.undo(batch, _change());
        }
        expect((await _store.people.watch().first).single.name, 'Lina');
        expect(await _store.moving.knownPeople(), isEmpty);
      }
    });

    test('a hyphen makes nobody else', () async {
      _day = Day(2026, 12, 31);
      final here = await _open('Banque', 100000, Day(2026, 12, 1));
      await _lend(here, -2000, Day(2026, 12, 2), 'Jean-Pierre');
      final choices = _said(
        door: .clean,
        people: {'karim': 'Jean Pierre'},
        stillOwed: {formerKey('Jean Pierre')},
        owedInAll: {
          formerKey('Jean Pierre'): {'EUR': 7000},
        },
      );
      final first = await _save(_file(former(), choices));
      expect(await _owed(), {'Jean-Pierre': 7000});
      await _store.moving.undo(first, _change());
      await _save(
        _file(
          former(),
          _said(
            people: {'karim': 'Jean Pierre'},
            stillOwed: {formerKey('Jean Pierre')},
          ),
        ),
      );
      // What was lent here is later than the file.
      expect(await _owed(), {'Jean-Pierre': 6000});
    });

    test('eng_043_v_23', () async {
      _day = Day(2026, 12, 31);
      final here = await _open('Banque', 100000, Day(2024, 1, 1));
      await _store.loans.start(
        'Karim',
        _euros(900),
        Day(2024, 1, 2),
        _change(),
      );
      await _store.loans.start('Omar', _euros(700), Day(2024, 1, 3), _change());
      _day = Day(2027, 1, 5);
      await _lend(here, 1000, Day(2027, 1, 2), 'Karim');
      await _lend(here, -600, Day(2027, 1, 3), 'Sami');
      await _lend(here, -50, Day(2027, 1, 9), 'Sami');
      final file = _file(
        former(),
        _said(accounts: {'bank': here}, stillOwed: owing),
      );
      final told = await _store.moving.preview(
        file,
        today: _day,
        somebody: _words.somebody,
      );
      Map<String, int> sums(Iterable<PersonOwes> some) => {
        for (final (:name, :sum) in some) name: sum.minor,
      };
      expect(sums(told.owed), {'Karim': 3000, 'Sami': 600});
      expect(sums(told.unsaid), {'Karim': 900, 'Omar': 700});
      await _save(file);
      expect({
        for (final MapEntry(:key, :value) in (await _owed()).entries)
          if (value != 0) key: value,
      }, sums(told.owed));
    });

    test('is told before a clean start too', () async {
      _day = Day(2026, 12, 31);
      final here = await _open('Banque', 100000, Day(2024, 1, 1));
      await _lend(here, -600, Day(2026, 12, 3), 'Sami');
      await _lend(here, -100, Day(2026, 12, 3), 'Karim');
      final file = _file(
        former(),
        _said(
          door: .clean,
          stillOwed: owing,
          owedInAll: {
            formerKey('Karim'): {'EUR': 5000},
          },
        ),
      );
      final told = await _store.moving.preview(
        file,
        today: _day,
        somebody: _words.somebody,
      );
      expect(told.unsaid, isEmpty);
      await _save(file);
      expect(
        {for (final (:name, :sum) in told.owed) name: sum.minor},
        {'Karim': 5000, 'Sami': 600},
      );
      expect(await _owed(), {'Karim': 5000, 'Sami': 600});
    });
  });

  group('an account that the file leaves alone', () {
    test('has only a day to come, and holds what the user says', () async {
      final here = await _open('Banque', 0, today);
      await _pay(here, -500, today.addDays(10));
      await _save(
        _file(
          _former([]),
          _said(accounts: {'bank': here}, realBalances: {'bank': 9000}),
        ),
      );
      expect(await _holds(), {'Banque': 9000});
      _day = today.addDays(11);
      expect(await _holds(), {'Banque': 8500});
    });

    test('is not in it, and is told with what stays on it', () async {
      final here = await _open('Ailleurs', 5000, Day(2024, 1, 1));
      await _pay(here, -700, Day(2024, 1, 20));
      final last = Day(2024, 1, 5);
      final file = _file(
        _former([_row(.income, '$last', '140', category: 'pay')]),
        _said(),
        readOn: changeAt(0, on: last),
      );
      await _pay(here, -300, Day(2024, 2, 1));
      final told = await _store.moving.preview(
        file,
        today: today,
        somebody: _words.somebody,
      );
      await _save(file);
      expect(told.others, {here: _euros((await _holds())['Ailleurs']!)});
    });
  });

  test('a history that brings nothing is none the less a history', () async {
    await _save(_file(_former([]), _said()));
    final record = (await _store.moving.watch().first)!;
    expect((record.isClean, record.period), (false, null));
  });

  group('nothing is learned', () {
    /// 200 rows of groceries on 30 weeks, up to the day before today.
    List<FormerRow> weeks() => [
      for (var i = 1; i <= 200; i++)
        _row(
          .expense,
          '${today.addDays(-i)}',
          '10',
          category: 'food',
          text: 'ZIRKO',
        ),
    ];

    Future<void> look({required bool isLearned}) async {
      await _save(_file(_former(weeks()), _said(learnsNothing: !isLearned)));
      final pocket = (await _store.foresight.on(today)).single;
      expect(
        pocket.horizon.week,
        isLearned ? isA<UsualWeek>() : isA<Learning>(),
      );
      expect(await _db.wordHits({'ZIRKO'}), isLearned ? isNotEmpty : isEmpty);
      final budget = await _store.budgets.watch(on: today, today: today).first;
      expect(budget.costliest, isLearned ? isNotEmpty : isEmpty);
      final last = (await _store.entries.readAll()).first as Payment;
      expect(last.source, EntrySource.migration);
    }

    test('unless it was asked for', () => look(isLearned: true));

    test('eng_043_v_21', () => look(isLearned: false));
  });
}
