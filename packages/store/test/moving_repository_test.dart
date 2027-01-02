import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/src/repositories/categoriser.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';
import 'whole.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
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
  String memo = '',
  String? typed,
  String? typedIn,
}) => FormerRow(
  id: 'r${++_rowIds}',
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

/// The history of another app: a bank that is here too, a pocket, an account
/// in dinars and one that was closed.
FormerLedger _former([List<FormerRow> more = const []]) => FormerLedger(
  accounts: const [
    FormerAccount(
      id: 'bank',
      name: 'Compte',
      currencyCode: 'EUR',
      kind: .current,
    ),
    FormerAccount(id: 'cash', name: 'Poche', currencyCode: 'EUR', kind: .cash),
    FormerAccount(
      id: 'tunis',
      name: 'Caisse',
      currencyCode: 'TND',
      kind: .cash,
    ),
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
    FormerCategory(id: 'garden', name: 'Potager'),
    FormerCategory(id: 'pay', name: 'Salaire'),
    FormerCategory(id: 'loans', name: 'Prêts'),
    FormerCategory(id: 'ines', name: 'Inès', parentId: 'loans'),
    FormerCategory(id: 'omar', name: 'Omar', parentId: 'loans'),
    FormerCategory(id: 'sami', name: 'Sami'),
  ],
  rows: [
    _row(.income, '2024-01-05', '2000', category: 'pay', text: 'PAIE'),
    _row(.expense, '2024-01-06', '45.20', category: 'food', memo: 'du marché'),
    _row(.expense, '2024-02-06', '30', category: 'garden', text: 'graines'),
    _row(.movedOut, '2024-02-10', '200', pair: 'm1'),
    _row(.movedIn, '2024-02-10', '200', on: 'cash', pair: 'm1'),
    _row(.movedOut, '2024-02-11', '100', pair: 'm2'),
    _row(.movedIn, '2024-02-11', '335', on: 'tunis', pair: 'm2'),
    _row(.movedOut, '2024-02-12', '50', pair: 'm3'),
    _row(.movedIn, '2024-02-12', '50', on: 'old', pair: 'm3'),
    _row(.movedOut, '2024-03-12', '50', on: 'old', pair: 'm4'),
    _row(.movedIn, '2024-03-12', '50', pair: 'm4'),
    _row(.expense, '2024-04-01', '80', category: 'ines'),
    _row(.income, '2024-05-01', '30', category: 'ines'),
    _row(.expense, '2024-04-02', '25', category: 'omar'),
    _row(.lowered, '2024-06-01', '7.50', on: 'cash'),
    _row(.expense, '2026-12-10', '18', category: 'food', text: 'CHEZ LEA'),
    ...more,
  ],
);

late StoreDatabase _db;
late Store _store;
late String _bank;
late String _other;
late String _groceries;
late String _salary;
late String _gifts;
var _minute = 0;
Change _change() => changeAt(++_minute);

const _words = MovingWords(
  language: 'fr',
  somebody: "Quelqu'un",
  countryOf: _countryOf,
);
String _countryOf(Currency currency) => currency.code == 'TND' ? 'TN' : 'FR';

final Map<FormerUse, MovingTarget> _ofLoans = {
  for (final id in ['ines', 'omar', 'loans'])
    for (final isIncome in [true, false])
      (categoryId: id, isIncome: isIncome): const ToLoans(),
};

MovingChoices _choices({
  Map<String, String>? accounts,
  Map<String, int> realBalances = const {},
  Set<String> stillOwed = const {},
  Day? habitsSince,
  List<EventChoice> events = const [],
  Set<String> repeats = const {},
}) => MovingChoices(
  accounts: accounts ?? {'bank': _bank},
  targets: {
    (categoryId: 'food', isIncome: false): ToCategory(_groceries),
    (categoryId: 'garden', isIncome: false): const ToNewCategory('Potager'),
    (categoryId: 'pay', isIncome: true): ToCategory(_salary),
    (categoryId: 'sami', isIncome: false): const ToSomeone('Sami'),
    ..._ofLoans,
  },
  people: const {'ines': 'Inès', 'omar': 'Omar'},
  realBalances: realBalances,
  stillOwed: stillOwed,
  habitsSince: habitsSince,
  events: events,
  repeats: repeats,
);

/// A file that was read now, unless [readAt] says when.
MovingFile _file(
  FormerLedger former,
  MovingChoices choices, {
  DateTime? readAt,
}) {
  final reading = readFormer(former, today: today);
  final mover = Mover(
    former: former,
    reading: reading,
    proposals: proposeCategories(former, reading, known: const []),
    gifts: (given: ToCategory(_gifts), received: const ToNothing()),
  );
  return (
    name: 'history.mmbak',
    sha256: 'abc',
    readAt: readAt ?? changeAt(_minute).at,
    former: former,
    reading: reading,
    plan: mover.plan(
      choices,
      today: today,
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
    today: today,
    somebody: _words.somebody,
  )).stamp,
  words: _words,
);

Future<String> _add(Entry entry) async =>
    (await _store.entries.save([entry], _change())).single;

Payment _paid(
  int minor,
  Day day, {
  String? account,
  String? payee,
  List<Split>? splits,
  Set<String> tags = const {},
  String? note,
}) => Payment(
  accountId: account ?? _bank,
  day: day,
  amount: _euros(minor),
  splits: splits ?? [Split(amount: _euros(minor), categoryId: _groceries)],
  payee: payee,
  tags: tags,
  note: note,
);

Future<Map<String, Money>> _balances() async => {
  for (final one in await _store.accounts.balancesOn(today))
    one.account.name: one.balance,
};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUp(() async {
    _minute = 0;
    _rowIds = 0;
    _db = StoreDatabase(memory());
    _store = Store(_db);
    addTearDown(_store.close);
    await _store.identity.createOwner(owner, _change());
    Future<String> account(String name) => _store.accounts.save(
      Account(
        name: name,
        type: .current,
        country: 'FR',
        opening: _euros(123456),
        openingDay: today.addDays(-20),
      ),
      _change(),
    );
    _bank = await account('Banque');
    _other = await account('Autre');
    final all = await _store.categories.watch().first;
    String of(String key) => all.singleWhere((one) => one.nameKey == key).id!;
    _groceries = of('food.groceries');
    _gifts = of('family.gifts');
    _salary = of('income.salary');
  });

  group('an import from another app', () {
    test(
      'gives each account its balance, and the closed one is closed',
      () async {
        final file = _file(_former(), _choices());
        await _save(file);
        expect(await _balances(), {
          // 2000 - 45,20 - 30 - 200 - 100 - 50 + 50 - 80 + 30 - 25 - 18
          'Banque': _euros(153180),
          'Autre': _euros(123456),
          'Poche': _euros(19250),
          'Caisse': Money(335000, _tnd),
          'Livret': _euros(0),
        });
        final accounts = {
          for (final one in await _store.accounts.all()) one.name: one,
        };
        expect(accounts['Livret']!.isArchived, isTrue);
        expect(accounts['Poche']!.type, AccountType.cash);
        expect(accounts['Caisse']!.country, 'TN');
        expect(accounts['Banque']!.openingDay, Day(2024, 1, 5));
      },
    );

    test('writes each row once, as it was', () async {
      await _save(_file(_former(), _choices()));
      final all = await _store.entries.readAll();
      // 16 rows: four transfers are two rows each.
      expect(all, hasLength(12));
      expect(all.map((one) => one.source).toSet(), {EntrySource.migration});
      final market = all.whereType<Payment>().singleWhere(
        (one) => one.note == 'du marché',
      );
      expect(
        (market.amount, market.day, market.splits.single.categoryId),
        (_euros(-4520), Day(2024, 1, 6), _groceries),
      );
      expect(market.formerCategory, 'Courses');
      expect(market.splits.single.source, CategorySource.imported);
      expect(market.status, EntryStatus.cleared);
      final garden = all.whereType<Payment>().singleWhere(
        (one) => one.rawText == 'graines',
      );
      final made = (await _store.categories.all()).singleWhere(
        (one) => one.id == garden.splits.single.categoryId,
      );
      expect((made.name, made.kind), ('Potager', CategoryKind.expense));
    });

    test('keeps what was typed in another currency', () async {
      await _save(
        _file(
          _former([
            _row(
              .expense,
              '2026-12-12',
              '10',
              category: 'food',
              typed: '33.5',
              typedIn: 'TND',
            ),
            _row(
              .expense,
              '2026-12-13',
              '20',
              category: 'ines',
              typed: '67',
              typedIn: 'TND',
            ),
          ]),
          _choices(stillOwed: {formerKey('Inès')}),
        ),
      );
      final [food, lent] = [
        for (final one in await _store.entries.readAll())
          if (one case Payment(foreign: _?)) one,
      ];
      expect(
        (food.amount, food.foreign!.original, food.foreign!.status),
        (_euros(-1000), Money(-33500, _tnd), FxStatus.realised),
      );
      expect((lent.isLoan, lent.foreign!.original.minor), (true, -67000));
      // What is owed is owed in what was given.
      expect(
        [
          for (final one in await _store.loans.all(today))
            if (one.name == 'Inès') (one.currency.code, one.trail.now.minor),
        ]..sort((a, b) => a.$1.compareTo(b.$1)),
        [('EUR', 5000), ('TND', 67000)],
      );
    });

    test('puts loans and corrections beside spending', () async {
      await _save(_file(_former(), _choices()));
      final months = await _store.months
          .watch(
            first: const Month(2024, 4),
            last: const Month(2024, 6),
            until: today,
          )
          .first;
      for (final month in [4, 5]) {
        final result = months.results[(Month(2024, month), 'EUR')];
        expect(result?.all.moneyOut.isZero ?? true, isTrue);
        expect(result?.all.moneyIn.isZero ?? true, isTrue);
      }
      expect(
        months.results[(const Month(2024, 6), 'EUR')]!.unexplained,
        _euros(-750),
      );
    });

    test(
      'settles each person, but for those with whom it is not over',
      () async {
        await _save(_file(_former(), _choices(stillOwed: {formerKey('Inès')})));
        final loans = {
          for (final one in await _store.loans.all(today))
            one.name: one.trail.now,
        };
        expect(loans, {'Inès': _euros(5000), 'Omar': _euros(0)});
      },
    );

    test('corrects an account whose real balance was given', () async {
      await _save(_file(_former(), _choices(realBalances: {'cash': 20000})));
      expect((await _balances())['Poche'], _euros(20000));
      final last = (await _store.entries.readAll()).last as Payment;
      expect(
        (last.day, last.amount, last.isUnexplained),
        (today, _euros(750), true),
      );
    });

    test('takes out what was here, and tells it first', () async {
      final day = Day(2026, 12, 8);
      final tried = await _add(_paid(-999, day));
      final elsewhere = await _add(_paid(-100, day, account: _other));
      final file = _file(_former(), _choices());
      final here = await _store.moving.preview(
        file,
        today: today,
        somebody: _words.somebody,
      );
      expect(
        {for (final one in here.entries) one.entry.id: one.found},
        {tried: HereFound.never, elsewhere: HereFound.never},
      );
      await _save(file);
      expect(await _store.entries.read(tried), isNull);
      expect(await _store.entries.read(elsewhere), isNull);
      expect((await _balances())['Autre'], _euros(123456));
    });

    test('is refused when the ledger moved on, or when one is there', () async {
      final file = _file(_former(), _choices());
      final stamp = (await _store.moving.preview(
        file,
        today: today,
        somebody: _words.somebody,
      )).stamp;
      await _add(_paid(-999, today));
      final before = await wholeOf(_db);
      await expectLater(
        _store.moving.save(file, _change(), stamp: stamp, words: _words),
        throwsA(isA<LedgerMoved>()),
      );
      await expectAs(_db, before);
      await _save(file);
      await expectLater(_save(file), throwsA(isA<MovingThere>()));
    });

    test('keeps nothing when an account would not hold what it must', () async {
      final right = _file(_former(), _choices());
      final wrong = (
        name: right.name,
        sha256: right.sha256,
        readAt: right.readAt,
        former: right.former,
        reading: right.reading,
        choices: right.choices,
        plan: MovingPlan(
          payments: right.plan.payments,
          moves: right.plan.moves,
          accounts: right.plan.accounts,
          held: {...right.plan.held, 'cash': _euros(19251)},
          owed: right.plan.owed,
        ),
      );
      await _add(_paid(-999, today));
      final before = await wholeOf(_db);
      await expectLater(
        _save(wrong),
        throwsA(
          isA<MovingUnbalanced>()
              .having((one) => one.name, 'account', 'Poche')
              .having((one) => one.expected, 'expected', _euros(19251))
              .having((one) => one.found, 'found', _euros(19250)),
        ),
      );
      await expectAs(_db, before);
    });

    test('makes an event, and a repeating entry from today on', () async {
      final base = _former();
      final trip = base.rows[2].id;
      final former = FormerLedger(
        accounts: base.accounts,
        categories: base.categories,
        rows: base.rows,
        repeats: const [
          FormerRepeat(
            id: 'p1',
            kind: .expense,
            pace: .monthly,
            next: '2027-01-03',
            accountId: 'bank',
            amount: '12',
            categoryId: 'garden',
            text: 'Terreau',
          ),
        ],
      );
      await _save(
        _file(
          former,
          _choices(
            repeats: {'p1'},
            events: [
              (
                name: 'Sousse',
                kind: .trip,
                first: Day(2024, 2, 5),
                last: Day(2024, 2, 8),
                rowIds: {trip},
              ),
            ],
          ),
        ),
      );
      final [event] = await _store.events.watchSpent(today).first;
      expect((event.event.facts.name, event.expenses), ('Sousse', 1));
      final [series] = await _store.series.all(today);
      expect(series.facts.name, 'Terreau');
      expect(series.dates.first.day, Day(2027, 1, 3));
    });
  });

  group('an entry that is here and in the file', () {
    test('gives its row what the other app does not know', () async {
      final was = await _add(
        _paid(
          -1800,
          Day(2026, 12, 11),
          payee: 'Chez Léa',
          tags: {'midi'},
          note: 'avec Inès',
          splits: [
            Split(amount: _euros(-1000), categoryId: _groceries, source: .user),
            Split(amount: _euros(-800), categoryId: _gifts, source: .user),
          ],
        ),
      );
      final file = _file(_former(), _choices());
      final here = await _store.moving.preview(
        file,
        today: today,
        somebody: _words.somebody,
      );
      expect(here.entries.single.found, HereFound.once);
      await _save(file);
      expect(await _store.entries.read(was), isNull);
      final now = (await _store.entries.readAll()).last as Payment;
      expect(
        (now.day, now.payee, now.note, now.rawText, now.tags.single),
        (Day(2026, 12, 10), 'Chez Léa', 'avec Inès', 'CHEZ LEA', 'midi'),
      );
      expect(
        [for (final part in now.splits) (part.amount.minor, part.categoryId)],
        [(-1000, _groceries), (-800, _gifts)],
      );
    });

    test('hands over the date of a bill that it paid', () async {
      final was = await _add(
        _paid(-1800, Day(2026, 12, 10), payee: 'Chez Léa'),
      );
      final (:id, undo: _) = await _store.series.create(
        _bill,
        _agreed(Day(2026, 12, 10)),
        _change(),
        paidBy: was,
      );
      final file = _file(_former(), _choices());
      final before = await wholeOf(_db);
      final batch = await _save(file);
      final [series] = await _store.series.all(today);
      final now = (await _store.entries.readAll()).last;
      expect(series.id, id);
      expect(series.dates.first.paidBy?.id, now.id);
      await _store.moving.undo(batch, _change());
      await expectAs(_db, before);
      expect(
        (await _store.series.all(today)).single.dates.first.paidBy?.id,
        was,
      );
    });
  });

  group('undone', () {
    test('eng_043_v_12', () async {
      await _add(_paid(-999, today.addDays(-3), payee: 'Essai'));
      await _add(_paid(-1800, Day(2026, 12, 10), tags: {'midi'}));
      await _add(
        Transfer(
          fromId: _bank,
          toId: _other,
          day: today,
          sent: _euros(100),
          received: _euros(100),
        ),
      );
      await _store.loans.start('Omar', _euros(700), today, _change());
      await _store.accounts.reconcile(
        _other,
        day: today,
        stated: _euros(123556),
        change: _change(),
      );
      final before = await wholeOf(_db);
      final batch = await _save(
        _file(
          _former(),
          _choices(habitsSince: Day(2024, 3, 1), realBalances: {'cash': 1}),
        ),
      );

      expect((await _store.moving.undo(batch, _change())).hasLost, isFalse);
      await expectAs(_db, before);
      expect(await _store.moving.watch().first, isNull);
      // And it can come in again.
      await _save(_file(_former(), _choices()));
    });

    test('what the user did since is kept', () async {
      final batch = await _save(_file(_former(), _choices()));
      final garden = (await _store.categories.all())
          .singleWhere((one) => one.name == 'Potager')
          .id!;
      final cash = (await _store.accounts.all())
          .singleWhere((one) => one.name == 'Poche')
          .id!;
      final mine = await _add(
        _paid(
          -500,
          today,
          account: cash,
          splits: [Split(amount: _euros(-500), categoryId: garden)],
        ),
      );
      await _store.accounts.startFrom(_bank, _euros(4200), _change());
      await _store.moving.undo(batch, _change());
      final entry = (await _store.entries.read(mine))! as Payment;
      expect(entry.splits.single.categoryId, garden);
      expect(
        (await _store.categories.all()).map((one) => one.name),
        contains('Potager'),
      );
      expect(
        {for (final one in await _store.accounts.all()) one.name},
        {'Banque', 'Autre', 'Poche'},
      );
      // The user gave it another start since: it is theirs.
      expect((await _store.accounts.read(_bank))!.opening, _euros(4200));
    });

    test('an entry of the user that was made one transfer stays', () async {
      final batch = await _save(_file(_former(), _choices()));
      final spent = (await _store.entries.readAll()).last;
      final came = await _add(_paid(1800, Day(2026, 12, 10), account: _other));
      await _store.transfers.join((
        outgoing: spent as Payment,
        incoming: (await _store.entries.read(came))! as Payment,
      ), _change());
      expect(await _store.entries.read(came), isA<Transfer>());
      await _store.moving.undo(batch, _change());
      final entry = (await _store.entries.read(came))! as Payment;
      expect(entry.amount, _euros(1800));
      expect(await _store.entries.readAll(), hasLength(1));
    });

    test('a balance confirmed since is not any more', () async {
      final batch = await _save(_file(_former(), _choices()));
      await _store.accounts.reconcile(
        _bank,
        day: today,
        stated: _euros(153180),
        change: _change(),
      );
      expect((await _store.moving.undo(batch, _change())).hasLost, isTrue);
      final bank = (await _store.accounts.balancesOn(today))
          .singleWhere((one) => one.account.id == _bank);
      expect(bank.statement, isNull);
      expect(bank.balance, _euros(123456));
    });

    test('a difference written since goes, one of before stays', () async {
      Future<void> write(int stated, int gap) => _store.checks.difference(
        _bank,
        day: today,
        stated: _euros(stated),
        gap: _euros(gap),
        without: const {},
        language: 'fr',
        change: _change(),
      );
      await write(123000, -456);
      final batch = await _save(_file(_former(), _choices()));
      final held = (await _store.accounts.balancesOn(today))
          .singleWhere((one) => one.account.id == _bank)
          .balance
          .minor;
      await write(held - 700, -700);
      expect((await _store.moving.undo(batch, _change())).hasLost, isTrue);
      final left = await _store.entries.readAll();
      expect([for (final one in left) (one as Payment).amount.minor], [-456]);
      // What the bank said was of entries that are gone.
      final now = (await _store.accounts.balancesOn(today))
          .singleWhere((one) => one.account.id == _bank);
      expect((now.balance, now.statement), (_euros(123000), null));
    });

    test('cash counted since goes with what it had added', () async {
      final pocket = await _pocket();
      // One of before comes back as it was.
      await _store.counts.save(
        pocket,
        counted: _euros(9000),
        expected: _euros(10000),
        change: _change(),
      );
      final before = await wholeOf(_db);
      final batch = await _save(
        _file(_former(), _choices(accounts: {'bank': _bank, 'cash': pocket})),
      );
      await _store.counts.save(
        pocket,
        counted: _euros(18000),
        expected: _euros(19250),
        change: _change(),
      );
      expect((await _store.moving.undo(batch, _change())).hasLost, isTrue);
      expect((await _balances())['Ma poche'], _euros(9000));
      await expectAs(_db, before);
    });

    test('what was counted before stays where no balance moved', () async {
      final pocket = await _pocket();
      final bought = await _add(_paid(-3000, Day(2026, 12, 10)));
      // It came back in cash, which the file knows nothing of.
      final back = await _add(_paid(1000, today.addDays(-3), account: pocket));
      await _store.repayments.link(bought, back, _change());
      await _store.counts.save(
        pocket,
        counted: _euros(11000),
        expected: _euros(11000),
        change: _change(),
      );
      final before = await wholeOf(_db);
      final batch = await _save(
        _file(
          _former([_row(.expense, '2026-12-10', '30', category: 'food')]),
          _choices(),
        ),
      );
      final repaid = await _store.repayments.watchRepaid(back).first;
      expect(repaid?.purchase.id, isNot(bought));
      expect((await _store.moving.undo(batch, _change())).hasLost, isFalse);
      await expectAs(_db, before);
    });

    test('what was gone before is gone, whatever was noted since', () async {
      final card = await _card();
      await _add(
        Payment(
          accountId: card,
          day: today.addDays(-5),
          amount: _euros(2000),
          splits: [Split(amount: _euros(2000), categoryId: _salary)],
          expiresOn: today.addDays(-4),
        ),
      );
      final typed = await _add(_paid(-2000, today.addDays(-3), account: card));
      await _store.expiries.nameTakenOff(typed, today.addDays(-4), _change());
      final batch = await _save(
        _file(
          _former([_row(.income, '2026-11-02', '180', on: 'cash')]),
          _choices(accounts: {'bank': _bank, 'cash': card}),
        ),
      );
      final entry = (await _store.entries.readAll())
          .whereType<Payment>()
          .singleWhere((one) => one.id == typed);
      await _store.entries.save([
        Payment(
          id: typed,
          accountId: card,
          day: entry.day,
          amount: entry.amount,
          splits: entry.splits,
          note: 'Perdu',
          expiresOn: entry.expiresOn,
        ),
      ], _change());
      await _store.moving.undo(batch, _change());
      final now = (await _store.entries.readAll())
          .whereType<Payment>()
          .singleWhere((one) => one.id == typed);
      expect((now.note, now.expiresOn), ('Perdu', today.addDays(-4)));
    });

    test('a loan settled since is no debt the other way', () async {
      await _store.loans.start('Omar', _euros(70000), today, _change());
      final batch = await _save(
        _file(
          _former(),
          _choices(stillOwed: {formerKey('Inès'), formerKey('Omar')}),
        ),
      );
      for (final one in await _store.loans.watch(today).first) {
        if (one.trail.now.isZero) continue;
        await _store.loans.settle(one.personId, one.currency, _change());
      }
      // What the user lent since, and settled, is theirs.
      await _store.loans.start('Sami', _euros(1000), today, _change());
      expect((await _store.moving.undo(batch, _change())).hasLost, isTrue);
      expect(
        {
          for (final one in await _store.loans.watch(today).first)
            one.name: one.trail.now,
        },
        {'Omar': _euros(70000), 'Sami': _euros(1000)},
      );
    });

    test('a line that came again in a statement waits for it', () async {
      final first = await _statement(-1234, 'CB AILLEURS');
      final batch = await _save(_file(_former(), _choices()));
      expect(
        (await _store.entries.readAll()).where(
          (one) => one is Payment && one.amount == _euros(-1234),
        ),
        isEmpty,
      );
      // The bank says it happened: it is in no balance, so it comes in.
      final again = await _statement(-1234, 'CB AILLEURS', file: 'later');
      expect(
        (await _store.entries.readAll()).where(
          (one) => one is Payment && one.amount == _euros(-1234),
        ),
        hasLength(1),
      );
      expect(await _store.moving.takenOut(batch), isEmpty);
      await expectLater(
        _store.moving.undo(batch, _change()),
        throwsA(isA<MovingHeld>()),
      );
      await _store.imports.undo(again, _change());
      await _store.moving.undo(batch, _change());
      await _store.imports.undo(first, _change());
      expect(await _store.entries.readAll(), isEmpty);
    });

    test('a typed entry that a statement brought again waits for it', () async {
      final typed = await _add(_paid(-1234, Day(2026, 12, 10)));
      final batch = await _save(_file(_former(), _choices()));
      final again = await _statement(-1234, 'CB AILLEURS');
      expect(await _store.moving.takenOut(batch), isEmpty);
      await expectLater(
        _store.moving.undo(batch, _change()),
        throwsA(isA<MovingHeld>()),
      );
      await _store.imports.undo(again, _change());
      expect(
        [for (final one in await _store.moving.takenOut(batch)) one.id],
        [typed],
      );
      await _store.moving.undo(batch, _change());
      expect((await _store.entries.readAll()).single.id, typed);
    });

    test('so does one that the bank tells otherwise', () async {
      final day = Day(2026, 12, 10);
      // Its price is known, and what it came to was only estimated.
      final abroad = await _add(
        Payment(
          accountId: _bank,
          day: day,
          amount: _euros(-4000),
          foreign: ForeignAmount(
            original: Money(-130000, _tnd),
            status: .estimated,
            source: .reference,
            rate: Decimal.parse('0.3077'),
            rateDay: day,
          ),
          splits: [Split(amount: _euros(-4000), categoryId: _groceries)],
          payee: 'Le Patio',
        ),
      );
      // Another account paid a part.
      final covered = await _add(
        Payment(
          accountId: _bank,
          day: day,
          amount: _euros(-900),
          splits: [Split(amount: _euros(-900), categoryId: _groceries)],
          cover: (accountId: _other, amount: _euros(300)),
        ),
      );
      final batch = await _save(_file(_former(), _choices()));
      expect(await _store.moving.takenOut(batch), hasLength(2));
      for (final (minor, label, id) in [
        (-4123, 'CB LE PATIO TUNIS', abroad),
        (-600, 'CB AILLEURS', covered),
      ]) {
        final again = await _statement(minor, label);
        expect(
          [for (final one in await _store.moving.takenOut(batch)) one.id],
          [if (id == abroad) covered else abroad],
          reason: label,
        );
        await expectLater(
          _store.moving.undo(batch, _change()),
          throwsA(isA<MovingHeld>()),
        );
        await _store.imports.undo(again, _change());
      }
      await _store.moving.undo(batch, _change());
    });

    test('so does a line whose text the bank changed since', () async {
      final first = await _statement(-1234, 'CB AILLEURS');
      final batch = await _save(_file(_former(), _choices()));
      final again = await _statement(-1234, 'AILLEURS SARL');
      expect(await _store.moving.takenOut(batch), isEmpty);
      await expectLater(
        _store.moving.undo(batch, _change()),
        throwsA(isA<MovingHeld>()),
      );
      await _store.imports.undo(again, _change());
      await _store.moving.undo(batch, _change());
      await _store.imports.undo(first, _change());
    });

    test('one line is one entry', () async {
      final day = Day(2026, 12, 10);
      await _add(_paid(-1234, day));
      await _add(_paid(-1234, day));
      final batch = await _save(_file(_former(), _choices()));
      await _statement(-1234, 'CB AILLEURS');
      expect(await _store.moving.takenOut(batch), hasLength(1));
    });

    test('the other side of a transfer hides both', () async {
      await _add(
        Transfer(
          fromId: _other,
          toId: _bank,
          day: Day(2026, 12, 10),
          sent: _euros(1234),
          received: _euros(1234),
        ),
      );
      final batch = await _save(_file(_former(), _choices()));
      expect(await _store.moving.takenOut(batch), hasLength(1));
      await _statement(1234, 'VIR RECU');
      expect(await _store.moving.takenOut(batch), isEmpty);
    });

    test('one that the user deleted again waits for nothing', () async {
      final typed = await _add(_paid(-1234, Day(2026, 12, 10)));
      final batch = await _save(_file(_former(), _choices()));
      await _store.moving.bringBack(typed, _change());
      await _store.entries.delete(typed, _change());
      await _statement(-1234, 'CB AILLEURS');
      await _store.moving.undo(batch, _change());
      expect(await _store.entries.readAll(), hasLength(1));
    });

    test('and a statement never wait for each other', () async {
      final typed = await _add(
        _paid(-1234, Day(2026, 12, 10), payee: 'Ailleurs'),
      );
      final batch = await _save(_file(_former(), _choices()));
      await _store.moving.bringBack(typed, _change());
      // It completes the one that came back, and one of the import.
      final statement = await _statement(-1234, 'CB AILLEURS', more: -1800);
      await expectLater(
        _store.moving.undo(batch, _change()),
        throwsA(isA<MovingHeld>()),
      );
      await _store.imports.undo(statement, _change(), evenReconciled: true);
      await _store.moving.undo(batch, _change());
      expect((await _store.entries.readAll()).single.id, typed);
    });

    test('cash counted where an entry of it went is counted no more', () async {
      final pocket = await _pocket();
      final batch = await _save(_file(_former(), _choices()));
      final lea = (await _store.entries.readAll()).last as Payment;
      await _store.entries.save([
        Payment(
          id: lea.id,
          accountId: pocket,
          day: lea.day,
          amount: lea.amount,
          splits: lea.splits,
          payee: lea.payee,
        ),
      ], _change());
      await _store.counts.save(
        pocket,
        counted: _euros(8000),
        expected: _euros(8200),
        change: _change(),
      );
      expect((await _store.moving.undo(batch, _change())).hasLost, isTrue);
      expect((await _balances())['Ma poche'], _euros(10000));
    });

    test('a purchase that took off what was past stays', () async {
      final card = await _card();
      final batch = await _save(
        _file(
          _former([_row(.income, '2026-12-10', '180', on: 'cash')]),
          _choices(accounts: {'bank': _bank, 'cash': card}),
        ),
      );
      final dated = await _store.expiries.toDate(card, today: today);
      await _store.expiries.date(card, dated, _change());
      final (:on, :left, keptBefore: _) = (await _passed(card)).last;
      final typed = await _add(
        Payment(
          accountId: card,
          day: on.addDays(1),
          amount: -left,
          splits: [Split(amount: -left)],
          note: 'Le marché',
        ),
      );
      await _store.expiries.nameTakenOff(typed, on, _change());
      expect(await _passed(card), hasLength(1));
      // It only says no more that it took off what never came.
      await _store.moving.undo(batch, _change());
      final entry = (await _store.entries.readAll()).single as Payment;
      expect(entry.id, typed);
      expect(entry.amount, -left);
      expect(entry.expiresOn, isNull);
    });

    test('one that a bank says too, as well', () async {
      await _store.accounts.save(
        Account(
          id: _bank,
          name: 'Banque',
          type: .current,
          country: 'FR',
          opening: _euros(123456),
          openingDay: today.addDays(-20),
          limits: const AccountLimits(
            expiry: ExpiresAfter(1, ExpiryUnit.day),
            beyond: .stop,
          ),
        ),
        _change(),
      );
      final batch = await _save(
        _file(
          FormerLedger(
            accounts: _former().accounts,
            categories: _former().categories,
            rows: [_row(.income, '2026-12-08', '180')],
          ),
          _choices(),
        ),
      );
      final dated = await _store.expiries.toDate(_bank, today: today);
      await _store.expiries.date(_bank, dated, _change());
      final (:on, left: _, keptBefore: _) = (await _passed(_bank)).single;
      await _statement(-18000, 'PERTE');
      final line = (await _store.entries.readAll()).last;
      await _store.expiries.nameTakenOff(line.id!, on, _change());
      await _store.moving.undo(batch, _change());
      final entry = (await _store.entries.readAll()).single;
      expect(entry.id, line.id);
      expect(entry.expiresOn, isNull);
    });

    test('what was gone where nothing came from it stays gone', () async {
      final card = await _card();
      await _add(_paid(-300, today.addDays(-19), account: card));
      final batch = await _save(_file(_former(), _choices()));
      await _add(
        Payment(
          accountId: card,
          day: today.addDays(-9),
          amount: _euros(2000),
          splits: [Split(amount: _euros(2000), categoryId: _salary)],
          expiresOn: today.addDays(-8),
        ),
      );
      await _add(
        Payment(
          accountId: card,
          day: today.addDays(-5),
          amount: _euros(700),
          splits: [Split(amount: _euros(700), categoryId: _salary)],
          expiresOn: today.addDays(-4),
        ),
      );
      await _store.expiries.answer(
        card,
        today.addDays(-8),
        kept: _euros(0),
        note: 'Non utilisé à temps',
        change: _change(),
      );
      await _store.expiries.answer(
        card,
        today.addDays(-4),
        kept: _euros(700),
        until: today.addDays(9),
        note: 'Non utilisé à temps',
        change: _change(),
      );
      expect((await _balances())['Carte repas'], _euros(700));
      await _store.moving.undo(batch, _change());
      expect((await _balances())['Carte repas'], _euros(400));
      expect(await _passed(card), isEmpty);
    });

    test('what was gone at its last day is not when it never came', () async {
      final card = await _card();
      final batch = await _save(
        _file(
          _former([_row(.income, '2026-12-10', '180', on: 'cash')]),
          _choices(accounts: {'bank': _bank, 'cash': card}),
        ),
      );
      final dated = await _store.expiries.toDate(card, today: today);
      await _store.expiries.date(card, dated, _change());
      for (final one in await _passed(card)) {
        await _store.expiries.answer(
          card,
          one.on,
          kept: _euros(0),
          note: 'Non utilisé à temps',
          change: _change(),
        );
      }
      expect((await _balances())['Carte repas'], _euros(0));
      expect((await _store.moving.undo(batch, _change())).hasLost, isTrue);
      expect(await _store.entries.readAll(), isEmpty);
      expect((await _balances())['Carte repas'], _euros(0));
    });

    test('eng_043_v_25', () async {
      final card = await _card();
      for (final (before, minor) in [(9, 2000), (5, 700)]) {
        await _add(
          Payment(
            accountId: card,
            day: today.addDays(-before),
            amount: _euros(minor),
            splits: [Split(amount: _euros(minor), categoryId: _salary)],
            expiresOn: today.addDays(1 - before),
          ),
        );
      }
      await _store.expiries.answer(
        card,
        today.addDays(-8),
        kept: _euros(0),
        note: 'Non utilisé à temps',
        change: _change(),
      );
      await _store.expiries.answer(
        card,
        today.addDays(-4),
        kept: _euros(700),
        until: today.addDays(9),
        note: 'Non utilisé à temps',
        change: _change(),
      );
      final before = await _store.entries.readAll();
      expect((await _balances())['Carte repas'], _euros(700));
      final batch = await _save(
        _file(
          _former([_row(.income, '2026-11-02', '180', on: 'cash')]),
          _choices(accounts: {'bank': _bank, 'cash': card}),
        ),
      );
      await _store.moving.undo(batch, _change());
      expect((await _balances())['Carte repas'], _euros(700));
      expect(await _passed(card), isEmpty);
      expect(
        {for (final one in await _store.entries.readAll()) one.id},
        {for (final one in before) one.id},
      );
    });

    test('a loan that was never in it stays settled', () async {
      final batch = await _save(
        _file(
          _former([_row(.expense, '2024-08-01', '12', category: 'sami')]),
          _choices(),
        ),
      );
      await _store.loans.start('Sami', _euros(1000), today, _change());
      await _store.loans.start('Sami', _euros(-200), today, _change());
      final sami = (await _store.loans.watch(today).first).singleWhere(
        (one) => one.name == 'Sami',
      );
      await _store.loans.settle(sami.personId, sami.currency, _change());
      expect((await _store.moving.undo(batch, _change())).hasLost, isFalse);
      expect(
        (await _store.loans.watch(today).first)
            .singleWhere((one) => one.name == 'Sami')
            .trail
            .now,
        _euros(0),
      );
    });

    test('is no statement of a bank', () async {
      final batch = await _save(_file(_former(), _choices()));
      expect(await _store.imports.watch().first, isEmpty);
      final before = await wholeOf(_db);
      await _store.imports.undo(batch, _change(), evenReconciled: true);
      await expectAs(_db, before);
    });

    test('a statement that completed it comes out first', () async {
      final batch = await _save(_file(_former(), _choices()));
      final statement = await _statement(-1800, 'CB CHEZ LEA');
      await expectLater(
        _store.moving.undo(batch, _change()),
        throwsA(isA<MovingHeld>()),
      );
      await _store.imports.undo(statement, _change(), evenReconciled: true);
      await _store.moving.undo(batch, _change());
      expect(await _store.entries.readAll(), isEmpty);
    });

    test('a statement of before waits for it', () async {
      final statement = await _statement(-1234, 'CB AILLEURS');
      final batch = await _save(_file(_former(), _choices()));
      await expectLater(
        _store.imports.undo(statement, _change()),
        throwsA(isA<MovingHeld>()),
      );
      await _store.moving.undo(batch, _change());
      await _store.imports.undo(statement, _change());
      expect(await _store.entries.readAll(), isEmpty);
    });
  });

  test('an entry that was taken out can come back', () async {
    final was = await _add(_paid(-999, today.addDays(-3)));
    final file = _file(
      FormerLedger(
        accounts: _former().accounts,
        categories: _former().categories,
        rows: [_row(.expense, '$today', '5')],
      ),
      _choices(),
    );
    final before = await wholeOf(_db);
    final batch = await _save(file);
    expect(
      [for (final one in await _store.moving.takenOut(batch)) one.id],
      [was],
    );
    expect((await _balances())['Banque'], _euros(-500));
    await _store.moving.bringBack(was, _change());
    expect(await _store.moving.takenOut(batch), isEmpty);
    // The account starts earlier, or the entry would be in no balance.
    expect((await _balances())['Banque'], _euros(-1499));
    await _store.moving.undo(batch, _change());
    await expectAs(_db, before);
  });

  test(
    'what was taken out is told whole, but not what is in the file',
    () async {
      await _add(_paid(-1800, Day(2026, 12, 10), payee: 'Chez Léa'));
      final moved = await _add(
        Transfer(
          fromId: _bank,
          toId: _other,
          day: Day(2026, 12, 9),
          sent: _euros(100),
          received: _euros(100),
        ),
      );
      final bought = await _add(
        Payment(
          accountId: _bank,
          day: Day(2026, 12, 8),
          amount: _euros(-900),
          splits: [Split(amount: _euros(-900), categoryId: _groceries)],
          cover: (accountId: _other, amount: _euros(300)),
        ),
      );
      final was = [
        for (final id in [moved, bought]) await _store.entries.read(id),
      ];
      final batch = await _save(_file(_former(), _choices()));
      final found = await _store.moving.takenOut(batch);
      expect([for (final one in found) one.id], [moved, bought]);
      expect((found.first as Transfer).toId, _other);
      expect((found.last as Payment).cover?.amount, _euros(300));
      expect((found.last as Payment).amount, (was.last! as Payment).amount);
      // One that came back and that the user deleted is theirs to find again.
      await _store.moving.bringBack(moved, _change());
      await _store.entries.delete(moved, _change());
      expect(
        [for (final one in await _store.moving.takenOut(batch)) one.id],
        [bought],
      );
    },
  );

  test('what is older than the life of now teaches nothing', () async {
    final more = [
      for (var i = 1; i < 9; i++)
        _row(.expense, '2024-03-0$i', '3', category: 'garden', text: 'ZIRKO'),
    ];
    Future<Map<String, Map<String, int>>> hits() => _db.wordHits({'ZIRKO'});
    final batch = await _save(_file(_former(more), _choices()));
    expect(await hits(), isNotEmpty);
    await _store.moving.undo(batch, _change());
    await _save(_file(_former(more), _choices(habitsSince: Day(2024, 3, 9))));
    expect(await hits(), isEmpty);
  });
}

