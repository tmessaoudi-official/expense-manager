import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';
import 'whole.dart';

/// The accounts checked once a month (`LED-022`).
final Currency _eur = Currency.of('EUR');
final Currency _usd = Currency.of('USD');
Money _euros(int minor) => Money(minor, _eur);
Day _day(int day) => Day(2026, 12, day);

late StoreDatabase _db;
late Store _store;
late String _bank;
late String _cash;
var _minute = 1;
Change _change() => changeAt(_minute++);

Future<String> _account(
  String name,
  int opening, {
  AccountType type = AccountType.current,
  bool isOpeningKnown = true,
}) => _store.accounts.save(
  Account(
    name: name,
    type: type,
    country: 'FR',
    opening: _euros(opening),
    openingDay: _day(1),
    isOpeningKnown: isOpeningKnown,
  ),
  _change(),
);

Payment _paid(int minor, int day, {String? account, String? id}) => Payment(
  id: id,
  accountId: account ?? _bank,
  day: _day(day),
  amount: _euros(minor),
  splits: [Split(amount: _euros(minor))],
);

Future<String> _save(Entry entry) async =>
    (await _store.entries.save([entry], _change())).single;

Future<String> _pay(int minor, int day, {String? account}) =>
    _save(_paid(minor, day, account: account));

Future<AccountBalance> _held([String? account]) async =>
    (await _store.accounts.balancesOn(today))
        .singleWhere((held) => held.account.id == (account ?? _bank));

Future<EntryStatus> _status(String id) async => (await (_db.select(
  _db.transactionTable,
)..where((row) => row.id.equals(id))).getSingle()).status;

Future<Checked> _same(int shown, {String? account, Change? change}) => _store
    .checks
    .same(account ?? _bank, shown: _euros(shown), change: change ?? _change());

Future<Checked> _difference(
  int day, {
  required int stated,
  required int gap,
  Set<String> without = const {},
}) => _store.checks.difference(
  _bank,
  day: _day(day),
  stated: _euros(stated),
  gap: _euros(gap),
  without: without,
  language: 'fr',
  change: _change(),
);

Future<List<Payment>> _gaps() async {
  final category = (await _store.categories.watch().first)
      .where((one) => one.system == SystemCategory.unexplained)
      .firstOrNull;
  return [
    for (final one in await _store.entries.readAll())
      if (one case Payment(splits: [Split(:final categoryId?)])
          when categoryId == category?.id)
        one,
  ];
}

Future<Map<String, CheckState>> _states(Day on) async => {
  for (final one in await _store.checks.on(on))
    one.held.account.name: one.state,
};

