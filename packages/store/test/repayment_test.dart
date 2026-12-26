import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// Money expected back (`LED-011`).
late StoreDatabase _db;
late Store _store;
late String _bank;
late String _dinars;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

Change _change() => changeAt(++_minute);

Future<String> _account(Currency currency) => _store.accounts.save(
  Account(
    name: currency.code,
    type: AccountType.current,
    country: 'FR',
    opening: Money(100000, currency),
    openingDay: today.addDays(-90),
  ),
  _change(),
);

Payment _payment(
  int minor, {
  String? id,
  String? account,
  Day? day,
  bool isExpectedBack = false,
  ForeignAmount? foreign,
}) {
  final currency = account == _dinars ? _tnd : _eur;
  return Payment(
    id: id,
    accountId: account ?? _bank,
    day: day ?? today,
    amount: Money(minor, currency),
    splits: [Split(amount: Money(minor, currency))],
    isExpectedBack: isExpectedBack,
    foreign: foreign,
  );
}

Future<String> _save(Entry entry) async =>
    (await _store.entries.save([entry], _change())).single;

Future<String> _lent(int minor, {Day? day, String? account}) =>
    _save(_payment(-minor, day: day, account: account, isExpectedBack: true));

Future<void> _link(String purchase, String repayment) =>
    _store.repayments.link(purchase, repayment, _change());

Future<Found> _found() => _store.entries
    .watchFound(const EntryFilter(isAwaited: true), limit: 99)
    .first;

Future<List<String?>> _awaited() async => [
  for (final entry in (await _found()).entries) entry.id,
];

Future<List<String?>> _proposed(int minor, {Day? day, Currency? currency}) =>
    _store.repayments
        .watchMatching(Money(minor, currency ?? _eur), day ?? today)
        .first
        .then((found) => [for (final one in found) one.id]);

Future<Payment> _read(String id) async =>
    (await _store.entries.read(id))! as Payment;

Future<String?> _other(String id) async =>
    (await _store.repayments.watchLink(id).first)?.id;

/// Keeps the questions put to the database.
final class _Recorder extends QueryInterceptor {
  final List<(String, List<Object?>)> selects = [];

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    selects.add((statement, args));
    return super.runSelect(executor, statement, args);
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUp(() async {
    _db = StoreDatabase(NativeDatabase.memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _change());
    _bank = await _account(_eur);
    _dinars = await _account(_tnd);
  });

  test(
    'a purchase that is deleted names no repayment, until it is back',
    () async {
      final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
      await _link(lunch, back);
      await _store.entries.delete(lunch, _change());
      expect(await _other(lunch), isNull);
      expect(await _other(back), isNull);
      await _store.entries.bringBack(lunch, _change());
      expect(await _other(lunch), back);
      expect(await _other(back), lunch);
    },
  );

  test('what is expected back is listed, with one total by currency', () async {
    await _save(_payment(-999));
    final lunch = await _lent(4500);
    final taxi = await _lent(1250, day: today.addDays(-3));
    final hotel = await _lent(38750, account: _dinars);
    expect(await _awaited(), unorderedEquals([lunch, taxi, hotel]));
    expect(
      {for (final one in (await _found()).totals) one.total},
      {Money(-5750, _eur), Money(-38750, _tnd)},
    );
  });

  // LED-011 acceptance 1.
  test('an equal amount that comes in is proposed', () async {
    final lunch = await _lent(4500, day: today.addDays(-2));
    expect(await _proposed(4500), [lunch]);
    expect(await _proposed(4501), isEmpty);
    expect(await _proposed(-4500), isEmpty);
    expect(await _proposed(4500, currency: _tnd), isEmpty);
    expect(await _proposed(4500, day: today.addDays(-3)), isEmpty);
    expect(await _proposed(4500, day: today.addDays(-2)), [lunch]);
    await _link(lunch, await _save(_payment(4500)));
    expect(await _proposed(4500), isEmpty);
  });

  test('the oldest is proposed first', () async {
    final later = await _lent(4500);
    final first = await _lent(4500, day: today.addDays(-5));
    expect(await _proposed(4500), [first, later]);
  });

  test('history is never proposed, and can be linked by hand', () async {
    final old = await _lent(4500, day: today.addDays(-40));
    expect(await _proposed(4500), isEmpty);
    expect(await _awaited(), [old]);
    await _link(old, await _save(_payment(4500)));
    expect(await _awaited(), isEmpty);
  });

