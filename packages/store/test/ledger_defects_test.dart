import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// Defects found by reading and running the ledger after it was written, one
/// test for each.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final eur = Currency.of('EUR');
  final day = Day(2026, 3, 3);
  late StoreDatabase db;
  late Store store;
  setUp(() async {
    db = StoreDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    store = Store(db);
    await store.identity.createOwner(owner, changeAt(0));
  });

  Future<String> account(String name) => store.accounts.save(
    Account(
      name: name,
      type: AccountType.current,
      country: 'FR',
      opening: Money(0, eur),
      openingDay: day,
    ),
    changeAt(1),
  );

  Payment spend(
    String account,
    int minor, {
    String? id,
    String? payee,
    String? rawText,
    List<Split>? splits,
    Set<String> tags = const {},
  }) => Payment(
    id: id,
    accountId: account,
    day: day,
    amount: Money(minor, eur),
    splits: splits ?? [Split(amount: Money(minor, eur))],
    payee: payee,
    rawText: rawText,
    tags: tags,
  );

  Future<String> save(Entry entry) async =>
      (await store.entries.save([entry], changeAt(2))).single;

  Future<Category> named(String key) async =>
      (await store.categories.watch().first).firstWhere(
        (category) => category.nameKey == key,
      );

  Future<List<Map<String, Object?>>> rows(String sql) async => [
    for (final row in await db.customSelect(sql).get()) row.data,
  ];

  group('every open list', () {
    test('hears of a change, whichever was opened first', () async {
      final seen = <String, Object?>{};
      void listen<T>(String name, Stream<T> list, Object? Function(T) show) {
        addTearDown(list.listen((value) => seen[name] = show(value)).cancel);
      }

      final id = await account('Courant');
      listen('categories', store.categories.watch(), (all) => all.length);
      listen('accounts', store.accounts.watch(), (all) => all.length);
      listen(
        'balance',
        store.accounts.watchBalances(day),
        (all) => all.single.balance.minor,
      );
      listen('entries', store.entries.watchLatest(limit: 9), (e) => e.length);
      listen('payees', store.payees.watch(), (all) => all.length);
      await pumpEventQueue();
      await save(spend(id, -500, payee: 'Un'));
      await pumpEventQueue();
      expect(seen, {
        'categories': 57,
        'accounts': 1,
        'balance': -500,
        'entries': 1,
        'payees': 1,
      });
    });

    test('gives its present state to a second listener', () async {
      await account('Courant');
      final list = store.accounts.watchBalances(day);
      final first = list.listen((_) {});
      addTearDown(first.cancel);
      await pumpEventQueue();
      expect((await list.first).single.balance.minor, 0);
    });

    test('keeps what it shows while the other opener writes, then follows '
        'it', () async {
      final folder = newFolder();
      final vault = FakeVault();
      final app = (await open(folder, vault) as StoreOpened).store;
      final task = (await open(
        folder,
        vault,
        opener: Opener.background,
      ) as StoreOpened).store;
      await app.identity.createOwner(owner, changeAt(0));
      final id = await app.accounts.save(
        Account(
          name: 'Courant',
          type: AccountType.current,
          country: 'FR',
          opening: Money(0, eur),
          openingDay: day,
        ),
        changeAt(1),
      );
      final seen = StreamIterator(app.accounts.watchBalances(day));
      addTearDown(seen.cancel);
      await seen.moveNext();
      expect(seen.current.single.balance.minor, 0);
      await task.entries.save([spend(id, -7)], changeAt(3));

      final other = openRaw(folder, vault.written.single)
        ..execute('BEGIN IMMEDIATE');
      final next = seen.moveNext();
      app.refresh();
      // Longer than an opener waits for another one.
      await Future<void>.delayed(const Duration(milliseconds: 5500));
      other.execute('ROLLBACK');
      expect(await next, isTrue);
      expect(seen.current.single.balance.minor, -7);
    });
  });

  test('an amount that would overflow the sums is refused', () async {
    final id = await account('Courant');
    await expectLater(
      save(spend(id, 9223372036854775807)),
      throwsA(isA<EntryRefused>()),
    );
    await expectLater(
      store.accounts.save(
        Account(
          name: 'Autre',
          type: AccountType.cash,
          country: 'FR',
          opening: Money(9223372036854775807, eur),
          openingDay: day,
        ),
        changeAt(2),
      ),
      throwsArgumentError,
    );
  });

  test('an account remembers that its opening balance was not given', () async {
    await account('Courant');
    final known = (await store.accounts.watch().first).single;
    expect(known.isOpeningKnown, isTrue);
    await store.accounts.save(
      Account(
        id: known.id,
        name: known.name,
        type: known.type,
        country: known.country,
        opening: known.opening,
        openingDay: known.openingDay,
        isOpeningKnown: false,
      ),
      changeAt(2),
    );
    expect((await store.accounts.watch().first).single.isOpeningKnown, isFalse);
  });

  group('a transfer', () {
    late String here;
    late String there;
    late String elsewhere;
    late String id;

    Future<Map<Object?, String>> legs() async => {
      for (final row in await rows(
        'SELECT account_id, amount_minor, status, external_ref '
        'FROM "transaction"',
      ))
        row['account_id']:
            '${row['amount_minor']} ${row['status']} ${row['external_ref']}',
    };

    Transfer between(String from, String to, {String? id}) => Transfer(
      id: id,
      fromId: from,
      toId: to,
      day: day,
      sent: Money(100, eur),
      received: Money(100, eur),
    );

    setUp(() async {
      here = await account('Un');
      there = await account('Deux');
      elsewhere = await account('Trois');
      id = await save(between(here, there));
      await db.customStatement(
        'UPDATE "transaction" SET status = ?, external_ref = ? '
        'WHERE account_id = ?',
        ['cleared', 'REF', here],
      );
    });

    test('turned round leaves each account what its bank said', () async {
      await save(between(there, here, id: id));
      expect(await legs(), {
        here: '100 cleared REF',
        there: '-100 pending null',
      });
    });

    test('moved to another account forgets what the bank said', () async {
      await save(between(elsewhere, there, id: id));
      expect(await legs(), {
        elsewhere: '-100 pending null',
        there: '100 pending null',
      });
    });
  });

  test('a part never takes over what the app thought of another', () async {
    final id = await account('Courant');
    final [groceries, coffee] = [
      await named('food.groceries'),
      await named('food.coffee'),
    ];
    Split part(int minor, String category) =>
        Split(amount: Money(minor, eur), categoryId: category);
    final entry = await save(
      spend(
        id,
        -300,
        splits: [part(-100, groceries.id!), part(-200, coffee.id!)],
      ),
    );
    await db.customStatement(
      'UPDATE transaction_split SET confidence_bp = 4200, confirmed_at = 5 '
      'WHERE category_id = ?',
      [groceries.id],
    );
    Future<Object?> confidence() async => (await rows(
      'SELECT confidence_bp FROM transaction_split '
      'WHERE deleted_at IS NULL ORDER BY sort_order',
    )).first['confidence_bp'];

    await save(
      spend(
        id,
        -300,
        id: entry,
        splits: [part(-150, groceries.id!), part(-150, coffee.id!)],
      ),
    );
    expect(await confidence(), 4200);
    await save(spend(id, -200, id: entry, splits: [part(-200, coffee.id!)]));
    expect(await confidence(), isNull);
  });

  group('a payee that was merged away', () {
    late String gone;
    late String kept;
    setUp(() async {
      final id = await account('Courant');
      await save(spend(id, -1, payee: 'Un', rawText: 'CB 12'));
      await save(spend(id, -2, payee: 'Deux'));
      final payees = await store.payees.watch().first;
      gone = payees.firstWhere((payee) => payee.name == 'Un').id;
      kept = payees.firstWhere((payee) => payee.name == 'Deux').id;
      await db.customStatement(
        "UPDATE payee SET cancel_url = 'https://x', cancel_notes = 'n' "
        'WHERE id = ?',
        [gone],
      );
      await store.payees.merge(from: gone, into: kept, change: changeAt(3));
    });

    test('takes no transaction back', () async {
      await expectLater(
        store.payees.claim(gone, 'CB 12', changeAt(4)),
        throwsStateError,
      );
    });

    test('leaves how to cancel it', () async {
      expect(await rows("SELECT cancel_url FROM payee WHERE id = '$kept'"), [
        {'cancel_url': 'https://x'},
      ]);
    });

    test('and a category merged away is not a usual one', () async {
      final [coffee, bakery] = [
        (await named('food.coffee')).id!,
        (await named('food.restaurants')).id!,
      ];
      await store.categories.merge(
        from: coffee,
        into: bakery,
        change: changeAt(4),
      );
      await expectLater(
        store.payees.setUsualCategory(kept, coffee, changeAt(5)),
        throwsArgumentError,
      );
      await store.payees.setUsualCategory(kept, bakery, changeAt(5));
    });
  });

  test('a name given to every transaction with the same text counts the ones '
      'to be seen', () async {
    final id = await account('Courant');
    await save(spend(id, -1, payee: 'Un', rawText: 'CB 12'));
    final deleted = await save(spend(id, -2, rawText: 'CB 12'));
    await store.entries.delete(deleted, changeAt(3));
    final payee = (await store.payees.watch().first).single.id;
    expect(await store.payees.claim(payee, 'CB 12', changeAt(4)), 1);
  });

  group('a category', () {
    Category as(Category category, String name, {CategoryNature? nature}) =>
        Category(
          id: category.id,
          name: name,
          kind: category.kind,
          nature: nature ?? category.nature,
          icon: category.icon,
          colour: category.colour,
        );

    test('of the app is still found once the user renamed it', () async {
      final cash = await named('other.untracked_cash');
      await store.categories.save(
        as(cash, 'Petites dépenses'),
        changeAt(2),
        language: 'fr',
      );
      final all = await store.categories.watch().first;
      final found = all.where(
        (category) => category.system == SystemCategory.untrackedCash,
      );
      expect(found.single.nameIn('fr'), 'Petites dépenses');
      expect({
        for (final category in all) ?category.system,
      }, SystemCategory.values.toSet()..remove(SystemCategory.unexplained));
    });

    test('edited in the other language keeps its translations', () async {
      final food = await named('food.groceries');
      await store.categories.save(
        as(food, 'Groceries', nature: CategoryNature.discretionary),
        changeAt(2),
        language: 'en',
      );
      final edited = await named('food.groceries');
      expect(edited.nameIn('fr'), food.nameIn('fr'));
      // The word of the other language is a new name here.
      await store.categories.save(
        as(food, food.nameIn('fr')),
        changeAt(3),
        language: 'en',
      );
      final renamed = (await store.categories.watch().first).firstWhere(
        (category) => category.id == food.id,
      );
      expect(renamed.nameIn('en'), food.nameIn('fr'));
    });
  });

  test('the lists that grow are read through an index', () async {
    Future<String> plan(String sql) async =>
        (await rows('EXPLAIN QUERY PLAN $sql')).map((r) => r['detail']).join();
    expect(
      await plan(
        'SELECT * FROM "transaction" '
        "WHERE household_id = 'x' AND deleted_at IS NULL "
        'ORDER BY date DESC, created_at DESC, id DESC LIMIT 9',
      ),
      contains('transaction_household_date'),
    );
    expect(
      await plan(
        'SELECT * FROM "transaction" '
        "WHERE deleted_at IS NULL AND account_id = 'x' "
        'ORDER BY date DESC, created_at DESC, id DESC LIMIT 9',
      ),
      contains('transaction_account_date'),
    );
    expect(
      await plan(
        "SELECT * FROM payee_alias WHERE household_id = 'x' AND pattern = 'x'",
      ),
      contains('payee_alias_pattern'),
    );
  });
}
