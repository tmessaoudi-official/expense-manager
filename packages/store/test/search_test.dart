import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// `LED-009`.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final (eur, tnd, jpy) = (
    Currency.of('EUR'),
    Currency.of('TND'),
    Currency.of('JPY'),
  );
  late StoreDatabase db;
  late Store store;
  late String paris;
  late String tunis;
  late String tokyo;
  late List<Category> categories;
  var minute = 1;

  Day december(int day) => Day(2026, 12, day);

  setUp(() async {
    minute = 1;
    db = StoreDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    store = Store(db);
    await store.identity.createOwner(owner, changeAt(0));
    Future<String> account(String name, Currency currency) =>
        store.accounts.save(
          Account(
            name: name,
            type: AccountType.current,
            country: 'FR',
            opening: Money.zero(currency),
            openingDay: december(1),
          ),
          changeAt(0),
        );
    paris = await account('Paris', eur);
    tunis = await account('Tunis', tnd);
    tokyo = await account('Tokyo', jpy);
    categories = await store.categories.watch().first;
  });

  Future<String> save(Entry entry) async =>
      (await store.entries.save([entry], changeAt(minute++))).single;

  Future<String> pay(
    int minor, {
    String? id,
    int day = 10,
    String? account,
    Currency? currency,
    String? payee,
    String? note,
    String? raw,
    String? category,
    Set<String> tags = const {},
    EntryStatus status = EntryStatus.pending,
    List<(int, String?)>? parts,
    ForeignAmount? foreign,
  }) {
    final own = currency ?? eur;
    return save(
      Payment(
        id: id,
        accountId: account ?? paris,
        day: december(day),
        amount: Money(minor, own),
        splits: [
          for (final (part, category) in parts ?? [(minor, category)])
            Split(amount: Money(part, own), categoryId: category),
        ],
        payee: payee,
        note: note,
        rawText: raw,
        tags: tags,
        status: status,
        foreign: foreign,
      ),
    );
  }

  Future<Found> find(EntryFilter filter, {int limit = 100}) =>
      store.entries.watchFound(filter, limit: limit).first;

  Future<List<String?>> ids(EntryFilter filter) async => [
    for (final entry in (await find(filter)).entries) entry.id,
  ];

  Map<String, int> totals(Found found) => {
    for (final one in found.totals) one.total.currency.code: one.total.minor,
  };

  group('the text', () {
    test('is found in the payee, the note and what the bank wrote, without '
        'case or accents', () async {
      final inPayee = await pay(-100, payee: 'Crèmerie Élysée');
      final inNote = await pay(-100, note: 'la CRÈMERIE du coin');
      final inRaw = await pay(-100, raw: 'CB CREMERIE 12/12');
      await pay(-100, payee: 'Carrefour');
      for (final text in ['cremerie', 'CRÈMERIE', ' crémer ']) {
        expect(await ids(EntryFilter(text: text)), [inRaw, inNote, inPayee]);
      }
    });

    test('is read word by word, in any order and any place', () async {
      final both = await pay(-100, payee: 'Carrefour', note: 'pain et lait');
      await pay(-100, payee: 'Carrefour');
      expect(await ids(const EntryFilter(text: 'lait carrefour')), [both]);
      expect(await ids(const EntryFilter(text: 'laitcarrefour')), isEmpty);
    });

    test('keeps the signs that searches of SQL give a meaning', () async {
      final percent = await pay(-100, note: "100% d'accord_");
      await pay(-100, note: '1000 accords');
      for (final text in ['100%', "d'a", '’a', 'accord_']) {
        expect(await ids(EntryFilter(text: text)), [percent], reason: text);
      }
    });

    test('follows a payee that is renamed, and a note that is changed or '
        'emptied', () async {
      final id = await pay(-100, payee: 'Epicier', note: 'olives');
      final payee = (await store.payees.watch().first).single;
      await store.payees.rename(payee.id, 'Hanout', changeAt(minute++));
      expect(await ids(const EntryFilter(text: 'epicier')), isEmpty);
      expect(await ids(const EntryFilter(text: 'hanout')), [id]);
      await pay(-100, id: id, payee: 'Hanout', note: 'dattes');
      expect(await ids(const EntryFilter(text: 'olives')), isEmpty);
      expect(await ids(const EntryFilter(text: 'dattes')), [id]);
      await pay(-100, id: id, payee: 'Hanout');
      expect(await ids(const EntryFilter(text: 'dattes')), isEmpty);
    });

    test('of a transfer is found once', () async {
      final id = await save(
        Transfer(
          fromId: paris,
          toId: tunis,
          day: december(4),
          sent: Money(10000, eur),
          received: Money(330000, tnd),
          note: 'Pour Maman',
        ),
      );
      final found = await find(const EntryFilter(text: 'maman'));
      expect([for (final entry in found.entries) entry.id], [id]);
      expect(found.count, 1);
      expect(totals(found), {'EUR': -10000, 'TND': 330000});
    });
  });

  test('the days are counted from the first to the last, both included', () //
  async {
    final days = [for (var d = 1; d <= 4; d++) await pay(-100, day: d)];
    expect(await ids(EntryFilter(from: december(2), to: december(3))), [
      days[2],
      days[1],
    ]);
    expect(await ids(EntryFilter(from: december(4))), [days[3]]);
    expect(await ids(EntryFilter(to: december(1))), [days[0]]);
  });

  test('an amount is in units of whatever currency, either way', () async {
    final euros = await pay(-5000);
    final back = await pay(5000);
    final dinars = await pay(-50000, account: tunis, currency: tnd);
    final yen = await pay(-50, account: tokyo, currency: jpy);
    await pay(-5001);
    await pay(-4999);
    await pay(-5000, account: tunis, currency: tnd);
    final fifty = Decimal.fromInt(50);
    expect(await ids(EntryFilter(least: fifty, most: fifty)), [
      yen,
      dinars,
      back,
      euros,
    ]);
    // Finer than the currency has: nothing is rounded into the range.
    expect(
      await ids(
        EntryFilter(least: Decimal.parse('49.991'), most: Decimal.parse('50')),
      ),
      [yen, dinars, back, euros],
    );
  });

  group('a purchase in another currency', () {
    ForeignAmount dinars(FxStatus status) =>
        ForeignAmount(original: Money(-100000, tnd), status: status);

    test('is found by either amount and either currency', () async {
      final id = await pay(-3000, foreign: dinars(FxStatus.realised));
      Decimal units(int n) => Decimal.fromInt(n);
      for (final filter in [
        EntryFilter(least: units(30), most: units(30)),
        EntryFilter(least: units(100), most: units(100)),
        EntryFilter(currency: eur),
        EntryFilter(currency: tnd),
        EntryFilter(currency: tnd, least: units(100)),
      ]) {
        expect(await ids(filter), [id]);
      }
      // Thirty is the amount in euros, not the one in dinars.
      expect(await ids(EntryFilter(currency: tnd, most: units(30))), isEmpty);
    });

    test('without a rate is found by what was paid, and said to be out of the '
        'total', () async {
      final id = await pay(0, foreign: dinars(FxStatus.unconverted));
      await pay(-700);
      expect(await ids(EntryFilter(most: Decimal.fromInt(5))), isEmpty);
      final found = await find(EntryFilter(currency: eur));
      expect(found.entries.last.id, id);
      final only = found.totals.single;
      expect((only.total.minor, only.unconverted), (-700, 1));
    });

    test('counts among the estimates', () async {
      await pay(-3000, foreign: dinars(FxStatus.estimated));
      await pay(-700);
      final only = (await find(EntryFilter(currency: eur))).totals.single;
      expect(
        (only.total.minor, only.estimated, only.unconverted),
        (-3700, 1, 0),
      );
    });
  });

  test('a transfer is seen from the account that is looked at', () async {
    final id = await save(
      Transfer(
        fromId: paris,
        toId: tunis,
        day: december(4),
        arrivalDay: december(6),
        sent: Money(10000, eur),
        received: Money(330000, tnd),
      ),
    );
    for (final (filter, total) in [
      (EntryFilter(accountId: paris), {'EUR': -10000}),
      (EntryFilter(accountId: tunis), {'TND': 330000}),
      (EntryFilter(from: december(5)), {'TND': 330000}),
      (EntryFilter(to: december(5)), {'EUR': -10000}),
    ]) {
      final found = await find(filter);
      expect([for (final entry in found.entries) entry.id], [id]);
      expect(found.count, 1);
      expect(totals(found), total);
    }
  });

  test('some entries, and no other', () async {
    final first = await pay(-100, payee: 'Marché');
    await pay(-100, payee: 'Marché');
    final third = await pay(-300);
    expect(await ids(EntryFilter(ids: [first, third])), [third, first]);
    expect(await ids(const EntryFilter(ids: [])), isEmpty);
    expect(const EntryFilter(ids: ['a']) == const EntryFilter(), isFalse);
    expect(EntryFilter(ids: [first]) == EntryFilter(ids: [third]), isFalse);
    expect(EntryFilter(ids: [first]), EntryFilter(ids: [first]));
    expect(EntryFilter(ids: [first]).isEmpty, isFalse);
  });

  group('a category', () {
    late String group;
    late String inside;
    late String other;

    setUp(() {
      final child = categories.firstWhere(
        (one) => one.parentId != null && one.kind == CategoryKind.expense,
      );
      (group, inside) = (child.parentId!, child.id!);
      other = categories
          .firstWhere(
            (one) =>
                one.parentId == null &&
                one.id != group &&
                one.kind == CategoryKind.expense,
          )
          .id!;
    });

    test('takes the ones inside it, and only its parts in the total', () //
    async {
      final whole = await pay(-500, category: group);
      final divided = await pay(-1000, parts: [(-300, inside), (-700, other)]);
      await pay(-50, category: other);
      final found = await find(EntryFilter(categoryId: group));
      expect([for (final entry in found.entries) entry.id], [divided, whole]);
      expect(totals(found), {'EUR': -800});
      expect(totals(await find(EntryFilter(categoryId: inside))), {
        'EUR': -300,
      });
    });

    test('takes in at once those of a group merged into it', () async {
      final id = await pay(-300, category: inside);
      final seen = store.entries
          .watchFound(EntryFilter(categoryId: other), limit: 100)
          .map((found) => [for (final entry in found.entries) entry.id]);
      final checked = expectLater(
        seen,
        emitsInOrder([
          isEmpty,
          [id],
        ]),
      );
      await pumpEventQueue();
      // No entry is of the group itself: none of them is written.
      await store.categories.merge(
        from: group,
        into: other,
        change: changeAt(minute++),
      );
      await checked;
    }, timeout: const Timeout(Duration(seconds: 20)));

    test('that says none finds the entries without one', () async {
      final none = categories.singleWhere(
        (one) => one.system == SystemCategory.uncategorised,
      );
      final id = await pay(-500);
      await pay(-50, category: other);
      expect(await ids(EntryFilter(categoryId: none.id)), [id]);
      // Nor is it forgotten in the group that holds that one.
      final part = await pay(-900, parts: [(-200, null), (-700, other)]);
      final group = await find(EntryFilter(categoryId: none.parentId));
      expect([for (final entry in group.entries) entry.id], [part, id]);
      expect(totals(group), {'EUR': -700});
      expect(await ids(EntryFilter(categoryId: other)), isNot(contains(id)));
    });
  });

  test('a bound finer than the currency lets nothing more in', () async {
    await pay(-50, account: tokyo, currency: jpy);
    Future<int> count({String? least, String? most}) async => (await find(
      EntryFilter(
        least: least == null ? null : Decimal.parse(least),
        most: most == null ? null : Decimal.parse(most),
      ),
    )).count;
    expect(await count(most: '49.5'), 0);
    expect(await count(most: '50.5'), 1);
    expect(await count(least: '50.5'), 0);
    expect(await count(least: '49.5'), 1);
  });

  test('a fee keeps its words when what it belongs to is saved', () async {
    final id = await save(
      Payment(
        accountId: paris,
        day: december(10),
        amount: Money(-1000, eur),
        splits: [Split(amount: Money(-1000, eur))],
        fees: [Fee(accountId: paris, amount: Money(50, eur))],
      ),
    );
    Future<Payment> read(String id) async =>
        (await store.entries.read(id))! as Payment;
    final fee = await read((await read(id)).fees.single.id!);
    await save(
      Payment(
        id: fee.id,
        accountId: fee.accountId,
        day: fee.day,
        amount: fee.amount,
        splits: fee.splits,
        feeOfId: fee.feeOfId,
        note: 'commission Visa',
        rawText: 'FRAIS CB',
      ),
    );
    final whole = await read(id);
    await save(
      Payment(
        id: whole.id,
        accountId: whole.accountId,
        day: whole.day,
        amount: whole.amount,
        splits: whole.splits,
        fees: whole.fees,
        note: 'x',
      ),
    );
    expect(await ids(const EntryFilter(text: 'visa')), [fee.id]);
    expect(await ids(const EntryFilter(text: 'frais')), [fee.id]);
  });

  test('a tag and a status', () async {
    final tagged = await pay(-100, tags: {'vacances', 'été'});
    final cleared = await pay(-100, status: EntryStatus.cleared);
    expect(await ids(const EntryFilter(tag: 'été')), [tagged]);
    expect(await ids(const EntryFilter(status: EntryStatus.cleared)), [
      cleared,
    ]);
    await pay(-100, id: tagged);
    expect(await ids(const EntryFilter(tag: 'été')), isEmpty);
  });

  test('every part of the filter must hold', () async {
    final id = await pay(-100, note: 'pain', day: 3, tags: {'midi'});
    await pay(-100, note: 'pain', day: 4, tags: {'midi'});
    await pay(-100, note: 'pain', day: 3);
    await pay(-100, day: 3, tags: {'midi'});
    expect(await ids(EntryFilter(text: 'pain', to: december(3), tag: 'midi')), [
      id,
    ]);
  });

  test('totals and count are those of the whole filter, not of the page, and '
      'nothing deleted is in them', () async {
    for (var i = 0; i < 5; i++) {
      await pay(-100, note: 'pain', day: 1 + i);
    }
    await store.entries.delete(await pay(-9, note: 'pain'), changeAt(90));
    await pay(-3000, note: 'pain', account: tunis, currency: tnd);
    final found = await find(const EntryFilter(text: 'pain'), limit: 2);
    expect(found.entries, hasLength(2));
    expect(found.count, 6);
    expect(totals(found), {'EUR': -500, 'TND': -3000});
  });

  group('what was paid back is told', () {
    Map<String, int> back(Found found) => {
      for (final one in found.totals)
        if (!one.paidBack.isZero)
          one.paidBack.currency.code: one.paidBack.minor,
    };
    Future<void> link(String purchase, String repayment) =>
        store.repayments.link(purchase, repayment, changeAt(minute++));

    test('of the purchases that are found, and both count', () async {
      final [food, fun] = [
        for (final one in categories)
          if (one.parentId == null && one.kind == CategoryKind.expense) one.id!,
      ].take(2).toList();
      final lunch = await pay(-10000, note: 'midi', category: food);
      expect(back(await find(const EntryFilter(text: 'midi'))), isEmpty);
      final came = await pay(4000, note: 'midi de Léa', day: 12);
      final later = await pay(1000, note: 'Marc', day: 13);
      await link(lunch, came);
      await link(lunch, later);
      final found = await find(const EntryFilter(text: 'midi'));
      expect(totals(found), {'EUR': -6000});
      expect(back(found), {'EUR': 5000});
      // What repaid is no purchase.
      expect(back(await find(const EntryFilter(text: 'Marc'))), isEmpty);

      // More came back than it cost: no more than that was paid back.
      final show = await pay(
        -3000,
        note: 'soir',
        parts: [(-1000, food), (-2000, fun)],
      );
      await link(show, await pay(9000, day: 14));
      expect(back(await find(const EntryFilter(text: 'soir'))), {'EUR': 3000});
      // Of a divided purchase, the part of the category that is asked for.
      expect(back(await find(EntryFilter(categoryId: fun))), {'EUR': 2000});
      expect(back(await find(EntryFilter(categoryId: food))), {'EUR': 6000});
      // One part again: the other is no more.
      await pay(-3000, id: show, note: 'soir', category: food);
      expect(back(await find(EntryFilter(categoryId: food))), {'EUR': 8000});
      expect(back(await find(EntryFilter(categoryId: fun))), isEmpty);
    });

    test('also of a purchase with a part that has no category', () async {
      final [food, fun] = [
        for (final one in categories)
          if (one.parentId == null && one.kind == CategoryKind.expense) one.id!,
      ].take(2).toList();
      final both = await pay(-3000, parts: [(-1000, food), (-2000, null)]);
      await link(both, await pay(3000, day: 14));
      expect(back(await find(EntryFilter(categoryId: food))), {'EUR': 1000});
      expect(back(await find(EntryFilter(categoryId: fun))), isEmpty);
      final none = await db
          .customSelect(
            "SELECT id FROM category WHERE system_key = 'uncategorised'",
          )
          .getSingle();
      expect(
        back(await find(EntryFilter(categoryId: none.read<String>('id')))),
        {'EUR': 2000},
      );
    });

    test('in the currency of the purchase', () async {
      final here = await pay(-500, note: 'pain');
      final there = await pay(
        -3000,
        note: 'pain',
        account: tunis,
        currency: tnd,
      );
      await link(here, await pay(200, day: 12));
      await link(
        there,
        await pay(1000, day: 12, account: tunis, currency: tnd),
      );
      expect(back(await find(const EntryFilter(text: 'pain'))), {
        'EUR': 200,
        'TND': 1000,
      });
    });
  });

  test('filters that ask the same are equal, and an empty one says so', () {
    expect(
      EntryFilter(text: 'a', from: december(1), least: Decimal.one),
      EntryFilter(text: 'a', from: december(1), least: Decimal.parse('1.0')),
    );
    expect(const EntryFilter(text: 'a'), isNot(const EntryFilter(text: 'b')));
    expect(const EntryFilter(text: '  ').isEmpty, isTrue);
    expect(const EntryFilter(tag: 'a').isEmpty, isFalse);
  });
}