  test('a purchase without a rate is listed and not proposed', () async {
    final far = await _save(
      Payment(
        accountId: _bank,
        day: today,
        amount: Money.zero(_eur),
        splits: [Split(amount: Money.zero(_eur))],
        isExpectedBack: true,
        foreign: ForeignAmount(
          original: Money(-15000, Currency.of('XOF')),
          status: FxStatus.unconverted,
        ),
      ),
    );
    expect(await _awaited(), [far]);
    expect(await _proposed(0), isEmpty);
    expect((await _found()).totals.single.unconverted, 1);
  });

  test('each side of a link knows the other', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    expect((await _other(lunch), await _other(back)), (null, null));
    await _link(lunch, back);
    expect((await _other(lunch), await _other(back)), (back, lunch));
    await _store.repayments.unlink(lunch, _change());
    expect((await _other(lunch), await _other(back)), (null, null));
    expect(await _awaited(), [lunch]);
  });

  test('a repayment that is deleted repays nothing until it is back', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    await _link(lunch, back);
    await _store.entries.delete(back, _change());
    expect(await _awaited(), [lunch]);
    expect(await _other(lunch), isNull);
    await _store.entries.bringBack(back, _change());
    expect(await _awaited(), isEmpty);
    await _store.entries.delete(lunch, _change());
    expect(await _other(back), isNull);
    await _store.entries.bringBack(lunch, _change());
    expect(await _other(back), lunch);
  });

  test('a repayment turned into an expense repays nothing', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    await _link(lunch, back);
    await _save(_payment(-4500, id: back));
    expect(await _awaited(), [lunch]);
  });

  // A rate moves an estimate; what the user said stays.
  test('another amount on either side keeps the link', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    await _link(lunch, back);
    await _save(_payment(-4512, id: lunch, isExpectedBack: true));
    expect(await _other(lunch), back);
    await _save(_payment(3000, id: back));
    expect(await _awaited(), isEmpty);
  });

  test('an ordinary change keeps the mark and the link', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    await _link(lunch, back);
    await _save(await _read(lunch));
    expect((await _read(lunch)).isExpectedBack, isTrue);
    expect(await _other(lunch), back);
  });

  test('taking the mark off takes the link with it', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    await _link(lunch, back);
    await _save(_payment(-4500, id: lunch));
    expect(await _other(back), isNull);
    await _save(_payment(-4500, id: lunch, isExpectedBack: true));
    expect(await _awaited(), [lunch]);
  });

  test('only money that left can be expected back', () async {
    final income = await _save(_payment(4500, isExpectedBack: true));
    expect((await _read(income)).isExpectedBack, isFalse);
    final parent = await _save(
      Payment(
        accountId: _bank,
        day: today,
        amount: Money(-100, _eur),
        splits: [Split(amount: Money(-100, _eur))],
        fees: [Fee(accountId: _bank, amount: Money(20, _eur))],
      ),
    );
    final fee = (await _read(parent)).fees.single.id!;
    final row = await _read(fee);
    await _save(
      Payment(
        id: fee,
        accountId: _bank,
        day: today,
        amount: row.amount,
        splits: row.splits,
        feeOfId: parent,
        isExpectedBack: true,
      ),
    );
    expect((await _read(fee)).isExpectedBack, isFalse);
  });

  test('one repayment is for one purchase', () async {
    final (one, two) = (await _lent(4500), await _lent(4500));
    final back = await _save(_payment(4500));
    await _link(one, back);
    await expectLater(_link(two, back), throwsArgumentError);
    // Free again once the first is gone, and undoing that takes nothing away.
    await _store.entries.delete(one, _change());
    await _link(two, back);
    await _store.entries.bringBack(one, _change());
    expect(await _other(back), two);
    expect(await _awaited(), [one]);
  });

  test('a link is from a marked purchase to money that came in', () async {
    final lunch = await _lent(4500);
    final plain = await _save(_payment(-4500));
    final back = await _save(_payment(4500));
    final moved = await _save(
      Transfer(
        fromId: _bank,
        toId: await _account(_eur),
        day: today,
        sent: Money(4500, _eur),
        received: Money(4500, _eur),
      ),
    );
    final arrived = (await (_db.select(
      _db.transactionTable,
    )..where((row) => row.transferPeerId.equals(moved))).getSingle()).id;
    for (final (from, to) in [
      (plain, back),
      (back, lunch),
      (lunch, plain),
      (lunch, lunch),
      (lunch, moved),
      (lunch, arrived),
      (lunch, 'nobody'),
    ]) {
      await expectLater(_link(from, to), throwsArgumentError);
    }
    expect(await _awaited(), [lunch]);
  });

  test('a confirmed purchase is linked without a question', () async {
    final lunch = await _lent(4500);
    await _store.accounts.reconcile(
      _bank,
      day: today,
      stated: Money(95500, _eur),
      change: _change(),
    );
    expect(await _store.entries.isReconciled(lunch), isTrue);
    await _link(lunch, await _save(_payment(4500)));
    expect(await _store.entries.isReconciled(lunch), isTrue);
    expect(await _awaited(), isEmpty);
  });

  test('what came in is offered by hand, equal amounts first', () async {
    final lunch = await _lent(4500, day: today.addDays(-4));
    final other = await _lent(100);
    final equal = await _save(_payment(4500, day: today.addDays(-3)));
    final part = await _save(_payment(3150));
    final dinars = await _save(_payment(4500, account: _dinars));
    final sameDay = await _save(_payment(70, day: today.addDays(-4)));
    final used = await _save(_payment(100));
    await _link(other, used);
    await _save(
      Transfer(
        fromId: _dinars,
        toId: _bank,
        day: today,
        sent: Money(150000, _tnd),
        received: Money(4500, _eur),
      ),
    );
    await _save(_payment(-4500));
    await _save(_payment(4500, day: today.addDays(-5)));
    Future<List<String?>> offered() async => [
      for (final one in await _store.repayments.watchOffered(lunch).first)
        one.id,
    ];
    final first = await offered();
    expect(first.first, equal);
    expect(first.skip(1), unorderedEquals([part, dinars, sameDay]));
    // The purchase it repaid is gone: the money is free again.
    await _store.entries.delete(other, _change());
    expect(await offered(), hasLength(5));
    expect(await offered(), contains(used));
  });

  test('what repays a purchase is still offered for it', () async {
    final lunch = await _lent(4500);
    final other = await _lent(100);
    final back = await _save(_payment(4500));
    await _link(lunch, back);
    Future<List<String?>> offered(String id) async => [
      for (final one in await _store.repayments.watchOffered(id).first) one.id,
    ];
    expect(await offered(lunch), [back]);
    expect(await offered(other), isEmpty);
  });

  test('a repayment is given to another purchase, or to none', () async {
    final lunch = await _lent(4500);
    final dinner = await _lent(4500);
    final back = await _save(_payment(4500));
    Future<void> assign(String? purchase) =>
        _store.repayments.assign(back, purchase, _change());
    await assign(lunch);
    expect(await _awaited(), [dinner]);
    await assign(dinner);
    expect(await _awaited(), [lunch]);
    expect(await _other(back), dinner);
    await assign(null);
    expect(await _awaited(), unorderedEquals([lunch, dinner]));
    final plain = await _save(_payment(-4500));
    await assign(lunch);
    await expectLater(assign(plain), throwsArgumentError);
    expect(await _other(back), lunch);
  });

  test('what is offered is not looked for again for each row', () async {
    final recorder = _Recorder();
    final db = StoreDatabase(NativeDatabase.memory().interceptWith(recorder));
    addTearDown(db.close);
    await Store(db).repayments.watchOffered('nothing').first;
    final (sql, values) = recorder.selects.lastWhere(
      (one) => one.$1.contains('NOT IN'),
    );
    final plan = await db
        .customSelect(
          'EXPLAIN QUERY PLAN $sql',
          variables: [for (final value in values) Variable(value)],
        )
        .get();
    final steps = [for (final row in plan) row.read<String>('detail')];
    // With 20,000 rows, a list that is made for each one takes a minute.
    expect(steps, contains(startsWith('LIST SUBQUERY')));
    expect(steps, everyElement(isNot(contains('CORRELATED'))));
  });

  test('one purchase is watched while it is expected back', () async {
    final lunch = await _lent(4500);
    Future<String?> held(String id) async =>
        (await _store.repayments.watchAwaited(id).first)?.id;
    expect(await held(lunch), lunch);
    expect(await held(await _save(_payment(-4500))), isNull);
    await _link(lunch, await _save(_payment(4500)));
    expect(await held(lunch), isNull);
    final dinner = await _lent(100);
    await _store.entries.delete(dinner, _change());
    expect(await held(dinner), isNull);
  });
}