void main() {
  setUp(() async {
    _db = StoreDatabase(NativeDatabase.memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _change());
    _bank = await _account('Banque', 100000);
    _cash = await _account('Caisse', 5000, type: AccountType.cash);
  });

  group('where an account is', () {
    final next = Day(2027, 1, 5);

    test('moved, and nothing confirmed it', () async {
      expect(await _states(next), {
        'Banque': CheckState.still,
        'Caisse': CheckState.still,
      });
      await _pay(-500, 20);
      expect(await _states(next), {
        'Banque': CheckState.toCheck,
        'Caisse': CheckState.still,
      });
      await _same(99500);
      expect((await _states(next))['Banque'], CheckState.still);
      // Of this month, and of the one that it closes.
      expect((await _states(today))['Banque'], CheckState.checked);
    });

    test('says when it was checked last', () async {
      Future<Day?> last() async =>
          (await _store.checks.on(next))
              .firstWhere((one) => one.held.account.id == _cash)
              .checkedOn;
      expect(await last(), _day(1));
      await _same(5000, account: _cash);
      expect(await last(), today);
    });

    test('what a count did not see is a movement, whatever its day', () async {
      await _same(5000, account: _cash);
      await _pay(-100, 20, account: _cash);
      expect((await _states(next))['Caisse'], CheckState.toCheck);
    });

    test('what a count found, or added, is none', () async {
      await _pay(-100, 20, account: _cash);
      await _store.counts.save(
        _cash,
        counted: _euros(4000),
        expected: _euros(4900),
        change: _change(),
      );
      expect((await _states(next))['Caisse'], CheckState.still);
    });

    test('what the opening balance holds is no movement', () async {
      await _save(
        Payment(
          accountId: _bank,
          day: Day(2026, 11, 30),
          amount: _euros(-700),
          splits: [Split(amount: _euros(-700))],
        ),
      );
      expect((await _states(next))['Banque'], CheckState.still);
    });

    test('history, and what is to come, are no movement', () async {
      await _pay(-700, 2);
      await _pay(-700, 31);
      expect(
        (await _states(Day(2027, 1, 30)))['Banque'],
        CheckState.toCheck,
        reason: 'the one of the 31st came',
      );
      expect((await _states(_day(30)))['Banque'], CheckState.checked);
      await _store.entries.delete(
        (await _store.entries.readAll()).last.id!,
        _change(),
      );
      expect((await _states(next))['Banque'], CheckState.still);
    });

    test('a statement that holds no more is to be checked', () async {
      final id = await _pay(-500, 20);
      await _same(99500);
      await _store.entries.delete(id, _change(), evenReconciled: true);
      expect((await _states(today))['Banque'], CheckState.toCheck);
    });

    // A count that does not hold any more.
    test('eng_044_v_10', () async {
      Future<CheckState?> cash() async => (await _states(next))['Caisse'];
      final older = await _pay(-500, 2, account: _cash);
      await _store.counts.save(
        _cash,
        counted: _euros(4300),
        expected: _euros(4500),
        change: changeAt(_minute++, on: Day(2027, 1, 4)),
      );
      expect(await cash(), CheckState.checked);
      // A word more changes nothing of what was counted.
      await _store.entries.save([
        Payment(
          id: older,
          accountId: _cash,
          day: _day(2),
          amount: _euros(-500),
          note: 'Pain',
          splits: [Split(amount: _euros(-500))],
        ),
      ], _change());
      expect(await cash(), CheckState.checked);
      await _save(_paid(-900, 2, account: _cash, id: older));
      expect(await cash(), CheckState.toCheck);
      expect((await _states(Day(2027, 2, 5)))['Caisse'], CheckState.toCheck);
      await _save(_paid(-500, 2, account: _cash, id: older));
      expect(await cash(), CheckState.checked);
      await _store.entries.delete(older, _change());
      expect(await cash(), CheckState.toCheck);
    });

    test('a count that held a forgotten expense still holds', () async {
      await _store.counts.save(
        _cash,
        counted: _euros(4300),
        expected: _euros(5000),
        change: changeAt(_minute++, on: Day(2027, 1, 4)),
      );
      final forgotten = _paid(-200, 20, account: _cash);
      final held = (await _store.counts.explainedBy(forgotten)).single;
      await _save(forgotten);
      await _store.counts.explain(held, _change());
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      // What is bought after the count was made is no part of it.
      await _save(
        Payment(
          accountId: _cash,
          day: Day(2027, 1, 4),
          amount: _euros(-100),
          splits: [Split(amount: _euros(-100))],
        ),
      );
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      // A count after that one knows what was found out of the first.
      await _store.counts.save(
        _cash,
        counted: _euros(4100),
        expected: _euros(4200),
        change: changeAt(_minute++, on: Day(2027, 1, 4)),
      );
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      final other = _paid(-50, 19, account: _cash);
      final first = (await _store.counts.explainedBy(other)).single;
      await _save(other);
      await _store.counts.explain(first, _change());
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
    });

    test('a count whose difference was deleted does not hold', () async {
      final id = await _store.counts.save(
        _cash,
        counted: _euros(4300),
        expected: _euros(5000),
        change: changeAt(_minute++, on: Day(2027, 1, 4)),
      );
      final row = await (_db.select(
        _db.cashCountTable,
      )..where((row) => row.id.equals(id))).getSingle();
      await _store.entries.delete(row.adjustmentTransactionId!, _change());
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
    });

    Payment bought(int minor, {String? id}) => Payment(
      id: id,
      accountId: _cash,
      day: Day(2027, 1, 4),
      amount: _euros(minor),
      splits: [Split(amount: _euros(minor))],
    );
    Future<void> count(int counted, int expected) => _store.counts.save(
      _cash,
      counted: _euros(counted),
      expected: _euros(expected),
      change: changeAt(_minute++, on: Day(2027, 1, 4)),
    );

    test('eng_044_v_11', () async {
      final older = await _pay(-900, 2, account: _cash);
      await count(4100, 4100);
      await _save(bought(-1000));
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      await _save(_paid(-500, 2, account: _cash, id: older));
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
      await _save(_paid(-900, 2, account: _cash, id: older));
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      await _store.entries.delete(older, _change());
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
    });

    test('eng_044_v_12', () async {
      await count(5000, 5000);
      final id = await _pay(-2000, 20, account: _cash);
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
      await _store.entries.delete(id, _change());
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      // Money that came in, as well.
      await _pay(2000, 20, account: _cash);
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
    });

    test('eng_044_v_13', () async {
      await count(5000, 5000);
      await _save(bought(2000));
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      final id = await _pay(-500, 20, account: _cash);
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
      await _store.entries.delete(id, _change());
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      await _pay(500, 20, account: _cash);
      await _save(bought(-1000));
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
    });

    test('what a purchase of that day explained hides nothing else', () async {
      await count(4300, 5000);
      final found = bought(-700);
      final held = (await _store.counts.explainedBy(found)).single;
      await _save(found);
      await _store.counts.explain(held, _change());
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      final id = await _pay(-500, 20, account: _cash);
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
      await _store.entries.delete(id, _change());
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
    });

    test('many purchases after a count are soon told', () async {
      await count(5000, 5000);
      for (var i = 0; i < 40; i++) {
        await _save(bought(-(1 << (i % 20)) - 1));
      }
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
    });

    test('an entry written while the clock was ahead is counted', () async {
      final ahead = DateTime.utc(2027, 6);
      await _store.entries.save([
        _paid(-500, 20, account: _cash),
      ], Change(at: ahead, today: Day(2027, 1, 3), newId: _change().newId));
      await count(4500, 4500);
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
    });

    test('a count of today takes the place of one of tomorrow', () async {
      await _store.counts.save(
        _cash,
        counted: _euros(5000),
        expected: _euros(5000),
        change: changeAt(_minute++, on: Day(2027, 1, 5)),
      );
      await _save(bought(-500));
      await count(4500, 4500);
      final west = Day(2027, 1, 4);
      expect(await _states(west), containsPair('Caisse', CheckState.checked));
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      final held = (await _store.accounts.balancesOn(next))
          .firstWhere((held) => held.account.id == _cash);
      expect(held.count?.counted, _euros(4500));
    });

    test('what a count of tomorrow added is not added twice', () async {
      // Counted after midnight, then again further west: it is the day before.
      await _store.counts.save(
        _cash,
        counted: _euros(4300),
        expected: _euros(5000),
        change: changeAt(_minute++, on: Day(2027, 1, 5)),
      );
      await _store.counts.save(
        _cash,
        counted: _euros(4300),
        expected: _euros(5000),
        change: changeAt(_minute++, on: Day(2027, 1, 4)),
      );
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
      await _store.counts.save(
        _cash,
        counted: _euros(4300),
        expected: _euros(3600),
        change: changeAt(_minute++, on: Day(2027, 1, 5)),
      );
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
    });

    test('what is planned for tomorrow is not in a count of today', () async {
      await count(5000, 5000);
      await _store.entries.save([
        Payment(
          accountId: _cash,
          day: Day(2027, 1, 5),
          amount: _euros(-500),
          splits: [Split(amount: _euros(-500))],
        ),
      ], changeAt(_minute++, on: Day(2027, 1, 4)));
      await count(5000, 5000);
      final row = (await _store.checks.on(Day(2027, 1, 5)))
          .firstWhere((one) => one.held.account.id == _cash);
      expect(row.agrees, isTrue);
    });

    test('eng_044_v_14', () async {
      await _store.entries.save([
        Payment(
          accountId: _cash,
          day: Day(2027, 1, 10),
          amount: _euros(-500),
          splits: [Split(amount: _euros(-500))],
        ),
      ], changeAt(_minute++, on: Day(2027, 1, 4)));
      await count(5000, 5000);
      await _store.counts.save(
        _cash,
        counted: _euros(5000),
        expected: _euros(5000),
        change: changeAt(_minute++, on: Day(2027, 1, 5)),
      );
      for (final day in [Day(2027, 1, 5), Day(2027, 1, 10)]) {
        final row = (await _store.checks.on(day))
            .firstWhere((one) => one.held.account.id == _cash);
        expect(row.agrees, isTrue, reason: '$day');
      }
    });

    test('more than the difference is to be checked', () async {
      await count(4300, 5000);
      final found = _paid(-700, 21, account: _cash);
      final held = (await _store.counts.explainedBy(found)).single;
      await _save(found);
      await _store.counts.explain(held, _change());
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      await _pay(-100, 20, account: _cash);
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
    });

    test('a count dated long after today counts for nothing', () async {
      await _store.counts.save(
        _cash,
        counted: _euros(5000),
        expected: _euros(5000),
        change: changeAt(_minute++, on: Day(2027, 3, 1)),
      );
      final row = (await _store.checks.on(next))
          .firstWhere((one) => one.held.account.name == 'Caisse');
      expect(row.checkedOn, _day(1));
      await _pay(-500, 20, account: _cash);
      expect(await _states(next), containsPair('Caisse', CheckState.toCheck));
      await count(4500, 4500);
      expect(await _states(next), containsPair('Caisse', CheckState.checked));
      // A journey west is another matter: it is the day before.
      expect(
        await _states(Day(2027, 1, 3)),
        containsPair('Caisse', CheckState.checked),
      );
    });

    test('nor does a statement', () async {
      await _pay(-500, 20);
      await _store.accounts.reconcile(
        _bank,
        day: Day(2027, 3, 1),
        stated: _euros(99500),
        change: changeAt(_minute++, on: Day(2027, 3, 1)),
      );
      await _pay(-500, 21);
      expect(await _states(next), containsPair('Banque', CheckState.toCheck));
    });

    test('what only a statement ahead confirmed is to be checked', () async {
      await _pay(-500, 20);
      await _store.accounts.reconcile(
        _bank,
        day: Day(2027, 3, 1),
        stated: _euros(99500),
        change: changeAt(_minute++, on: Day(2027, 3, 1)),
      );
      expect(await _states(next), containsPair('Banque', CheckState.toCheck));
      await _store.checks.same(
        _bank,
        shown: _euros(99500),
        change: changeAt(_minute++, on: next),
      );
      expect(await _states(next), containsPair('Banque', CheckState.checked));
    });

    test('what only a statement ahead confirmed waits for another', () async {
      final id = await _save(
        Payment(
          accountId: _bank,
          day: Day(2027, 2, 15),
          amount: _euros(-500),
          splits: [Split(amount: _euros(-500))],
        ),
      );
      await _store.accounts.reconcile(
        _bank,
        day: Day(2027, 3, 1),
        stated: _euros(99500),
        change: changeAt(_minute++, on: Day(2027, 3, 1)),
      );
      final done = await _same(100000);
      expect(await _status(id), isNot(EntryStatus.reconciled));
      final later = (await _store.accounts.balancesOn(Day(2027, 2, 15)))
          .firstWhere((held) => held.account.id == _bank);
      expect(later.agrees, isTrue);
      await _store.checks.undo(done, _change());
      expect(await _status(id), EntryStatus.reconciled);
      // Nor is one that was changed meanwhile.
      final again = await _same(100000);
      await _save(
        Payment(
          id: id,
          accountId: _bank,
          day: Day(2027, 2, 15),
          amount: _euros(-600),
          splits: [Split(amount: _euros(-600))],
        ),
      );
      await _store.checks.undo(again, _change());
      expect(await _status(id), isNot(EntryStatus.reconciled));
    });

    test('a statement dated after today gives way to one of today', () async {
      await _store.accounts.reconcile(
        _bank,
        day: Day(2027, 3, 1),
        stated: _euros(100000),
        change: changeAt(_minute++, on: Day(2027, 3, 1)),
      );
      final id = await _pay(-500, 20);
      await expectLater(
        _store.accounts.reconcile(
          _bank,
          day: _day(21),
          stated: _euros(99500),
          change: changeAt(_minute++, on: Day(2027, 3, 1)),
        ),
        throwsArgumentError,
      );
      final done = await _same(99500);
      expect((await _held()).statement?.day, today);
      expect(await _status(id), EntryStatus.reconciled);
      await _store.checks.undo(done, _change());
      expect((await _held()).statement?.day, Day(2027, 3, 1));
      expect(await _status(id), EntryStatus.pending);
    });

    test('one that is closed is not there', () async {
      await _store.accounts.archive(_cash, _change());
      expect((await _states(next)).keys, ['Banque']);
    });
  });

  group('the bank says the same', () {
    test('is a statement of today', () async {
      final id = await _pay(-500, 20);
      final done = await _same(99500);
      expect(done.confirmed, 1);
      expect(await _status(id), EntryStatus.reconciled);
      expect((await _held()).statement, (day: today, balance: _euros(99500)));
    });

    test('writes nothing once the account moved', () async {
      await _pay(-500, 20);
      final before = await wholeOf(_db);
      await expectLater(_same(100000), throwsA(isA<BalanceMoved>()));
      await expectLater(
        _same(4000, account: _cash),
        throwsA(isA<BalanceMoved>()),
      );
      await expectAs(_db, before);
    });

    test('undone, leaves all as it was', () async {
      final first = await _pay(-500, 10);
      await _store.accounts.reconcile(
        _bank,
        day: _day(12),
        stated: _euros(99500),
        change: _change(),
      );
      await _pay(-250, 20);
      await _save(
        Transfer(
          fromId: _bank,
          toId: _cash,
          day: _day(21),
          sent: _euros(1000),
          received: _euros(1000),
        ),
      );
      final before = await wholeOf(_db);
      final done = await _same(98250);
      expect(done.confirmed, 2);
      await _store.checks.undo(done, _change());
      await expectAs(_db, before);
      expect(await _status(first), EntryStatus.reconciled);

      final counted = await _same(6000, account: _cash);
      expect((await _held(_cash)).count?.counted, _euros(6000));
      await _store.checks.undo(counted, _change());
      await expectAs(_db, before);
    });

    test('undone, leaves what was changed since', () async {
      final kept = await _pay(-500, 20);
      final changed = await _pay(-300, 20);
      final done = await _same(99200);
      await _store.entries.save(
        [_paid(-350, 20, id: changed)],
        _change(),
        evenReconciled: true,
      );
      await _store.checks.undo(done, _change());
      expect(await _status(kept), EntryStatus.pending);
      final now = (await _store.entries.read(changed))! as Payment;
      expect((now.amount, now.status), (_euros(-350), EntryStatus.pending));
      expect((await _held()).statement, isNull);
    });

    test('undone, frees one whose words alone were changed since', () async {
      final id = await _pay(-500, 20);
      final done = await _same(99500);
      await _store.entries.save(
        [
          Payment(
            id: id,
            accountId: _bank,
            day: _day(20),
            amount: _euros(-500),
            note: 'Pain',
            splits: [Split(amount: _euros(-500))],
          ),
        ],
        _change(),
        evenReconciled: true,
      );
      expect(await _status(id), EntryStatus.reconciled);
      await _store.checks.undo(done, _change());
      expect(await _status(id), EntryStatus.pending);
      expect((await _store.entries.read(id))!.note, 'Pain');
      expect((await _held()).agrees, isTrue);
    });

    test('is not undone under another statement', () async {
      final id = await _pay(-500, 20);
      final done = await _same(99500);
      await _pay(-100, 22);
      await _same(99400);
      final before = await wholeOf(_db);
      await expectLater(
        _store.checks.undo(done, _change()),
        throwsA(isA<BalanceMoved>()),
      );
      await expectAs(_db, before);
      expect(await _status(id), EntryStatus.reconciled);
    });

    test('undone, a guess follows its rate again', () async {
      Future<void> rate(int day, String value) => _store.rates.keep([
        DatedRate(
          day: _day(day),
          rate: FxRate(
            base: _eur,
            quote: _usd,
            value: Decimal.parse(value),
            day: _day(day),
            provider: FxProvider.ecb,
          ),
        ),
      ], _change());
      await rate(4, '1.25');
      final (:amount, :foreign, rate: _) = estimate(
        Money(-1000, _usd),
        _eur,
        rates: await _store.rates.on(_day(5)),
        day: _day(5),
      );
      final id = await _save(
        Payment(
          accountId: _bank,
          day: _day(5),
          amount: amount,
          foreign: foreign,
          splits: [Split(amount: amount)],
        ),
      );
      final before = await wholeOf(_db);
      var done = await _same(99200);
      await _store.checks.undo(done, _change());
      await expectAs(_db, before);

      done = await _same(99200);
      await rate(5, '2');
      expect((await _held()).balance, _euros(99200));
      await _store.checks.undo(done, _change());
      expect((await _held()).balance, _euros(99500));
      final read = (await _store.entries.read(id))! as Payment;
      expect(read.foreign!.status, FxStatus.estimated);
      expect(read.splits.single.amount, _euros(-500));
    });
  });

  group('what nobody can explain', () {
    test('is one entry of the day of the statement, which holds it', () async {
      final id = await _pay(-500, 10);
      final later = await _pay(-900, 20);
      await _difference(15, stated: 97500, gap: -2000);
      final gap = (await _gaps()).single;
      expect(gap.amount, _euros(-2000));
      expect(gap.day, _day(15));
      expect(gap.status, EntryStatus.reconciled);
      expect(await _status(id), EntryStatus.reconciled);
      expect(await _status(later), EntryStatus.pending);
      final held = await _held();
      expect(held.statement, (day: _day(15), balance: _euros(97500)));
      expect(held.agrees, isTrue);
      expect(held.balance, _euros(96600));
      expect(await _store.health.check(), isEmpty);
    });

    test('leaves out what the statement does not hold yet', () async {
      final without = await _pay(-900, 10);
      await _difference(15, stated: 101000, gap: 1000, without: {without});
      expect((await _gaps()).single.amount, _euros(1000));
      expect(await _status(without), EntryStatus.pending);
    });

    test('is neither spent nor earned', () async {
      await _difference(15, stated: 98000, gap: -2000);
      final months = await _store.months
          .watch(
            first: const Month(2026, 12),
            last: const Month(2026, 12),
            until: today,
          )
          .first;
      final result = months.results[(const Month(2026, 12), 'EUR')]!;
      expect(result.unexplained, _euros(-2000));
      expect(result.all.moneyOut, _euros(0));
    });

    test('writes nothing when the gap is another one', () async {
      await _pay(-500, 10);
      final before = await wholeOf(_db);
      await expectLater(
        _difference(15, stated: 97500, gap: -2500),
        throwsA(isA<BalanceMoved>()),
      );
      await expectLater(
        _difference(15, stated: 99500, gap: -1),
        throwsA(isA<BalanceMoved>()),
      );
      await expectLater(
        _difference(15, stated: 99500, gap: 0),
        throwsA(isA<BalanceMoved>()),
      );
      await expectAs(_db, before);
      expect((await _held()).statement, isNull);
    });

    for (final (status, amount) in [
      (FxStatus.unconverted, 0),
      (FxStatus.estimated, -800),
    ]) {
      test('may be an amount that is not sure: ${status.name}', () async {
        final id = await _save(
          Payment(
            accountId: _bank,
            day: _day(10),
            amount: _euros(amount),
            foreign: ForeignAmount(
              original: Money(-1000, _usd),
              status: status,
              source: status == FxStatus.estimated ? FxSource.user : null,
              rate: status == FxStatus.estimated ? Decimal.parse('0.8') : null,
              rateDay: status == FxStatus.estimated ? _day(10) : null,
            ),
            splits: [Split(amount: _euros(amount))],
          ),
        );
        final before = await wholeOf(_db);
        await expectLater(
          _difference(15, stated: 98000, gap: -2000 - amount),
          throwsA(isA<BalanceMoved>()),
        );
        await expectAs(_db, before);
        // The statement does not hold it: it cannot be that.
        await _difference(15, stated: 98000, gap: -2000, without: {id});
        expect((await _gaps()).single.amount, _euros(-2000));
      });
    }

    test('is for an account whose first balance is known', () async {
      final bank = _bank;
      _bank = await _account('Autre', 0, isOpeningKnown: false);
      await expectLater(
        _difference(15, stated: 2000, gap: 2000),
        throwsArgumentError,
      );
      _bank = bank;
    });

    test('goes with the statement when it is undone', () async {
      await _pay(-500, 10);
      await _difference(5, stated: 98000, gap: -2000);
      final before = await wholeOf(_db);
      final done = await _difference(15, stated: 97000, gap: -500);
      await _store.checks.undo(done, _change());
      await expectAs(_db, before);
      expect((await _gaps()).single.amount, _euros(-2000));
    });

    test('there is one category for all of them', () async {
      await _difference(5, stated: 98000, gap: -2000);
      await _difference(15, stated: 97000, gap: -1000);
      final all = await _db.select(_db.categoryTable).get();
      final own = all.singleWhere(
        (row) => row.systemKey == SystemCategory.unexplained,
      );
      expect(own.nameKey, unexplainedCategory.key);
      expect(await _gaps(), hasLength(2));
    });
  });

  group('an entry that the difference may have held', () {
    Future<List<ExplainedCount>> asked(Entry entry) =>
        _store.counts.explainedBy(entry);

    setUp(() async => await _difference(15, stated: 98000, gap: -2000));

    for (final (what, minor, left) in [
      ('a part', -500, -1500),
      ('all', -2000, null),
    ]) {
      test('takes $what of it, and is on the statement', () async {
        final entry = _paid(minor, 12);
        final count = (await asked(entry)).single;
        expect(count.isStatement, isTrue);
        expect((count.day, count.accountName), (_day(15), 'Banque'));
        expect((count.gap, count.left), (_euros(-2000), _euros(left ?? 0)));
        final before = await wholeOf(_db);

        final id = await _save(entry);
        await _store.counts.explain(count, _change(), by: id);
        expect(
          [for (final one in await _gaps()) one.amount],
          [if (left != null) _euros(left)],
        );
        expect(await _status(id), EntryStatus.reconciled);
        final held = await _held();
        expect((held.balance, held.agrees), (_euros(98000), true));

        await _store.entries.delete(id, _change(), evenReconciled: true);
        await _store.counts.unexplain(count, _change());
        await expectAs(_db, before);
        expect((await _held()).agrees, isTrue);
      });
    }

    test('is not asked when it cannot hold it', () async {
      expect(await asked(_paid(-2001, 12)), isEmpty, reason: 'more');
      expect(await asked(_paid(500, 12)), isEmpty, reason: 'other side');
      expect(await asked(_paid(-500, 16)), isEmpty, reason: 'later');
      expect(await asked(_paid(-500, 12, account: _cash)), isEmpty);
      final id = await _pay(-500, 12);
      expect(await asked(_paid(-500, 12, id: id)), isEmpty, reason: 'there');
    });

    test('must be said, for the statement to hold it', () async {
      final count = (await asked(_paid(-500, 12))).single;
      await expectLater(
        _store.counts.explain(count, _change()),
        throwsArgumentError,
      );
    });

    test('a fee counts, and is on the statement too', () async {
      final entry = Payment(
        accountId: _bank,
        day: _day(12),
        amount: _euros(-500),
        splits: [Split(amount: _euros(-500))],
        fees: [Fee(accountId: _bank, amount: _euros(30))],
      );
      final count = (await asked(entry)).single;
      expect(count.left, _euros(-1470));
      final id = await _save(entry);
      await _store.counts.explain(count, _change(), by: id);
      final held = await _held();
      expect((held.balance, held.agrees), (_euros(98000), true));
    });

    test('a side of a transfer does, and the other side waits', () async {
      final entry = Transfer(
        fromId: _bank,
        toId: _cash,
        day: _day(12),
        sent: _euros(700),
        received: _euros(700),
      );
      final count = (await asked(entry)).single;
      final id = await _save(entry);
      await _store.counts.explain(count, _change(), by: id);
      final row = await (_db.select(
        _db.transactionTable,
      )..where((row) => row.id.equals(id))).getSingle();
      expect(await _status(row.id), isNot(await _status(row.transferPeerId!)));
      expect((await _held()).agrees, isTrue);
      expect((await _held()).balance, _euros(98000));
    });

    test('its check is not undone under what was said since', () async {
      await _pay(-100, 20);
      final done = await _difference(21, stated: 97000, gap: -900);
      final entry = _paid(-200, 21);
      final count = (await asked(entry)).single;
      // The older one comes first.
      expect(count.day, _day(21));
      final id = await _save(entry);
      await _store.counts.explain(count, _change(), by: id);
      final before = await wholeOf(_db);
      await expectLater(
        _store.checks.undo(done, _change()),
        throwsA(isA<BalanceMoved>()),
      );
      await expectAs(_db, before);
    });
  });
}
