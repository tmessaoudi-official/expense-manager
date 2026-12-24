import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

final Currency _eur = Currency.of('EUR');
Money _euros(int minor) => Money(minor, _eur);
Day _day(int day) => Day(2026, 12, day);

late Store _store;
late String _bank;
late String _cash;
var _minute = 1;
Change _change() => changeAt(_minute++);

Future<String> _account(String name, int opening, [String code = 'EUR']) =>
    _store.accounts.save(
      Account(
        name: name,
        type: AccountType.current,
        country: 'FR',
        opening: Money(opening, Currency.of(code)),
        openingDay: _day(1),
      ),
      _change(),
    );

Future<String> _pay(
  int minor,
  int day, {
  String? id,
  String? account,
  String? note,
  List<Fee> fees = const [],
  bool evenReconciled = false,
}) async => (await _store.entries.save(
  [
    Payment(
      id: id,
      accountId: account ?? _bank,
      day: _day(day),
      amount: _euros(minor),
      splits: [Split(amount: _euros(minor))],
      note: note,
      fees: fees,
    ),
  ],
  _change(),
  evenReconciled: evenReconciled,
)).single;

Future<Money> _reconcile(
  int day,
  int stated, {
  Set<String> without = const {},
}) => _store.accounts.reconcile(
  _bank,
  day: _day(day),
  stated: _euros(stated),
  without: without,
  change: _change(),
);

Future<AccountBalance> _held([String? account]) async =>
    (await _store.accounts.watchBalances(today).first).singleWhere(
      (held) => held.account.id == (account ?? _bank),
    );

Future<EntryStatus> _status(String id) async =>
    ((await _store.entries.read(id))! as Payment).status;

Future<List<String>> _open(int day) async {
  final open = await _store.entries.watchOpen(_bank, until: _day(day)).first;
  return [for (final one in open.lines) one.line.id];
}