const SeriesFacts _bill = (
  kind: .bill,
  name: 'Panier',
  categoryId: null,
  isAutopay: false,
  noticeDays: null,
  commitmentEndsOn: null,
  plannedEndOn: null,
  isReminderOn: true,
  leadDays: 3,
  isCountedOn: true,
  isEstimateCounted: true,
  isUseAsked: false,
);

Agreed _agreed(Day first) => (
  first: first,
  recurrence: Monthly(day: first.day),
  price: _euros(1800),
  accountId: _bank,
  toAccountId: null,
  payee: 'Chez Léa',
  isAmountVariable: false,
  careful: null,
  isChargeUnknown: false,
  trial: null,
);

/// A card whose money must be used by the day after it came.
Future<String> _card() async => await _store.accounts.save(
  Account(
    name: 'Carte repas',
    type: .current,
    country: 'FR',
    opening: _euros(0),
    openingDay: today.addDays(-20),
    limits: const AccountLimits(
      expiry: ExpiresAfter(1, ExpiryUnit.day),
      beyond: .stop,
    ),
  ),
  _change(),
);

/// What is past its last day and still there on the account [id].
Future<List<LeftUntil>> _passed(String id) async =>
    (await _store.accounts.watchLimited(today).first)
        .singleWhere((one) => one.account.id == id)
        .days
        .passed;

Future<String> _pocket() async => await _store.accounts.save(
  Account(
    name: 'Ma poche',
    type: .cash,
    country: 'FR',
    opening: _euros(10000),
    openingDay: today.addDays(-20),
  ),
  _change(),
);

/// A statement of the bank with one line, on 10 December.
Future<String> _statement(
  int minor,
  String label, {
  String? file,
  int? more,
}) async {
  final verdicts = await _store.imports.judge(_bank, [
    for (final (at, amount) in [minor, ?more].indexed)
      StatementLine(
        line: at + 1,
        day: Day(2026, 12, 10),
        amount: _euros(amount),
        label: at == 0 ? label : 'CB CHEZ LEA',
      ),
  ]);
  return await _store.imports.save(
    StatementImport(
      accountId: _bank,
      fileName: 'releve.csv',
      sha256: file ?? label,
      lines: [
        for (final seen in verdicts)
          (
            seen: seen,
            choice: switch (seen) {
              KnownLine() => null,
              MergeLine(:final entry) => CompleteEntry(entry.id),
              _ => const CreateEntry(),
            },
          ),
      ],
    ),
    _change(),
  );
}
