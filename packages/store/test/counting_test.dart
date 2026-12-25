import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// Counting a cash account (`LED-010` acceptance 2, `ENG-007` rule 5).
late StoreDatabase _db;
late Store _store;
late String _cash;
int _minute = 0;

Change _change() => changeAt(++_minute);
Money _dinars(int minor) => Money(minor, Currency.of('TND'));

Future<String> _account({
  AccountType type = AccountType.cash,
  int opening = 50000,
  bool isOpeningKnown = true,
}) => _store.accounts.save(
  Account(
    name: 'Caisse',
    type: type,
    country: 'TN',
    opening: _dinars(opening),
    openingDay: today.addDays(-20),
    isOpeningKnown: isOpeningKnown,
  ),
  _change(),
);

Future<String> _pay(int minor, {Day? day, ForeignAmount? foreign}) async =>
    (await _store.entries.save([
      Payment(
        accountId: _cash,
        day: day ?? today,
        amount: _dinars(minor),
        splits: [Split(amount: _dinars(minor))],
        foreign: foreign,
      ),
    ], _change())).single;

Future<AccountBalance> _held([String? account]) async =>
    (await _store.accounts.watchBalances(today).first).singleWhere(
      (held) => held.account.id == (account ?? _cash),
    );

Future<void> _count(int counted, {int? expected, String? account}) async =>
    await _store.counts.save(
      account ?? _cash,
      counted: _dinars(counted),
      expected: _dinars(expected ?? (await _held(account)).balance.minor),
      change: _change(),
    );

Future<List<CashCountRow>> _rows() => _db.select(_db.cashCountTable).get();

Future<List<Entry>> _entries() => _store.entries.watchLatest(limit: 99).first;

