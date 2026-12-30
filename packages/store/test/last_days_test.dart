import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// Money that only works in some places, or until a date (`LED-015`).
void main() {
  late Store store;
  late String bank;
  late String shop;
  var minute = 0;
  final eur = Currency.of('EUR');
  Money euros(int minor) => Money(minor, eur);
  Change change() => changeAt(++minute);
  final march = Day(2027, 3, 31);
  final june = Day(2027, 6, 30);
  const only = AccountLimits(onlyAt: 'Amazon', beyond: .stop);

  Future<String> account(
    String name, {
    int opening = 0,
    String? id,
    AccountLimits? limits,
    Day? until,
    bool isOpeningKnown = true,
  }) => store.accounts.save(
    Account(
      id: id,
      name: name,
      type: .current,
      country: 'FR',
      opening: euros(opening),
      openingDay: Day(2026, 12, 1),
      isOpeningKnown: isOpeningKnown,
      limits: limits,
      openingExpiresOn: until,
    ),
    change(),
  );

  Future<String> save(Entry entry) async =>
      (await store.entries.save([entry], change())).single;

  Payment moved(int minor, int day, {String? id, Day? until, Cover? cover}) =>
      Payment(
        id: id,
        accountId: shop,
        day: Day(2026, 12, day),
        amount: euros(minor),
        splits: [Split(amount: euros(minor))],
        expiresOn: until,
        cover: cover,
      );

  Future<LimitedToday> today_([Day? day]) async =>
      (await store.accounts.watchLimited(day ?? today).first).singleWhere(
        (one) => one.account.id == shop,
      );

  Future<List<String>> left([Day? day]) async {
    final LimitedToday(:days) = await today_(day);
    return [
      for (final (:on, :left, keptBefore: _) in days.open) '$on ${left.minor}',
      for (final (:on, :left, keptBefore: _) in days.passed)
        'passed $on ${left.minor}',
    ];
  }

  setUp(() async {
    store = Store(StoreDatabase(NativeDatabase.memory()));
    addTearDown(store.close);
    minute = 0;
    await store.identity.createOwner(owner, change());
    bank = await account('Bank', opening: 100000);
    shop = await account('Amazon', limits: only);
  });

  test('where its money works is a limit, and is kept', () async {
    final id = await account(
      'Club',
      opening: 4000,
      limits: const AccountLimits(onlyAt: ' Offres du CE ', beyond: .stop),
      until: june,
    );
    final read = (await store.accounts.read(id))!;
    expect(
      (read.limits!.onlyAt, read.openingExpiresOn),
      ('Offres du CE', june),
    );
    // Without limits nothing says it, and it is there when they come back.
    await account('Club', id: id, opening: 4000, until: june);
    final plain = (await store.accounts.read(id))!;
    expect((plain.limits, plain.openingExpiresOn), (null, june));
    expect(await store.accounts.limitedOn(today), hasLength(1));
    // The form counts what one sees: a picture is one, whatever it takes.
    final long = '${'a' * 99}👨‍👩‍👧';
    await account(
      'Club',
      id: id,
      limits: AccountLimits(onlyAt: long, beyond: .stop),
    );
    expect((await store.accounts.read(id))!.limits!.onlyAt, long);
    for (final wrong in ['', '  ']) {
      await expectLater(
        account(
          'Club',
          limits: AccountLimits(onlyAt: wrong, beyond: .stop),
        ),
        throwsArgumentError,
      );
    }
  });

  group('two entries that are one transfer', () {
    Future<String> paid(int minor) => save(
      Payment(
        accountId: bank,
        day: today,
        amount: euros(minor),
        splits: [Split(amount: euros(minor))],
      ),
    );
    Future<List<ProposedTransfer>> pairs() =>
        store.transfers.watchProposed().first;

    test('keep the last day of what arrived', () async {
      final out = await paid(-4000);
      final came = await save(moved(4000, 22, until: march));
      final pair = (await pairs()).single;
      expect(await store.transfers.join(pair, change()), isTrue);
      expect((await store.entries.read(out))!.expiresOn, march);
      expect(await left(), ['$march 4000']);
      await store.transfers.part(out, change(), isUndo: true);
      expect((await store.entries.read(came))!.expiresOn, march);
      expect((await store.entries.read(out))!.expiresOn, isNull);
      expect(await left(), ['$march 4000']);
    });

    test('are none when one takes off what nobody used', () async {
      final day = Day(2026, 12, 15);
      await save(moved(4000, 2, until: day));
      await paid(4000);
      final off = await save(moved(-4000, 22, until: day));
      expect(await pairs(), isEmpty);
      await save(moved(-4000, 22, id: off));
      expect(await pairs(), hasLength(1));
    });
  });

  test('it pays what it holds, and stops when nobody pays the rest', () async {
    await save(moved(3000, 10));
    final all = (await store.accounts.limitsOn(shop, today))!;
    expect(all.shareOf(euros(5000), today).rest, euros(2000));
    // The one that paid the rest is put away: the place is still said.
    await account(
      'Amazon',
      id: shop,
      limits: AccountLimits(
        onlyAt: 'Amazon',
        beyond: .rest,
        restAccountId: bank,
      ),
    );
    await store.accounts.archive(bank, change());
    final alone = (await store.accounts.limitsOn(shop, today))!.limits;
    expect((alone.beyond, alone.onlyAt), (BeyondLimit.stop, 'Amazon'));
  });

  test('the oldest amount goes first, whatever took it', () async {
    await account(
      'Amazon',
      id: shop,
      opening: 1000,
      limits: only,
      until: march,
    );
    await save(moved(3000, 5, until: june));
    expect(await left(), ['2027-03-31 1000', '2027-06-30 3000']);
    await save(moved(-1500, 6));
    expect(await left(), ['2027-06-30 2500']);
    // What another account covers is not taken from it.
    await save(moved(-900, 7, cover: (accountId: bank, amount: euros(400))));
    expect(await left(), ['2027-06-30 2000']);
    // Nor what is to come.
    await save(moved(-500, 28));
    expect(await left(), ['2027-06-30 2000']);
    expect((await today_()).balance, euros(2000));
  });

  test('of a transfer, what arrives has the date', () async {
    final id = await save(
      Transfer(
        fromId: bank,
        toId: shop,
        day: Day(2026, 12, 20),
        sent: euros(3800),
        received: euros(3800),
        expiresOn: june,
      ),
    );
    expect(await left(), ['2027-06-30 3800']);
    final read = (await store.entries.read(id))! as Transfer;
    expect(read.expiresOn, june);
    // Read from its other side, the same. Turned round, it is not of the bank.
    await save(
      Transfer(
        id: id,
        fromId: shop,
        toId: bank,
        day: read.day,
        sent: read.sent,
        received: read.received,
      ),
    );
    expect(await left(), isEmpty);
    expect((await store.entries.read(id))!.expiresOn, isNull);
  });

  test('what is older than the opening balance is in it', () async {
    await store.entries.save([
      Payment(
        accountId: shop,
        day: Day(2026, 11, 20),
        amount: euros(3000),
        splits: [Split(amount: euros(3000))],
        expiresOn: june,
      ),
    ], change());
    expect(await left(), isEmpty);
    // Nobody gave one: then nothing is in it.
    await account('Amazon', id: shop, limits: only, isOpeningKnown: false);
    expect(await left(), ['2027-06-30 3000']);
  });

  test('what is taken off is no purchase of that day', () async {
    await account(
      'Amazon',
      id: shop,
      limits: const AccountLimits(
        onlyAt: 'Amazon',
        beyond: .stop,
        dayMostMinor: 2500,
      ),
    );
    await save(moved(8000, 1, until: Day(2026, 12, 15)));
    await save(moved(-3000, today.day, until: Day(2026, 12, 15)));
    expect((await today_()).left, euros(2500));
    expect((await store.accounts.limitsOn(shop, today))!.spent, euros(0));
    await save(moved(-1200, today.day));
    expect((await today_()).left, euros(1300));
  });

  test('what has passed goes with one entry that names it', () async {
    await save(moved(3000, 2, until: Day(2026, 12, 15)));
    await save(moved(4000, 3, until: june));
    expect(await left(), ['2027-06-30 4000', 'passed 2026-12-15 3000']);
    final id = await save(moved(-3000, 22, until: Day(2026, 12, 15)));
    expect(await left(), ['2027-06-30 4000']);
    final read = (await store.entries.read(id))!;
    expect(read.expiresOn, Day(2026, 12, 15));
    await store.entries.delete(id, change());
    expect(await left(), ['2027-06-30 4000', 'passed 2026-12-15 3000']);
  });
}
