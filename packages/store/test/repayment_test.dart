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
        .then((found) => [for (final one in found) one.purchase.id]);

Future<Payment> _read(String id) async =>
    (await _store.entries.read(id))! as Payment;

/// The purchase that [id] repays.
Future<String?> _repaid(String id) async =>
    (await _store.repayments.watchRepaid(id).first)?.purchase.id;

/// What repays the purchase [id], in the order it came.
Future<List<String?>> _repaying(String id) async => [
  for (final one in await _store.repayments.watchCameIn(id).first)
    if (one.isLinked) one.payment.id,
];

/// What could repay the purchase [id].
Future<List<String?>> _offered(String id) async => [
  for (final one in await _store.repayments.watchCameIn(id).first)
    if (!one.isLinked) one.payment.id,
];

Future<void> _assign(String repayment, String? purchase) =>
    _store.repayments.assign(repayment, purchase, _change());

/// What came back for a purchase that is still expected, what is missing of
/// it, and how many repayments wait for a rate.
Future<(int, int, int)?> _sum(String id) async =>
    switch ((await _store.repayments.watchAwaited(id).first)?.sum) {
      final sum? => (sum.back.minor, sum.missing.minor, sum.unconverted),
      null => null,
    };

Future<void> _rate(String rate, {Day? day, FxProvider? by}) =>
    _store.rates.keep([
      DatedRate(
        day: day ?? today,
        rate: FxRate(
          base: _eur,
          quote: _tnd,
          value: Decimal.parse(rate),
          day: day ?? today,
          provider: by ?? FxProvider.bct,
        ),
      ),
    ], _change());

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

  test('a purchase that is deleted is repaid by nothing, until it is '
      'back', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    await _link(lunch, back);
    await _store.entries.delete(lunch, _change());
    expect(await _repaying(lunch), isEmpty);
    expect(await _repaid(back), isNull);
    await _store.entries.bringBack(lunch, _change());
    expect(await _repaying(lunch), [back]);
    expect(await _repaid(back), lunch);
  });

  // LED-011 acceptance 3 and 7.
  test('repayments add up to the purchase', () async {
    final lunch = await _lent(5000, day: today.addDays(-3));
    final second = await _save(_payment(1500));
    final first = await _save(_payment(3500, day: today.addDays(-1)));
    expect(await _sum(lunch), (0, 5000, 0));
    await _link(lunch, second);
    expect(await _sum(lunch), (1500, 3500, 0));
    expect(await _awaited(), [lunch]);
    await _link(lunch, first);
    expect(await _awaited(), isEmpty);
    expect(await _sum(lunch), isNull);
    expect(await _repaying(lunch), [first, second]);
    await _assign(first, null);
    expect(await _sum(lunch), (1500, 3500, 0));
    expect(await _repaying(lunch), [second]);
  });

  test('more than the purchase ends the wait as well', () async {
    final (lunch, back) = (await _lent(5000), await _save(_payment(6000)));
    await _link(lunch, back);
    expect(await _awaited(), isEmpty);
  });

  // LED-011 acceptance 6.
  test('another currency counts at the rate of its own day', () async {
    final lunch = await _lent(5000, day: today.addDays(-3));
    await _rate('4', day: today.addDays(-3));
    await _rate('3.4', day: today.addDays(-1));
    await _rate('3');
    final dinars = await _save(
      _payment(136000, account: _dinars, day: today.addDays(-1)),
    );
    await _link(lunch, dinars);
    expect(await _sum(lunch), (4000, 1000, 0));
    final sum = (await _store.repayments.watchAwaited(lunch).first)!.sum!;
    expect(sum.isEstimated, isTrue);
    // And the reverse: what is missing of a purchase in dinars.
    final hotel = await _lent(34000, account: _dinars);
    await _link(hotel, await _save(_payment(1000)));
    expect(await _sum(hotel), (30000, 4000, 0));
  });

  test('without a rate it lowers nothing, until the rate is there', () async {
    final lunch = await _lent(5000);
    final dinars = await _save(_payment(170000, account: _dinars));
    await _link(lunch, dinars);
    expect(await _sum(lunch), (0, 5000, 1));
    final heard = <int>[];
    final watched = _store.repayments
        .watchAwaited(lunch)
        .listen((one) => heard.add(one?.sum?.missing.minor ?? 0));
    addTearDown(watched.cancel);
    await pumpEventQueue();
    await _rate('3.4');
    await pumpEventQueue();
    expect(heard, [5000, 0]);
    expect(await _awaited(), isEmpty);
  });

  test('money that came in and waits for its own rate is linked too', () async {
    final lunch = await _lent(5000);
    final far = await _save(
      _payment(
        0,
        foreign: ForeignAmount(
          original: Money(170000, _tnd),
          status: FxStatus.unconverted,
        ),
      ),
    );
    expect(await _offered(lunch), [far]);
    await _link(lunch, far);
    expect(await _sum(lunch), (0, 5000, 1));
    expect(await _repaid(far), lunch);
    await _rate('3.4');
    expect(await _awaited(), isEmpty);
  });

  test('a purchase that waits for a rate stays expected', () async {
    final far = await _save(
      _payment(
        0,
        isExpectedBack: true,
        foreign: ForeignAmount(
          original: Money(-17000, _tnd),
          status: FxStatus.unconverted,
        ),
      ),
    );
    await _link(far, await _save(_payment(500)));
    final held = await _store.repayments.watchAwaited(far).first;
    expect((held?.purchase.id, held?.sum), (far, null));
    await _rate('3.4');
    expect(await _awaited(), isEmpty);
  });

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
    // Then what is missing, and no more what it cost.
    await _link(lunch, await _save(_payment(3000)));
    expect(await _proposed(4500), isEmpty);
    expect(await _proposed(1500), [lunch]);
    await _link(lunch, await _save(_payment(1500)));
    expect(await _proposed(1500), isEmpty);
    expect(await _proposed(0), isEmpty);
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
    expect(await _repaying(lunch), isEmpty);
    expect(await _repaid(back), isNull);
    await _link(lunch, back);
    expect(await _repaying(lunch), [back]);
    expect(await _repaid(back), lunch);
    expect(await _repaid(lunch), isNull);
    await _assign(back, null);
    expect(await _repaying(lunch), isEmpty);
    expect(await _repaid(back), isNull);
    expect(await _awaited(), [lunch]);
  });

  test('a repayment is told what the others brought back', () async {
    final lunch = await _lent(5000);
    final (one, two) = (
      await _save(_payment(3500)),
      await _save(_payment(1000)),
    );
    await _link(lunch, one);
    await _link(lunch, two);
    Future<int> missing(String id) async =>
        (await _store.repayments.watchRepaid(id).first)!.sum!.missing.minor;
    expect((await missing(one), await missing(two)), (4000, 1500));
  });

  test('a repayment that is deleted repays nothing until it is back', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    await _link(lunch, back);
    await _store.entries.delete(back, _change());
    expect(await _awaited(), [lunch]);
    expect(await _repaying(lunch), isEmpty);
    await _store.entries.bringBack(back, _change());
    expect(await _awaited(), isEmpty);
  });

  test('a repayment turned into an expense repays nothing', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    await _link(lunch, back);
    await _save(_payment(-4500, id: back));
    expect(await _awaited(), [lunch]);
    expect(await _repaying(lunch), isEmpty);
    // The link sleeps. Whoever would wake it is told.
    expect(await _repaid(back), lunch);
    await _save(_payment(4500, id: back));
    expect(await _awaited(), isEmpty);
  });

  test('a purchase turned into an income is repaid by nothing, and knows '
      'what would be', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(3000)));
    final other = await _save(_payment(700));
    await _link(lunch, back);
    await _save(_payment(4500, id: lunch));
    expect(await _awaited(), isEmpty);
    expect(await _repaying(lunch), [back]);
    expect(await _offered(lunch), [other]);
    await _save(_payment(-4500, id: lunch, isExpectedBack: true));
    expect(await _sum(lunch), (3000, 1500, 0));
  });

  // LED-011 acceptance 6.
  test('what rests on a rate is estimated, on either side', () async {
    await _rate('3.4');
    Payment abroad(int minor, int original, {bool isExpectedBack = false}) =>
        _payment(
          minor,
          isExpectedBack: isExpectedBack,
          foreign: ForeignAmount(
            original: Money(original, _tnd),
            status: FxStatus.estimated,
            source: FxSource.reference,
            rate: Decimal.parse('0.294117647'),
            rateDay: today,
          ),
        );
    Future<bool> isEstimated(String id) async =>
        (await _store.repayments.watchAwaited(id).first)!.sum!.isEstimated;
    final lunch = await _lent(5000);
    await _link(lunch, await _save(_payment(500)));
    expect(await isEstimated(lunch), isFalse);
    await _link(lunch, await _save(abroad(1000, 34000)));
    expect(await _sum(lunch), (1500, 3500, 0));
    expect(await isEstimated(lunch), isTrue);
    final hotel = await _save(abroad(-5000, -170000, isExpectedBack: true));
    await _link(hotel, await _save(_payment(500)));
    expect(await _sum(hotel), (500, 4500, 0));
    expect(await isEstimated(hotel), isTrue);
  });

  test('money is told in the currency of a purchase, once a rate is '
      'there', () async {
    final heard = <int?>[];
    final watched = _store.repayments
        .watchWorth(Money(34000, _tnd), today, _eur)
        .listen(
          (worth) => heard.add(switch (worth.value) {
            Converted(:final money) => money.minor,
            Unconverted() => null,
          }),
        );
    addTearDown(watched.cancel);
    await pumpEventQueue();
    await _rate('3.4');
    await pumpEventQueue();
    expect(heard, [null, 1000]);
  });

  // A rate moves an estimate; what the user said stays.
  test('another amount on either side keeps the link', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    await _link(lunch, back);
    await _save(_payment(-4512, id: lunch, isExpectedBack: true));
    expect(await _sum(lunch), (4500, 12, 0));
    await _save(_payment(3000, id: back));
    expect(await _sum(lunch), (3000, 1512, 0));
  });

  test('an ordinary change keeps the mark and the link', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(4500)));
    await _link(lunch, back);
    await _save(await _read(lunch));
    await _save(await _read(back));
    expect((await _read(lunch)).isExpectedBack, isTrue);
    expect(await _repaid(back), lunch);
  });

  // LED-011 acceptance 4.
  test('taking the mark off ends the wait and keeps the links', () async {
    final (lunch, back) = (await _lent(4500), await _save(_payment(3000)));
    await _link(lunch, back);
    await _save(_payment(-4500, id: lunch));
    expect(await _awaited(), isEmpty);
    expect(await _repaying(lunch), [back]);
    expect(await _repaid(back), lunch);
    await _save(_payment(-4500, id: lunch, isExpectedBack: true));
    expect(await _sum(lunch), (3000, 1500, 0));
  });

  test('a purchase is expected back later on, and nothing else of it '
      'changes', () async {
    final lunch = await _save(_payment(-4500));
    final before = await _read(lunch);
    expect(
      await _store.repayments.expect(lunch, _change(), isExpected: true),
      isFalse,
    );
    expect(await _awaited(), [lunch]);
    expect(
      await _store.repayments.expect(lunch, _change(), isExpected: true),
      isTrue,
    );
    final after = await _read(lunch);
    expect(
      (after.amount, after.day, after.splits.single.amount),
      (before.amount, before.day, before.splits.single.amount),
    );
    await _store.repayments.expect(lunch, _change(), isExpected: false);
    expect(await _awaited(), isEmpty);
    // What is no purchase is waited for by nobody.
    final income = await _save(_payment(4500));
    final gone = await _save(_payment(-700));
    await _store.entries.delete(gone, _change());
    final moved = await _save(
      Transfer(
        fromId: _bank,
        toId: await _account(_eur),
        day: today,
        sent: Money(500, _eur),
        received: Money(500, _eur),
      ),
    );
    for (final id in [income, gone, moved, 'nobody']) {
      await expectLater(
        _store.repayments.expect(id, _change(), isExpected: true),
        throwsArgumentError,
      );
    }
    expect((await _read(income)).isExpectedBack, isFalse);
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
    expect(await _repaid(back), two);
    expect(await _awaited(), [one]);
  });

  test('a link is from money that left to money that came in', () async {
    final lunch = await _lent(4500);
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
      (back, lunch),
      (back, back),
      (moved, back),
      (arrived, back),
      ('nobody', back),
      (lunch, lunch),
      (lunch, moved),
      (lunch, arrived),
      (lunch, 'nobody'),
    ]) {
      await expectLater(_link(from, to), throwsArgumentError);
    }
    expect(await _awaited(), [lunch]);
    // A shop gives money back that nobody waited for.
    final plain = await _save(_payment(-4500));
    await _link(plain, back);
    expect(await _repaying(plain), [back]);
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
    Future<List<String?>> offered() => _offered(lunch);
    final first = await offered();
    expect(first.first, equal);
    expect(first.skip(1), unorderedEquals([part, dinars, sameDay]));
    // The purchase it repaid is gone: the money is free again.
    await _store.entries.delete(other, _change());
    expect(await offered(), hasLength(5));
    expect(await offered(), contains(used));
  });

  test('while nobody knows what is missing, the newest comes first', () async {
    final far = await _save(
      _payment(
        0,
        day: today.addDays(-4),
        isExpectedBack: true,
        foreign: ForeignAmount(
          original: Money(-17000, _tnd),
          status: FxStatus.unconverted,
        ),
      ),
    );
    final dinars = await _save(
      _payment(4500, account: _dinars, day: today.addDays(-3)),
    );
    final older = await _save(_payment(70, day: today.addDays(-2)));
    final newest = await _save(_payment(80));
    expect(await _offered(far), [newest, older, dinars]);
  });

  test('what is missing comes first, once a part came back', () async {
    final lunch = await _lent(4500);
    final rest = await _save(_payment(1500));
    await _save(_payment(4500));
    final part = await _save(_payment(3000));
    await _link(lunch, part);
    expect((await _offered(lunch)).first, rest);
    expect(await _offered(lunch), isNot(contains(part)));
  });

  test('a repayment is given to another purchase, or to none', () async {
    final lunch = await _lent(4500);
    final dinner = await _lent(4500);
    final back = await _save(_payment(4500));
    Future<void> assign(String? purchase) => _assign(back, purchase);
    await assign(lunch);
    expect(await _awaited(), [dinner]);
    await assign(dinner);
    expect(await _awaited(), [lunch]);
    expect(await _repaid(back), dinner);
    await assign(null);
    expect(await _awaited(), unorderedEquals([lunch, dinner]));
    await assign(lunch);
    await expectLater(assign(back), throwsArgumentError);
    expect(await _repaid(back), lunch);
  });

  test('what is offered is not looked for again for each row', () async {
    final recorder = Recorder();
    final db = StoreDatabase(NativeDatabase.memory().interceptWith(recorder));
    addTearDown(db.close);
    final store = Store(db);
    await store.identity.createOwner(owner, changeAt(1));
    final bank = await store.accounts.save(
      Account(
        name: 'Bank',
        type: AccountType.current,
        country: 'FR',
        opening: Money.zero(_eur),
        openingDay: today,
      ),
      changeAt(2),
    );
    final [lunch] = await store.entries.save([
      _payment(-1, account: bank),
    ], changeAt(3));
    await store.repayments.watchCameIn(lunch).first;
    final (sql, values) = recorder.selects.lastWhere(
      (one) => one.$1.contains('NOT EXISTS'),
    );
    final plan = await db
        .customSelect(
          'EXPLAIN QUERY PLAN $sql',
          variables: [for (final value in values) Variable(value)],
        )
        .get();
    final steps = [for (final row in plan) row.read<String>('detail')];
    // With 20,000 rows, one look at the whole table for each takes a minute.
    expect(steps, contains(matches('SEARCH o USING .*INDEX')));
    // Of the categories, some dozens, one look is enough for all.
    expect(steps, everyElement(anyOf('SCAN k', isNot(startsWith('SCAN')))));
  });

  test('one purchase is watched while it is expected back', () async {
    final lunch = await _lent(4500);
    Future<String?> held(String id) async =>
        (await _store.repayments.watchAwaited(id).first)?.purchase.id;
    expect(await held(lunch), lunch);
    expect(await held(await _save(_payment(-4500))), isNull);
    await _link(lunch, await _save(_payment(4500)));
    expect(await held(lunch), isNull);
    final dinner = await _lent(100);
    await _store.entries.delete(dinner, _change());
    expect(await held(dinner), isNull);
  });
}
