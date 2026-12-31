import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
Day march(int day) => Day(2026, 3, day);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late StoreDatabase db;
  late Store store;
  setUp(() async {
    db = StoreDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    store = Store(db);
    await store.identity.createOwner(owner, changeAt(0));
  });

  Future<List<Object?>> column(String sql) async => [
    for (final row in await db.customSelect(sql).get()) row.data.values.first,
  ];

  /// The identifier of a shipped category.
  Future<String> category(String key) async =>
      (await column("SELECT id FROM category WHERE name_key = '$key'")).single!
          as String;

  Future<String> account(
    String name, {
    Currency? currency,
    int opening = 0,
    AccountType type = AccountType.current,
  }) => store.accounts.save(
    Account(
      name: name,
      type: type,
      country: 'FR',
      opening: Money(opening, currency ?? eur),
      openingDay: march(1),
    ),
    changeAt(1),
  );

  Payment spend(
    String account,
    int minor, {
    String? id,
    int day = 3,
    List<Split>? splits,
    String? payee,
    Set<String> tags = const {},
    String? rawText,
    Currency? currency,
    String? categoryId,
  }) {
    final amount = Money(minor, currency ?? eur);
    return Payment(
      id: id,
      accountId: account,
      day: march(day),
      amount: amount,
      splits: splits ?? [Split(amount: amount, categoryId: categoryId)],
      payee: payee,
      tags: tags,
      rawText: rawText,
    );
  }

  Future<String> save(Entry entry, [int at = 2]) async =>
      (await store.entries.save([entry], changeAt(at))).single;

  Future<Map<String, int>> balances(Day day) async => {
    for (final AccountBalance(:account, :balance)
        in await store.accounts.watchBalances(day).first)
      account.name: balance.minor,
  };

  test('what is written together is kept whole, or not at all', () async {
    final paris = await account('Paris');
    Future<void> both({required bool fails}) => store.together(() async {
      await store.entries.save([spend(paris, -900)], changeAt(2));
      await store.settings.write(SettingKey.draft, '', now: DateTime.utc(2026));
      if (fails) throw StateError('stopped');
    });
    Future<int> count() async =>
        (await store.entries.watchLatest(limit: 9).first).length;
    await expectLater(both(fails: true), throwsStateError);
    expect(
      (await count(), await store.settings.read(SettingKey.draft)),
      (0, null),
    );
    await both(fails: false);
    expect(
      (await count(), await store.settings.read(SettingKey.draft)),
      (1, ''),
    );
  });

  test('the country of a purchase is kept when it is not the one of its '
      'account (CUR-006)', () async {
    final paris = await account('Paris');
    Future<(String?, Object?)> country(String id) async => (
      (await store.entries.read(id))! is Payment
          ? ((await store.entries.read(id))! as Payment).country
          : null,
      (await column(
        'SELECT jurisdiction_override FROM "transaction" '
        "WHERE id = '$id'",
      )).single,
    );
    Payment paid(String? country, {String? id}) => Payment(
      id: id,
      accountId: paris,
      day: march(3),
      amount: Money(-1000, eur),
      splits: [Split(amount: Money(-1000, eur))],
      country: country,
    );
    final id = await save(paid('TN'));
    expect(await country(id), ('TN', 'TN'));
    // The country of the account is no other country: nothing is written, and
    // the purchase follows the account.
    await save(paid('FR', id: id), 3);
    expect(await country(id), (null, null));
    await save(paid('TN', id: id), 4);
    await save(paid(null, id: id), 5);
    expect(await country(id), (null, null));
    for (final wrong in ['', 'F', 'FRA', 'fr']) {
      await expectLater(
        save(paid(wrong), 6),
        throwsA(isA<ArgumentError>()),
        reason: wrong,
      );
    }
  });

  test('a month of invented transactions gives the right balance on every '
      'account at every date', () async {
    final ids = <String, String>{};
    final currencies = <String, Currency>{};
    final entries = <Entry>[];
    final gone = <int>[];
    var days = 0;
    for (final line in File('test/fixtures/month.txt').readAsLinesSync()) {
      if (line.startsWith('#')) continue;
      final [kind, ...cells] = line.split(' | ');
      switch (kind) {
        case 'account':
          currencies[cells[0]] = Currency.of(cells[1]);
          ids[cells[0]] = await account(
            cells[0],
            currency: Currency.of(cells[1]),
            opening: int.parse(cells[2]),
          );
        case 'pay' || 'gone':
          if (kind == 'gone') gone.add(entries.length);
          final currency = currencies[cells[1]]!;
          final amount = Money(int.parse(cells[2]), currency);
          entries.add(
            Payment(
              accountId: ids[cells[1]]!,
              day: Day.parse(cells[0]),
              amount: amount,
              payee: cells[3],
              splits: [
                for (final part in cells[4].split(' '))
                  if (part.split('=') case [final key, ...final minor])
                    Split(
                      amount: minor.isEmpty
                          ? amount
                          : Money(int.parse(minor.single), currency),
                      categoryId: await category(key),
                      source: CategorySource.user,
                    ),
              ],
            ),
          );
        case 'move':
          final amount = Money(int.parse(cells[3]), currencies[cells[1]]!);
          entries.add(
            Transfer(
              fromId: ids[cells[1]]!,
              toId: ids[cells[2]]!,
              day: Day.parse(cells[0]),
              arrivalDay: Day.parse(cells[4]),
              sent: amount,
              received: amount,
            ),
          );
        case 'balance':
          if (days++ == 0) {
            final saved = await store.entries.save(entries, changeAt(2));
            for (final index in gone) {
              await store.entries.delete(saved[index], changeAt(3));
            }
          }
          expect(await balances(Day.parse(cells[0])), {
            for (final (index, name) in ids.keys.indexed)
              name: int.parse(cells[index + 1]),
          }, reason: cells[0]);
      }
    }
    expect(days, 32);
    expect(await column('SELECT count(*) FROM payee'), [9]);
    expect(await column(brokenSplits), isEmpty);
  });

  test('eng_001_v_3', () async {
    final id = await account('Courant', opening: 10000);
    await save(spend(id, -1450, day: 2));
    final gone = await save(spend(id, -500, day: 4));
    expect(await balances(march(4)), {'Courant': 8050});
    await store.entries.delete(gone, changeAt(3));
    expect(await balances(march(4)), {'Courant': 8550});
    await store.entries.bringBack(gone, changeAt(4));
    expect(await balances(march(4)), {'Courant': 8050});
  });

  group('an account', () {
    test('keeps its currency once it has a transaction, even a deleted '
        'one', () async {
      final id = await account('Courant');
      Account as(Currency currency) => Account(
        id: id,
        name: 'Autre',
        type: AccountType.card,
        country: 'TN',
        opening: Money(5, currency),
        openingDay: march(2),
        convertibility: Convertibility.localOnly,
        isOnBudget: false,
        institution: 'Banque',
      );
      await store.accounts.save(as(tnd), changeAt(2));
      final gone = await save(spend(id, -10, currency: tnd));
      await store.entries.delete(gone, changeAt(3));
      await expectLater(
        store.accounts.save(as(eur), changeAt(4)),
        throwsA(isA<CurrencyIsFixed>()),
      );
      await store.accounts.save(as(tnd), changeAt(4));
      final now = (await store.accounts.watch().first).single;
      expect(
        (now.name, now.type, now.country, now.opening, now.openingDay),
        ('Autre', AccountType.card, 'TN', Money(5, tnd), march(2)),
      );
      expect(
        (now.convertibility, now.isOnBudget, now.institution),
        (Convertibility.localOnly, false, 'Banque'),
      );
      expect(await store.accounts.isCurrencyFixed(id), isTrue);
    });

    test('opens the pocket of its currency once', () async {
      await account('Un');
      await account('Deux');
      await account('Trois', currency: tnd);
      expect(
        await column(
          'SELECT currency || sort_order || is_hidden FROM pocket_setting '
          'ORDER BY sort_order',
        ),
        ['EUR00', 'TND10'],
      );
      await expectLater(
        account('Or', currency: Currency.of('XAU')),
        throwsArgumentError,
      );
    });

    test('is put in order, archived last, and brought back', () async {
      final [one, two, three] = [
        await account('1'),
        await account('2'),
        await account('3'),
      ];
      Future<List<String>> names() async => [
        for (final account in await store.accounts.watch().first)
          '${account.name}${account.isArchived ? '-' : ''}',
      ];
      await store.accounts.reorder([three, one, two], changeAt(2));
      expect(await names(), ['3', '1', '2']);
      await store.accounts.archive(three, changeAt(3));
      expect(await names(), ['1', '2', '3-']);
      await store.accounts.bringBack(three, changeAt(4));
      expect(await names(), ['3', '1', '2']);
    });
  });

  group('a payment', () {
    test('comes back as it was typed', () async {
      final id = await account('Courant');
      final food = await category('food.groceries');
      final saved = await save(
        Payment(
          accountId: id,
          day: march(3),
          amount: Money(-3000, eur),
          splits: [
            Split(
              amount: Money(-1800, eur),
              categoryId: food,
              source: CategorySource.user,
            ),
            Split(amount: Money(-1200, eur), memo: ' cadeau '),
          ],
          payee: ' Crèmerie ',
          note: 'au marché',
          tags: {'Vacances', 'été'},
          rawText: 'CB CREMERIE',
          occurredAt: now,
          status: EntryStatus.cleared,
          source: EntrySource.share,
        ),
      );
      final entry = (await store.entries.read(saved))! as Payment;
      expect(entry.amount, Money(-3000, eur));
      expect(
        (entry.day, entry.note, entry.rawText),
        (march(3), 'au marché', 'CB CREMERIE'),
      );
      expect(entry.payee, 'Crèmerie');
      expect(entry.tags, {'Vacances', 'été'});
      expect(
        (entry.occurredAt, entry.status, entry.source),
        (now, EntryStatus.cleared, EntrySource.share),
      );
      expect(
        [for (final s in entry.splits) (s.amount.minor, s.categoryId, s.memo)],
        [(-1800, food, null), (-1200, null, 'cadeau')],
      );
      expect(entry.splits.map((split) => split.source), [
        CategorySource.user,
        CategorySource.none,
      ]);
    });

    test('is refused, with all that came with it, when it does not add '
        'up', () async {
      final id = await account('Courant');
      final wrong = spend(
        id,
        -3000,
        splits: [Split(amount: Money(-2900, eur))],
      );
      await expectLater(
        store.entries.save([spend(id, -5, payee: 'Un'), wrong], changeAt(2)),
        throwsA(isA<EntryRefused>()),
      );
      expect(await column('SELECT count(*) FROM "transaction"'), [0]);
      expect(await column('SELECT count(*) FROM payee'), [0]);
      await expectLater(
        save(spend(id, -5, currency: tnd)),
        throwsA(isA<EntryRefused>()),
      );
      await expectLater(save(spend('x', -5)), throwsArgumentError);
      await expectLater(
        save(spend(id, -5, categoryId: 'x')),
        throwsA(isA<EntryRefused>()),
      );
    });

    test('is changed in place, its parts and tags with it', () async {
      final id = await account('Courant');
      final saved = await save(
        spend(
          id,
          -300,
          tags: {'a', 'b'},
          splits: [
            Split(amount: Money(-100, eur)),
            Split(amount: Money(-200, eur)),
          ],
        ),
      );
      final first = await column(
        'SELECT id FROM transaction_split ORDER BY sort_order',
      );
      await save(spend(id, -400, id: saved, tags: {'B', 'c'}), 3);
      var entry = (await store.entries.read(saved))! as Payment;
      expect(entry.splits.single.amount.minor, -400);
      expect(entry.tags, {'b', 'c'});
      expect(
        await column(
          'SELECT id FROM transaction_split WHERE deleted_at IS NULL',
        ),
        [first.first],
      );
      // A tag taken off and put back.
      await save(spend(id, -400, id: saved, tags: {'a'}), 4);
      entry = (await store.entries.read(saved))! as Payment;
      expect(entry.tags, {'a'});
      expect(await column('SELECT count(*) FROM transaction_tag'), [3]);
      expect(await column('SELECT count(*) FROM tag'), [3]);
    });

    test('recorded over 14 days late is history, and stays so', () async {
      final id = await account('Courant');
      final late = await save(spend(id, -5));
      await save(
        Payment(
          accountId: id,
          day: today,
          amount: Money(-5, eur),
          splits: [Split(amount: Money(-5, eur))],
        ),
      );
      const flags = 'SELECT is_history FROM "transaction" ORDER BY id';
      expect(await column(flags), [1, 0]);
      await store.entries.save([
        Payment(
          id: late,
          accountId: id,
          day: today,
          amount: Money(-5, eur),
          splits: [Split(amount: Money(-5, eur))],
        ),
      ], changeAt(3));
      expect(await column(flags), [1, 0]);
    });

    test('a refund is money back in an expense category', () async {
      final id = await account('Courant');
      final food = await category('food.groceries');
      await save(spend(id, 500, categoryId: food));
      await save(spend(id, -2000, categoryId: food));
      expect(
        await column(
          'SELECT sum(s.amount_minor) FROM transaction_split s '
          "WHERE s.category_id = '$food'",
        ),
        [-1500],
      );
    });
  });

  group('a transfer', () {
    late String from;
    late String to;
    setUp(() async {
      from = await account('Courant', opening: 1000);
      to = await account('Espèces', type: AccountType.cash);
    });
    Transfer move(int minor, {String? id, int? arrives, String? note}) =>
        Transfer(
          id: id,
          fromId: from,
          toId: to,
          day: march(3),
          arrivalDay: arrives == null ? null : march(arrives),
          sent: Money(minor, eur),
          received: Money(minor, eur),
          note: note,
          tags: const {'dab'},
        );

    test('is two rows that point at each other, with no part', () async {
      final id = await save(move(200, arrives: 5));
      expect(await column(brokenPeers), isEmpty);
      expect(await column('SELECT count(*) FROM transaction_split'), [0]);
      expect(await balances(march(4)), {'Courant': 800, 'Espèces': 0});
      expect(await balances(march(5)), {'Courant': 800, 'Espèces': 200});
      final entries = await store.entries.watchLatest(limit: 9).first;
      final entry = entries.single as Transfer;
      expect(
        (entry.id, entry.sent.minor, entry.arrivalDay, entry.tags.single),
        (id, 200, march(5), 'dab'),
      );
      for (final account in [from, to]) {
        final seen = await store.entries
            .watchLatest(limit: 9, accountId: account)
            .first;
        expect((seen.single as Transfer).id, id);
      }
    });

    test('is changed and deleted as one, from either row', () async {
      final id = await save(move(200));
      final other =
          (await column('SELECT id FROM "transaction" WHERE id != \'$id\''))
                  .single!
              as String;
      expect(await save(move(300, id: other, note: 'x'), 3), id);
      expect(await balances(march(3)), {'Courant': 700, 'Espèces': 300});
      expect(await column('SELECT note FROM "transaction"'), ['x', 'x']);
      await store.entries.delete(other, changeAt(4));
      expect(await balances(march(3)), {'Courant': 1000, 'Espèces': 0});
      expect(await store.entries.read(id), isNull);
      await store.entries.bringBack(id, changeAt(5));
      expect(await balances(march(3)), {'Courant': 700, 'Espèces': 300});
    });

    test('never becomes a payment, nor a payment a transfer', () async {
      final id = await save(move(200));
      await expectLater(save(spend(from, -5, id: id)), throwsArgumentError);
      final paid = await save(spend(from, -5));
      await expectLater(save(move(200, id: paid)), throwsArgumentError);
      await expectLater(save(move(-3)), throwsA(isA<EntryRefused>()));
    });
  });

  test('a deleted purchase takes its fee with it, and only that', () async {
    final id = await account('Courant', opening: 1000);
    final bought = await save(spend(id, -100));
    final fee = await save(spend(id, -3));
    final old = await save(spend(id, -7));
    await db.customStatement(
      "UPDATE \"transaction\" SET fee_of_id = '$bought' "
      "WHERE id IN ('$fee', '$old')",
    );
    await store.entries.delete(old, changeAt(3));
    await store.entries.delete(bought, changeAt(4));
    expect(await balances(march(3)), {'Courant': 1000});
    await store.entries.bringBack(bought, changeAt(5));
    // The fee deleted before stays deleted.
    expect(await balances(march(3)), {'Courant': 897});
  });

  test('the latest entries come first, as many as asked', () async {
    final id = await account('Courant');
    for (final day in [5, 9, 1, 9]) {
      await save(spend(id, -day, day: day));
    }
    final entries = await store.entries.watchLatest(limit: 3).first;
    expect(entries.map((entry) => entry.day.day), [9, 9, 5]);
  });

  test('all entries are read oldest first, a transfer once', () async {
    final current = await account('Courant');
    final savings = await account('Livret', type: AccountType.savings);
    final food = await category('food');
    Payment paid(int day, {List<Fee> fees = const []}) => Payment(
      accountId: current,
      day: march(day),
      amount: Money(-100 * day, eur),
      splits: [Split(amount: Money(-100 * day, eur), categoryId: food)],
      fees: fees,
    );
    final ids = await store.entries.save([
      paid(20),
      paid(3),
      Transfer(
        fromId: current,
        toId: savings,
        day: march(10),
        sent: Money(500, eur),
        received: Money(500, eur),
      ),
      paid(12),
    ], changeAt(2));
    await store.entries.delete(ids.last, changeAt(3));
    Future<List<String?>> read({Day? from, Day? to}) async => [
      for (final entry in await store.entries.readAll(from: from, to: to))
        entry.id,
    ];
    expect(await read(), [ids[1], ids[2], ids[0]]);
    expect(await read(from: march(10)), [ids[2], ids[0]]);
    expect(await read(to: march(10)), [ids[1], ids[2]]);
    expect(await read(from: march(4), to: march(9)), isEmpty);
  });

  test('a transfer is read on the day it arrived too, and once', () async {
    final id = await account('Courant');
    final other = await account('Livret');
    final [moved] = await store.entries.save([
      Transfer(
        fromId: id,
        toId: other,
        day: march(3),
        arrivalDay: march(5),
        sent: Money(100, Currency.of('EUR')),
        received: Money(100, Currency.of('EUR')),
      ),
    ], changeAt(2));
    Future<List<String?>> read({Day? from, Day? to}) async => [
      for (final entry in await store.entries.readAll(from: from, to: to))
        entry.id,
    ];
    expect(await read(), [moved]);
    expect(await read(from: march(5), to: march(5)), [moved]);
    expect(await read(from: march(4), to: march(4)), isEmpty);
  });

  test('a list is told of a change of what it shows', () async {
    final id = await account('Courant');
    final seen = <String?>[];
    final listening = store.entries
        .watchLatest(limit: 9)
        .listen(
          (entries) => seen.add(
            entries.isEmpty ? null : (entries.single as Payment).payee,
          ),
        );
    addTearDown(listening.cancel);
    await pumpEventQueue();
    await save(spend(id, -5, payee: 'Un'));
    await pumpEventQueue();
    final payee = (await store.payees.watch().first).single;
    await store.payees.rename(payee.id, 'Deux', changeAt(3));
    await pumpEventQueue();
    expect(seen.toSet(), {null, 'Un', 'Deux'});
    expect(seen.last, 'Deux');
  });

  group('the categories', () {
    Future<Category> named(String key) async =>
        (await store.categories.watch().first).firstWhere(
          (category) => category.nameKey == key,
        );

    test('are the shipped ones, each under its group', () async {
      final all = await store.categories.watch().first;
      expect(all, hasLength(12 + 45));
      expect(all.take(3).map((category) => category.nameIn('fr')), [
        'Logement', 'Loyer ou crédit', 'Charges', //
      ]);
      expect(all[1].nameIn('en'), 'Rent or mortgage');
      expect(all[1].parentId, all[0].id);
    });

    test('keep the text of the user in every language', () async {
      final food = await named('food.groceries');
      Category as(String name, String? key, CategoryNature nature) => Category(
        id: food.id,
        name: name,
        nameKey: key,
        kind: food.kind,
        nature: nature,
        icon: food.icon,
        colour: food.colour,
      );
      await store.categories.save(
        as(food.name, food.nameKey, CategoryNature.discretionary),
        changeAt(2),
        language: 'fr',
      );
      final changed = await named('food.groceries');
      expect(changed.nature, CategoryNature.discretionary);
      await store.categories.save(
        as('Le marché', null, CategoryNature.essential),
        changeAt(3),
        language: 'fr',
      );
      final mine = (await store.categories.watch().first).firstWhere(
        (category) => category.id == food.id,
      );
      expect(
        (mine.nameIn('fr'), mine.nameIn('en')),
        ('Le marché', 'Le marché'),
      );
      await expectLater(
        store.categories.save(
          as(' ', null, CategoryNature.essential),
          changeAt(4),
          language: 'fr',
        ),
        refused(CategoryProblem.noName),
      );
    });

    test('have two levels', () async {
      Category under(String? parent) => Category(
        parentId: parent,
        name: 'Neuf',
        kind: CategoryKind.expense,
        nature: CategoryNature.essential,
        icon: 'home',
        colour: 'teal',
      );
      final salary = await named('income.salary');
      await expectLater(
        store.categories.save(under(salary.id), changeAt(2), language: 'fr'),
        refused(CategoryProblem.tooDeep),
      );
      final income = await named('income');
      final id = await store.categories.save(
        under(income.id),
        changeAt(2),
        language: 'fr',
      );
      final all = await store.categories.watch().first;
      // It takes the kind of its group.
      final made = all.firstWhere((category) => category.id == id);
      expect((made.kind, made.system), (CategoryKind.income, null));
      expect(all.indexOf(made), all.indexWhere((c) => c.id == income.id) + 4);
    });

    test('are merged with their parts, their payees and what an undo '
        'brings back', () async {
      final id = await account('Courant');
      final [from, into] = [
        await category('food.coffee'),
        await category('food.restaurants'),
      ];
      final kept = await save(spend(id, -5, categoryId: from, payee: 'Le Bar'));
      final gone = await save(spend(id, -6, categoryId: from));
      final payee = (await store.payees.watch().first).single;
      await store.payees.setUsualCategory(payee.id, from, changeAt(3));
      await store.entries.delete(gone, changeAt(3));
      await store.categories.merge(from: from, into: into, change: changeAt(4));
      await store.entries.bringBack(gone, changeAt(5));
      for (final entry in [kept, gone]) {
        final read = (await store.entries.read(entry))! as Payment;
        expect(read.splits.single.categoryId, into);
      }
      expect((await store.payees.watch().first).single.usualCategoryId, into);
      expect(
        (await store.categories.watch().first).map((category) => category.id),
        isNot(contains(from)),
      );
      await expectLater(
        save(spend(id, -5, categoryId: from)),
        throwsA(isA<EntryRefused>()),
      );
    });

    test('refuse a merge that breaks them', () async {
      Future<void> merge(String from, String into) =>
          store.categories.merge(from: from, into: into, change: changeAt(2));
      final coffee = await category('food.coffee');
      await expectLater(
        merge(coffee, coffee),
        refused(CategoryProblem.sameCategory),
      );
      for (final key in [
        'money.fx_and_fees',
        'other.untracked_cash',
        'other.uncategorised',
        'transfer.transfer',
      ]) {
        final system = await category(key);
        await expectLater(
          merge(system, coffee),
          refused(CategoryProblem.isSystem),
        );
        await expectLater(
          store.categories.archive(system, changeAt(2)),
          refused(CategoryProblem.isSystem),
        );
      }
      await expectLater(
        merge(coffee, await category('income.salary')),
        refused(CategoryProblem.otherKind),
      );
      await expectLater(
        merge(await category('food'), await category('health.doctor')),
        refused(CategoryProblem.tooDeep),
      );
      await merge(await category('food'), await category('health'));
      expect((await named('food.coffee')).parentId, await category('health'));
    });

    test('of a group the app needs stay when the group is merged', () async {
      await expectLater(
        store.categories.archive(await category('money'), changeAt(2)),
        completes,
      );
      await store.categories.bringBack(await category('money'), changeAt(3));
      expect((await named('money')).isArchived, isFalse);
    });

    test('are put in order', () async {
      final [coffee, bakery] = [
        await category('food.coffee'),
        await category('food.bakery'),
      ];
      await store.categories.reorder([coffee, bakery], changeAt(2));
      final food = await category('food');
      expect(
        (await store.categories.watch().first)
            .where((category) => category.parentId == food)
            .take(2)
            .map((category) => category.id),
        [coffee, bakery],
      );
    });
  });

  group('the payees', () {
    test('are found again whatever the case and accents', () async {
      final id = await account('Courant');
      await save(spend(id, -5, payee: 'Crèmerie'));
      await save(spend(id, -5, payee: 'CREMERIE '));
      await save(spend(id, -5, payee: '  '));
      expect((await store.payees.watch().first).single.name, 'Crèmerie');
    });

    test('claim every transaction with the same bank text, and the next '
        'ones', () async {
      final id = await account('Courant');
      final one = await save(spend(id, -5, payee: 'Un', rawText: 'CB 12'));
      await save(spend(id, -6, rawText: 'CB 12'));
      await save(spend(id, -7, rawText: 'CB 13'));
      final un = (await store.payees.watch().first).single;
      expect(await store.payees.claim(un.id, 'CB 12', changeAt(3)), 2);
      await store.payees.claim(un.id, 'CB 12', changeAt(4));
      await store.payees.rename(un.id, 'Deux', changeAt(5));
      final [deux] = await store.payees.watch().first;
      expect(deux.name, 'Deux');
      expect(deux.aliases, ['CB 12']);
      expect(((await store.entries.read(one))! as Payment).payee, 'Deux');
      expect(
        await column(
          'SELECT count(*) FROM "transaction" WHERE payee_id IS NOT NULL',
        ),
        [2],
      );
    });

    test('are merged with both sets of aliases', () async {
      final id = await account('Courant');
      final one = await save(spend(id, -5, payee: 'Un', rawText: 'A'));
      final two = await save(spend(id, -5, payee: 'Deux', rawText: 'B'));
      final [deux, un] = await store.payees.watch().first;
      await store.payees.claim(un.id, 'A', changeAt(3));
      await store.payees.claim(deux.id, 'B', changeAt(3));
      final food = await category('food');
      await store.payees.setUsualCategory(un.id, food, changeAt(3));
      await expectLater(
        store.payees.rename(un.id, 'DEUX', changeAt(4)),
        throwsA(isA<NameTaken>()),
      );
      await store.payees.merge(from: un.id, into: deux.id, change: changeAt(4));
      final kept = (await store.payees.watch().first).single;
      expect((kept.name, kept.usualCategoryId), ('Deux', food));
      expect(kept.aliases, unorderedEquals(['A', 'B']));
      for (final entry in [one, two]) {
        expect(((await store.entries.read(entry))! as Payment).payee, 'Deux');
      }
      // The old name makes a new payee: nothing points at a deleted one.
      await save(spend(id, -5, payee: 'Un'));
      expect(await store.payees.watch().first, hasLength(2));
    });
  });

  test('tags are one word each, whatever the case and accents', () async {
    final id = await account('Courant');
    await save(spend(id, -5, tags: {'Été', 'été', 'ETE', ' '}));
    expect(await store.tags.watchNames().first, ['Été']);
  });

  test('whose account it is changes its title and no figure', () async {
    final id = await account('Banque', opening: 500);
    await save(spend(id, -120));
    final [before] = await store.accounts.balancesOn(march(9));
    expect((before.account.owner, before.account.title), (null, 'Banque'));
    Account of(String? owner) => Account(
      id: id,
      name: 'Banque',
      owner: owner,
      type: AccountType.current,
      country: 'FR',
      opening: Money(500, eur),
      openingDay: march(1),
    );
    await store.accounts.save(of('Prudence'), changeAt(2));
    final [after] = await store.accounts.balancesOn(march(9));
    expect(after.account.title, 'Banque · Prudence');
    expect(after.balance, before.balance);
    expect(after.account.isOnBudget, isTrue);
    await store.accounts.save(of(null), changeAt(3));
    expect((await store.accounts.read(id))!.owner, isNull);
  });

  test('nothing is saved before the first run', () async {
    final empty = StoreDatabase(NativeDatabase.memory());
    addTearDown(empty.close);
    await expectLater(
      Store(empty).accounts.save(
        Account(
          name: 'x',
          type: AccountType.cash,
          country: 'FR',
          opening: Money(0, eur),
          openingDay: march(1),
        ),
        changeAt(1),
      ),
      throwsStateError,
    );
  });
}

/// Invariant 1 of docs/spec/02-data-model.md §1.3.
const brokenSplits =
    'SELECT t.id FROM "transaction" t WHERE t.transfer_peer_id IS NULL AND '
    't.amount_minor != (SELECT coalesce(sum(s.amount_minor), 0) '
    'FROM transaction_split s '
    'WHERE s.transaction_id = t.id AND s.deleted_at IS NULL)';

/// Invariant 3.
const brokenPeers =
    'SELECT t.id FROM "transaction" t LEFT JOIN "transaction" p '
    'ON p.id = t.transfer_peer_id WHERE t.transfer_peer_id IS NOT NULL AND '
    '(p.transfer_peer_id IS NOT t.id OR p.amount_minor IS NOT -t.amount_minor)';

Matcher refused(CategoryProblem problem) => throwsA(
  isA<CategoryRefused>().having((error) => error.problem, 'problem', problem),
);