void main() {
  setUp(() async {
    final db = StoreDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    _store = Store(db);
    await _store.identity.createOwner(owner, _change());
    _bank = await _account('Banque', 100000);
    _cash = await _account('Espèces', 5000);
  });

  test('a balance that agrees confirms what is behind it', () async {
    final before = await _pay(-1240, 5);
    final after = await _pay(-900, 11);
    final elsewhere = await _pay(-100, 5, account: _cash);

    expect(await _reconcile(10, 98760), _euros(0));

    expect(await _status(before), EntryStatus.reconciled);
    expect(await _status(after), EntryStatus.pending);
    expect(await _status(elsewhere), EntryStatus.pending);
    final held = await _held();
    expect(held.statement?.day, _day(10));
    expect(held.statement?.balance, _euros(98760));
    expect(held.agrees, isTrue);
    expect((await _held(_cash)).statement, isNull);
  });

  test('a balance that differs changes nothing', () async {
    final id = await _pay(-1240, 5);
    expect(await _reconcile(10, 98000), _euros(-760));
    expect(await _status(id), EntryStatus.pending);
    expect((await _held()).statement, isNull);
  });

  test(
    'what the bank has not booked yet is left out, and stays open',
    () async {
      await _pay(-1240, 5);
      final late_ = await _pay(-900, 9);
      expect(await _reconcile(10, 98760, without: {late_}), _euros(0));
      expect(await _status(late_), EntryStatus.pending);
      expect(await _open(10), [late_]);
      // Only what is open can be left out.
      final first = (await _store.entries.watchLatest(limit: 9).first).last.id!;
      expect(await _reconcile(10, 98760, without: {late_, first}), _euros(0));
      // The next statement holds it.
      expect(await _reconcile(20, 97860), _euros(0));
      expect(await _open(20), isEmpty);
    },
  );

  test('each leg of a transfer is on the statement of its account', () async {
    final id = (await _store.entries.save([
      Transfer(
        fromId: _bank,
        toId: _cash,
        day: _day(5),
        sent: _euros(2000),
        received: _euros(2000),
        fees: [Fee(accountId: _bank, amount: _euros(100))],
      ),
    ], _change())).single;
    expect((await _open(10)).length, 2, reason: 'the transfer and its fee');
    expect(await _reconcile(10, 97900), _euros(0));
    expect(await _open(10), isEmpty);
    expect((await _held(_cash)).statement, isNull);

    expect(await _store.entries.isReconciled(id), isTrue);
    await expectLater(
      _store.entries.delete(id, _change()),
      throwsA(isA<EntryReconciled>()),
    );
    expect((await _held()).balance, _euros(97900));
  });

  test('the day is neither to come nor before the last statement', () async {
    await expectLater(_reconcile(23, 100000), throwsArgumentError);
    expect(await _reconcile(10, 100000), _euros(0));
    await expectLater(_reconcile(9, 100000), throwsArgumentError);
    // The same day again, once something was corrected.
    expect(await _reconcile(10, 100000), _euros(0));
    expect(await _reconcile(22, 100000), _euros(0));
  });

  group('once reconciled', () {
    late String id;
    setUp(() async {
      id = await _pay(
        -1240,
        5,
        fees: [Fee(accountId: _bank, amount: _euros(10))],
      );
      expect(await _reconcile(10, 98750), _euros(0));
    });

    test('nothing changes it before the user agrees', () async {
      final refused = throwsA(isA<EntryReconciled>());
      await expectLater(_pay(-1300, 5, id: id), refused);
      await expectLater(_pay(-1240, 5, id: id, note: 'x'), refused);
      await expectLater(_store.entries.delete(id, _change()), refused);
      expect(await _status(id), EntryStatus.reconciled);
      expect((await _held()).balance, _euros(98750));
    });

    test(
      'a note leaves it on the statement, another amount does not',
      () async {
        final fees = (await _store.entries.read(id))!.fees;
        await _pay(
          -1240,
          5,
          id: id,
          note: 'x',
          fees: fees,
          evenReconciled: true,
        );
        expect(await _status(id), EntryStatus.reconciled);
        expect((await _held()).agrees, isTrue);

        await _pay(-1300, 5, id: id, fees: fees, evenReconciled: true);
        expect(await _status(id), EntryStatus.pending);
        final held = await _held();
        expect(held.agrees, isFalse);
        // What the bank said is a fact, and stays.
        expect(held.statement?.balance, _euros(98750));
        expect(await _open(10), [id]);
      },
    );

    test('a day beyond the statement takes it off, its fees too', () async {
      final fees = (await _store.entries.read(id))!.fees;
      await _pay(-1240, 9, id: id, fees: fees, evenReconciled: true);
      expect(await _status(id), EntryStatus.reconciled);
      await _pay(-1240, 11, id: id, fees: fees, evenReconciled: true);
      expect(await _status(id), EntryStatus.pending);
      expect(await _open(11), hasLength(2));
      expect((await _held()).agrees, isFalse);
    });

    test('deleted, then brought back, it is as it was', () async {
      await _store.entries.delete(id, _change(), evenReconciled: true);
      expect((await _held()).agrees, isFalse);
      await _store.entries.bringBack(id, _change());
      expect((await _held()).agrees, isTrue);
      expect(await _status(id), EntryStatus.reconciled);
    });

    test('something added before the day is only not on it', () async {
      final added = await _pay(-500, 3);
      expect((await _held()).agrees, isTrue);
      expect(await _open(10), [added]);
    });

    test('another opening balance no longer agrees', () async {
      final account = (await _held()).account;
      await _store.accounts.save(
        Account(
          id: account.id,
          name: account.name,
          type: account.type,
          country: account.country,
          opening: _euros(1),
          openingDay: account.openingDay,
        ),
        _change(),
      );
      expect((await _held()).agrees, isFalse);
    });
  });

  test(
    'what is older than the account is in the balance that was typed',
    () async {
      // The account starts on the 1st, with 1 000,00 on it.
      final before = (await _held()).balance;
      final older = await _pay(-500, -4);
      expect((await _held()).balance, before);
      expect(
        (await _store.accounts.watchBalances(_day(-5)).first).first.balance,
        _euros(100500),
      );
      expect(await _open(10), isNot(contains(older)));

      // A statement says nothing of it, and is still agreed with.
      expect(await _reconcile(10, before.minor), _euros(0));
      expect(await _status(older), EntryStatus.pending);
      await _pay(-900, -3);
      expect((await _held()).agrees, isTrue);

      // Before that day there is nothing to compare with.
      await expectLater(_reconcile(-1, 0), throwsArgumentError);
    },
  );

  test('a balance given later is the one before everything', () async {
    final id = await _store.accounts.save(
      Account(
        name: 'Nouveau',
        type: AccountType.current,
        country: 'FR',
        opening: _euros(0),
        openingDay: _day(8),
        isOpeningKnown: false,
      ),
      _change(),
    );
    Future<AccountBalance> held() async =>
        (await _store.accounts.watchBalances(_day(20)).first).firstWhere(
          (held) => held.account.id == id,
        );
    await _pay(-300, 5, account: id);
    await _pay(-200, 9, account: id);
    expect((await held()).balance, _euros(-500));
    await _store.accounts.startFrom(id, _euros(1000), _change());
    final AccountBalance(:account, :balance) = await held();
    expect((account.since, account.opening), (_day(5), _euros(1000)));
    expect(balance, _euros(500));
  });

  test('no way in can say by itself that a statement holds it', () async {
    final id = (await _store.entries.save([
      Payment(
        accountId: _bank,
        day: _day(5),
        amount: _euros(-100),
        splits: [Split(amount: _euros(-100))],
        status: EntryStatus.reconciled,
      ),
    ], _change())).single;
    expect(await _status(id), EntryStatus.pending);
    await _store.entries.save([
      Payment(
        id: id,
        accountId: _bank,
        day: _day(5),
        amount: _euros(-100),
        splits: [Split(amount: _euros(-100))],
        status: EntryStatus.reconciled,
      ),
    ], _change());
    expect(await _status(id), EntryStatus.pending);
  });

  group('a purchase abroad', () {
    Future<void> rate(int day, String value) => _store.rates.keep([
      DatedRate(
        day: _day(day),
        rate: FxRate(
          base: _eur,
          quote: Currency.of('USD'),
          value: Decimal.parse(value),
          day: _day(day),
          provider: FxProvider.ecb,
        ),
      ),
    ], _change());

    Future<String> buy() async {
      final (:amount, :foreign, rate: _) = estimate(
        Money(-1000, Currency.of('USD')),
        _eur,
        rates: await _store.rates.on(_day(5)),
        day: _day(5),
      );
      return (await _store.entries.save([
        Payment(
          accountId: _bank,
          day: _day(5),
          amount: amount,
          foreign: foreign,
          splits: [Split(amount: amount)],
        ),
      ], _change())).single;
    }

    test('on a statement no longer follows any rate', () async {
      await rate(4, '1.25');
      final id = await buy();
      expect((await _held()).balance, _euros(99200));
      expect((await _held()).estimated, 1);
      expect(await _reconcile(10, 99200), _euros(0));
      await rate(5, '2');

      final read = (await _store.entries.read(id))! as Payment;
      expect(read.amount, _euros(-800));
      expect(read.foreign!.status, FxStatus.realised);
      expect(read.foreign!.source, FxSource.statement);
      expect(read.foreign!.rate, Decimal.parse('0.8'));
      final held = await _held();
      expect(held.balance, _euros(99200));
      expect(held.estimated, 0);
      expect(held.agrees, isTrue);
    });

    test('is off the statement once it is estimated again', () async {
      await rate(4, '1.25');
      final id = await buy();
      expect(await _reconcile(10, 99200), _euros(0));
      final (:amount, :foreign, rate: _) = estimate(
        Money(-1000, Currency.of('USD')),
        _eur,
        rates: await _store.rates.on(_day(5)),
        day: _day(5),
      );
      expect(amount, _euros(-800), reason: 'the same amount');
      await _store.entries.save(
        [
          Payment(
            id: id,
            accountId: _bank,
            day: _day(5),
            amount: amount,
            foreign: foreign,
            splits: [Split(amount: amount)],
          ),
        ],
        _change(),
        evenReconciled: true,
      );
      expect(await _status(id), EntryStatus.pending);
    });

    test('without a rate is never confirmed at zero', () async {
      final id = await buy();
      expect(await _reconcile(10, 100000), _euros(0));
      expect(await _status(id), EntryStatus.pending);
      expect(await _open(10), [id]);
      await rate(5, '2');
      expect((await _held()).balance, _euros(99500));
      expect((await _held()).agrees, isTrue);
    });
  });

  test('the lines are the open ones, and those of the week after', () async {
    final old = await _pay(-100, 2);
    final onDay = await _pay(-200, 10);
    final after = await _pay(-300, 17);
    await _pay(-400, 18);
    final gone = await _pay(-500, 3);
    await _store.entries.delete(gone, _change());
    final open = await _store.entries.watchOpen(_bank, until: _day(10)).first;
    expect([for (final one in open.lines) one.line.id], [onDay, old]);
    expect(
      [for (final one in open.lines) one.line.amount],
      [_euros(-200), _euros(-100)],
    );
    expect([for (final one in open.later) one.line.id], [after]);
    expect(open.lines.first.entry.id, onDay);
  });
}
