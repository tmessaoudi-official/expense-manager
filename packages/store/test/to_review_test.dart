import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// Entries the user wants to come back to (`LED-017`).
void main() {
  late Store store;
  late String bank;
  late String savings;
  var minute = 0;
  Money euros(int minor) => Money(minor, Currency.of('EUR'));
  Change change() => changeAt(++minute);
  const marked = EntryFilter(isToReview: true);

  Future<String> account(String name, AccountType type) => store.accounts.save(
    Account(
      name: name,
      type: type,
      country: 'FR',
      opening: euros(100000),
      openingDay: Day(2026, 12, 1),
    ),
    change(),
  );

  Future<String> save(Entry entry) async =>
      (await store.entries.save([entry], change())).single;

  Payment paid(
    int minor, {
    String? id,
    String? from,
    int day = 20,
    bool isToReview = false,
    bool? isByCard,
  }) => Payment(
    id: id,
    accountId: from ?? bank,
    day: Day(2026, 12, day),
    amount: euros(minor),
    splits: [Split(amount: euros(minor))],
    isToReview: isToReview,
    isByCard: isByCard,
  );

  Transfer moved(int minor, {String? id, bool isToReview = false}) => Transfer(
    id: id,
    fromId: bank,
    toId: savings,
    day: Day(2026, 12, 19),
    sent: euros(minor),
    received: euros(minor),
    isToReview: isToReview,
  );

  Future<String> found() async => [
    for (final one
        in (await store.entries.watchFound(marked, limit: 50).first).entries)
      one.id,
  ].join(' ');
  Future<int> count() => store.entries.watchToReview().first;
  Future<bool> isMarked(String id) async =>
      (await store.entries.read(id))!.isToReview;

  setUp(() async {
    store = Store(StoreDatabase(NativeDatabase.memory()));
    addTearDown(store.close);
    minute = 0;
    await store.identity.createOwner(owner, change());
    bank = await account('Bank', .current);
    savings = await account('Livret', .savings);
  });

  test('an entry says it, and the marked ones have their list', () async {
    final one = await save(paid(-1200, isToReview: true));
    await save(paid(-800));
    final sent = await save(moved(5000, isToReview: true));
    expect((await isMarked(one), await isMarked(sent)), (true, true));
    // A transfer is one entry, with two rows.
    expect((await found(), await count()), ('$one $sent', 2));
    await save(paid(-1200, id: one));
    await save(moved(5000, id: sent));
    expect((await found(), await count()), ('', 0));
  });

  test('it is put and taken off without touching the rest', () async {
    final one = await save(paid(-1200, isByCard: true));
    final sent = await save(moved(5000));
    final before = await store.accounts.balancesOn(today);
    for (final id in [one, sent]) {
      await store.entries.mark(id, change(), isToReview: true);
      expect(await isMarked(id), isTrue);
    }
    expect(await count(), 2);
    final after = await store.accounts.balancesOn(today);
    expect(
      [for (final one in after) one.balance],
      [for (final one in before) one.balance],
    );
    expect(((await store.entries.read(one))! as Payment).isByCard, isTrue);
    for (final id in [one, sent]) {
      await store.entries.mark(id, change(), isToReview: false);
      expect(await isMarked(id), isFalse);
    }
    expect(await count(), 0);
  });

  test('one that is deleted is not counted, and comes back with it', () async {
    final one = await save(paid(-1200, isToReview: true));
    await store.entries.delete(one, change());
    expect(await count(), 0);
    await store.entries.bringBack(one, change());
    expect((await count(), await isMarked(one)), (1, true));
  });

  test('a part that another account covers is not a second one', () async {
    final one = await save(
      Payment(
        accountId: bank,
        day: today,
        amount: euros(-3200),
        splits: [Split(amount: euros(-3200))],
        cover: (accountId: savings, amount: euros(700)),
        isToReview: true,
      ),
    );
    expect((await found(), await count()), (one, 1));
  });

  group('two entries made one', () {
    Future<ProposedTransfer> pair() async =>
        (await store.transfers.watchProposed().first).single;

    for (final isOut in [true, false]) {
      test('have it when ${isOut ? 'the first' : 'the other'} had it, and '
          'keep it when they are parted', () async {
        final out = await save(paid(-4000, isToReview: isOut));
        final into = await save(paid(4000, from: savings, isToReview: !isOut));
        expect(await store.transfers.join(await pair(), change()), isTrue);
        expect((await isMarked(out), await count()), (true, 1));
        await store.transfers.part(out, change());
        expect((await isMarked(out), await isMarked(into)), (true, true));
      });

      test('undone, each has what it had: ${isOut ? 'out' : 'in'}', () async {
        final out = await save(paid(-4000, isToReview: isOut));
        final into = await save(paid(4000, from: savings, isToReview: !isOut));
        await store.transfers.join(await pair(), change());
        await store.transfers.part(out, change(), isUndo: true);
        expect((await isMarked(out), await isMarked(into)), (isOut, !isOut));
      });
    }

    test('do not have it when none had', () async {
      final out = await save(paid(-4000));
      final into = await save(paid(4000, from: savings));
      await store.transfers.join(await pair(), change());
      expect(await count(), 0);
      // What is marked as one is marked as two, and as one again.
      await store.entries.mark(into, change(), isToReview: true);
      expect((await isMarked(out), await count()), (true, 1));
      final parted = await store.transfers.part(out, change());
      expect(await count(), 2);
      expect(await store.transfers.joinAgain(parted!, change()), isTrue);
      expect((await isMarked(into), await count()), (true, 1));
    });

    test('have how they were paid again when they are parted', () async {
      final out = await save(paid(-4000, isByCard: false));
      await save(paid(4000, from: savings));
      await store.transfers.join(await pair(), change());
      await store.transfers.part(out, change());
      expect(((await store.entries.read(out))! as Payment).isByCard, isFalse);
    });

    test('of another account since, the card of the first says nothing of '
        'it', () async {
      final out = await save(paid(-4000, isByCard: false));
      await save(paid(4000, from: savings));
      await store.transfers.join(await pair(), change());
      final other = await account('Other', .current);
      final joined = (await store.entries.read(out))! as Transfer;
      await save(
        Transfer(
          id: joined.id,
          fromId: other,
          toId: joined.toId,
          day: joined.day,
          sent: joined.sent,
          received: joined.received,
        ),
      );
      await store.transfers.part(out, change());
      final now = (await store.entries.read(out))! as Payment;
      expect((now.accountId, now.isByCard), (other, null));
    });
  });

  test('how it was paid is of a purchase only', () async {
    Future<bool?> said(String id) async =>
        ((await store.entries.read(id))! as Payment).isByCard;
    final one = await save(paid(-1200, isByCard: true));
    final other = await save(paid(-1300, isByCard: false));
    final nothing = await save(paid(-1400));
    final income = await save(paid(1500, isByCard: true));
    expect(
      [
        for (final id in [one, other, nothing, income]) await said(id),
      ],
      [true, false, null, null],
    );
    await save(paid(1200, id: one, isByCard: true));
    expect(await said(one), isNull);
  });
}
