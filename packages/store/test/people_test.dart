import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// `LED-016`.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final eur = Currency.of('EUR');
  late StoreDatabase db;
  late Store store;
  late String paris;
  late String food;
  late String fun;
  var minute = 1;

  setUp(() async {
    minute = 1;
    db = StoreDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    store = Store(db);
    await store.identity.createOwner(owner, changeAt(0));
    paris = await store.accounts.save(
      Account(
        name: 'Paris',
        type: AccountType.current,
        country: 'FR',
        opening: Money.zero(eur),
        openingDay: Day(2026, 12, 1),
      ),
      changeAt(0),
    );
    [food, fun] = [
      for (final one in await store.categories.watch().first)
        if (one.parentId == null && one.kind == CategoryKind.expense) one.id!,
    ].take(2).toList();
  });

  Split part(int minor, {String? of, String? by}) => Split(
    amount: Money(minor, eur),
    categoryId: by,
    person: of,
    source: by == null ? CategorySource.none : CategorySource.user,
  );

  Future<String> pay(
    List<Split> parts, {
    String? id,
    int day = 10,
    String? payee,
  }) async => (await store.entries.save([
    Payment(
      id: id,
      accountId: paris,
      day: Day(2026, 12, day),
      amount: parts.map((part) => part.amount).reduce((a, b) => a + b),
      splits: parts,
      payee: payee,
    ),
  ], changeAt(minute++))).single;

  Future<List<(String?, int)>> parts(String id) async {
    final entry = await store.entries.read(id);
    return [
      for (final split in (entry! as Payment).splits)
        (split.person, split.amount.minor),
    ];
  }

  Future<List<PaidFor>> people() => store.people.watch().first;

  Future<List<String>> names() async => [
    for (final one in await people()) one.name,
  ];

  Future<String> idOf(String name) async =>
      (await people()).singleWhere((one) => one.name == name).id;

  Future<({String ids, int? total, int? back})> find(EntryFilter filter) async {
    final found = await store.entries.watchFound(filter, limit: 9).first;
    return (
      ids: found.entries.map((entry) => entry.id).join(' '),
      total: found.totals.firstOrNull?.total.minor,
      back: found.totals.firstOrNull?.paidBack.minor,
    );
  }

  test('a name is kept on the part that has it, once whatever its case and '
      'accents', () async {
    final one = await pay([part(-1800, of: 'Léa'), part(-1200, of: ' LEA ')]);
    final two = await pay([part(-500, of: '  ')]);
    expect(await parts(one), [('Léa', -1800), ('Léa', -1200)]);
    expect(await parts(two), [(null, -500)]);
    expect(await names(), ['Léa']);
    await pay([part(-3000)], id: one);
    expect(await parts(one), [(null, -3000)]);
    // It is offered again, though nothing has it any more.
    final [lea] = await people();
    expect((lea.name, lea.entries, lea.lastDay), ('Léa', 0, null));
  });

  test('what comes in has none', () async {
    final id = await pay([part(1800, of: 'Léa')]);
    expect(await parts(id), [(null, 1800)]);
    expect(await names(), isEmpty);
  });

  test('two parts of one category keep each their row when they change '
      'places', () async {
    final id = await pay([
      part(-1800, of: 'Léa', by: food),
      part(-1200, of: 'Sami', by: food),
    ]);
    Future<Map<int, String>> rows() async => {
      for (final row in await db.select(db.transactionSplitTable).get())
        if (row.deletedAt == null) row.amountMinor: row.id,
    };
    final before = await rows();
    await pay([
      part(-1200, of: 'Sami', by: food),
      part(-1800, of: 'Léa', by: food),
    ], id: id);
    expect(await rows(), before);
    expect(await parts(id), [('Sami', -1200), ('Léa', -1800)]);
  });

  test('those of this shop are offered first, the latest first', () async {
    await pay([part(-100, of: 'Ali')], day: 20, payee: 'Cinéma');
    await pay([part(-100, of: 'Léa')], day: 5, payee: 'Cantine');
    await pay([part(-100, of: 'Sami')], day: 8, payee: 'Cantine');
    await pay([part(-100, of: 'Zoé')], day: 9);
    final gone = await pay([part(-100, of: 'Bob')], day: 21, payee: 'Cantine');
    await store.entries.delete(gone, changeAt(minute++));
    final payees = await store.payees.watch().first;
    final canteen = payees.singleWhere((one) => one.name == 'Cantine').id;
    List<String> offered(String? payee, List<PaidFor> all) => [
      for (final one in offeredAt(payee, all)) one.name,
    ];
    final all = await people();
    expect(offered(canteen, all), ['Sami', 'Léa', 'Ali', 'Zoé', 'Bob']);
    expect(offered(null, all), ['Ali', 'Zoé', 'Sami', 'Léa', 'Bob']);
  });

  test('a filter counts only the parts with the name, less what was paid '
      'back for them', () async {
    final both = await pay([
      part(-3000, of: 'Léa', by: food),
      part(-1000, of: 'Sami', by: food),
      part(-6000, by: fun),
    ]);
    final other = await pay([part(-700, of: 'Léa', by: fun)], day: 9);
    await pay([part(-900, by: food)]);
    final (lea, sami) = (await idOf('Léa'), await idOf('Sami'));
    expect(await find(EntryFilter(personId: lea)), (
      ids: '$both $other',
      total: -3700,
      back: 0,
    ));
    // One part must be both: the fun of the first one is for nobody.
    expect(await find(EntryFilter(personId: lea, categoryId: fun)), (
      ids: other,
      total: -700,
      back: 0,
    ));
    expect(await find(EntryFilter(personId: sami, categoryId: fun)), (
      ids: '',
      total: null,
      back: null,
    ));
    final came = await pay([part(5000)], day: 12);
    await store.repayments.link(both, came, changeAt(minute++));
    expect(await find(EntryFilter(personId: lea)), (
      ids: '$both $other',
      total: -3700,
      back: 1500,
    ));
  });

  test('a name is changed everywhere, and one that exists is joined', () async {
    final one = await pay([part(-100, of: 'Lea')]);
    final two = await pay([part(-200, of: 'Léana')]);
    final (lea, leana) = (await idOf('Lea'), await idOf('Léana'));
    await store.people.rename(lea, ' Léa ', changeAt(minute++));
    expect(await parts(one), [('Léa', -100)]);
    await expectLater(
      store.people.rename(leana, 'LEA', changeAt(minute++)),
      throwsA(isA<NameTaken>().having((e) => e.by, 'by', lea)),
    );
    await expectLater(
      store.people.rename(lea, ' ', changeAt(minute++)),
      throwsArgumentError,
    );
    final gone = await pay([part(-300, of: 'Léana')]);
    await store.entries.delete(gone, changeAt(minute++));
    await store.people.merge(from: leana, into: lea, change: changeAt(minute));
    await store.entries.bringBack(gone, changeAt(minute++));
    expect(await parts(two), [('Léa', -200)]);
    expect(await parts(gone), [('Léa', -300)]);
    final [left] = await people();
    expect((left.id, left.name, left.entries), (lea, 'Léa', 3));
    await expectLater(
      store.people.merge(from: lea, into: leana, change: changeAt(minute)),
      throwsArgumentError,
    );
    await expectLater(
      store.people.merge(from: lea, into: lea, change: changeAt(minute)),
      throwsArgumentError,
    );
    expect(await names(), ['Léa']);
  });

  test('without a name, the expenses stay, and the same name begins '
      'again', () async {
    final id = await pay([part(-100, of: 'Léa'), part(-200, of: 'Sami')]);
    final lea = await idOf('Léa');
    await store.people.remove(lea, changeAt(minute++));
    expect(await parts(id), [(null, -100), ('Sami', -200)]);
    expect(await names(), ['Sami']);
    await pay([part(-100, of: 'Léa')]);
    expect(await idOf('Léa'), isNot(lea));
    expect((await people()).first.entries, 1);
  });

  test('a list says a new name at once', () async {
    await pay([part(-100, of: 'Lea')]);
    final seen = store.entries
        .watchLatest(limit: 1)
        .map((all) => (all.single as Payment).splits.single.person);
    final all = expectLater(seen, emitsThrough('Léa'));
    await store.people.rename(await idOf('Lea'), 'Léa', changeAt(minute++));
    await all;
  });

  test('a month tells what was paid for each', () async {
    await pay([part(-1800, of: 'Léa'), part(-1200)]);
    final months = await store.months
        .watch(
          first: const Month(2026, 12),
          last: const Month(2026, 12),
          until: today,
        )
        .first;
    final result = months.of(const Month(2026, 12)).single;
    expect(result.outFor(await idOf('Léa')), Money(1800, eur));
    expect(result.outFor(null), Money(1200, eur));
  });
}