void main() {
  setUp(() async {
    _db = StoreDatabase(NativeDatabase.memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _change());
    _cash = await _account();
  });

  // Vector 3 of ENG-007.
  test('less than expected goes to untracked cash', () async {
    await _pay(-6500);
    expect((await _held()).balance, _dinars(43500));
    await _count(40000);

    final untracked = (await _store.categories.watch().first).singleWhere(
      (category) => category.system == SystemCategory.untrackedCash,
    );
    final made = (await _entries()).first as Payment;
    expect(made.amount, _dinars(-3500));
    expect(made.day, today);
    expect(made.splits.single.categoryId, untracked.id);
    expect(made.splits.single.amount, _dinars(-3500));

    final row = (await _rows()).single;
    expect(row.accountId, _cash);
    expect(row.countedOn, today);
    expect((row.countedMinor, row.expectedMinor), (40000, 43500));
    expect(row.adjustmentTransactionId, made.id);

    final held = await _held();
    expect(held.balance, _dinars(40000));
    expect(held.count?.day, today);
    expect(held.count?.counted, _dinars(40000));
  });

  test('more than expected comes in', () async {
    await _count(52000);
    expect(((await _entries()).single as Payment).amount, _dinars(2000));
    expect((await _held()).balance, _dinars(52000));
  });

  test('a count that agrees is kept, and makes no transaction', () async {
    await _count(50000);
    expect(await _entries(), isEmpty);
    expect((await _rows()).single.adjustmentTransactionId, isNull);
    expect((await _held()).count?.counted, _dinars(50000));
  });

  test('nothing in the pocket can be counted too', () async {
    await _count(0);
    expect((await _held()).balance, _dinars(0));
    expect((await _held()).count?.counted, _dinars(0));
  });

  test('an account below zero is brought up to what is there', () async {
    await _pay(-60000);
    await _count(1000);
    expect(((await _entries()).first as Payment).amount, _dinars(11000));
    expect((await _held()).balance, _dinars(1000));
  });

  test('what is dated after today is not in the count', () async {
    await _pay(-7000, day: today.addDays(1));
    await _count(50000);
    expect(await _entries(), hasLength(1));
  });

  test('what the user did not see changed is not counted', () async {
    await _pay(-6500);
    await expectLater(
      _count(40000, expected: 50000),
      throwsA(isA<BalanceMoved>()),
    );
    expect(await _rows(), isEmpty);
    expect(await _entries(), hasLength(1));
    expect((await _held()).count, isNull);
  });

  test('only cash is counted, in its own currency, from zero up', () async {
    final bank = await _account(type: AccountType.current);
    await expectLater(_count(10, account: bank), throwsArgumentError);
    await expectLater(_count(-1), throwsArgumentError);
    await expectLater(_count(largestAmount + 1), throwsArgumentError);
    await expectLater(
      _store.counts.save(
        _cash,
        counted: Money(100, Currency.of('EUR')),
        expected: _dinars(50000),
        change: _change(),
      ),
      throwsArgumentError,
    );
    expect(await _rows(), isEmpty);
    expect(await _entries(), isEmpty);
  });

  // The clock was ahead when it was made. A line of today is then before its
  // opening balance, and would change nothing.
  test('a count that cannot come out right writes nothing', () async {
    final later = await _store.accounts.save(
      Account(
        name: 'Plus tard',
        type: AccountType.cash,
        country: 'TN',
        opening: _dinars(9000),
        openingDay: today.addDays(1),
      ),
      _change(),
    );
    await expectLater(_count(5000, account: later), throwsStateError);
    expect(await _rows(), isEmpty);
    expect(await _entries(), isEmpty);
  });

  // What was counted or stated is a figure in the currency the account had.
  for (final type in [AccountType.cash, AccountType.current]) {
    test('the currency is fixed once a ${type.name} account agreed', () async {
      final id = await _account(type: type);
      expect(await _store.accounts.isCurrencyFixed(id), isFalse);
      if (type == AccountType.cash) {
        await _count(50000, account: id);
      } else {
        await _store.accounts.reconcile(
          id,
          day: today,
          stated: _dinars(50000),
          change: _change(),
        );
      }
      expect(await _entries(), isEmpty);
      expect(await _store.accounts.isCurrencyFixed(id), isTrue);
      await expectLater(
        _store.accounts.save(
          Account(
            id: id,
            name: 'Caisse',
            type: type,
            country: 'FR',
            opening: Money(50000, Currency.of('EUR')),
            openingDay: today.addDays(-20),
          ),
          _change(),
        ),
        throwsA(isA<CurrencyIsFixed>()),
      );
    });
  }

  test('the last count is the one shown', () async {
    await _count(40000);
    await _count(39000);
    expect((await _held()).count?.counted, _dinars(39000));
    expect(await _rows(), hasLength(2));
    final tomorrow = _change();
    await _store.counts.save(
      _cash,
      counted: _dinars(38000),
      expected: _dinars(39000),
      change: Change(
        at: tomorrow.at.add(const Duration(days: 1)),
        today: today.addDays(1),
        newId: tomorrow.newId,
      ),
    );
    expect((await _held()).count, (
      day: today.addDays(1),
      counted: _dinars(38000),
    ));
    final other = await _account();
    expect((await _held(other)).count, isNull);
  });

  test('nothing is confirmed by a count', () async {
    final id = await _pay(-6500);
    await _count(43500);
    expect(
      ((await _store.entries.read(id))! as Payment).status,
      EntryStatus.pending,
    );
    expect(await _store.entries.isReconciled(id), isFalse);
  });

  // It is an entry like any other: the balance follows it, and what was
  // counted stays what it was.
  test('what the count made can be deleted and brought back', () async {
    await _count(40000);
    final made = (await _entries()).single.id!;
    await _store.entries.delete(made, _change());
    expect((await _held()).balance, _dinars(50000));
    expect((await _held()).count?.counted, _dinars(40000));
    await _store.entries.bringBack(made, _change());
    expect((await _held()).balance, _dinars(40000));
  });

  test('an open list hears of a count that made nothing', () async {
    final seen = _store.accounts
        .watchBalances(today)
        .map((all) => all.single.count?.counted);
    final heard = expectLater(seen, emitsInOrder([isNull, _dinars(50000)]));
    await _store.accounts.watchBalances(today).first;
    await _count(50000);
    await heard;
  });

  test('a purchase that waits for a rate is not in the count', () async {
    await _pay(
      0,
      foreign: ForeignAmount(
        original: Money(-1000, Currency.of('USD')),
        status: FxStatus.unconverted,
      ),
    );
    final held = await _held();
    expect((held.unconverted, held.balance), (1, _dinars(50000)));
    await _count(47000);
    expect((await _held()).balance, _dinars(47000));
    expect((await _held()).unconverted, 1);
  });
}
