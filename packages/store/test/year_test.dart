import 'package:drift/native.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart' show changeAt, owner;

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
Money _euros(int minor) => Money(minor, _eur);

/// What the year may end with, as the ledger tells it (`FOR-007`). Today is
/// Wednesday 30 September 2026: 92 days are left.
void main() {
  final today = Day(2026, 9, 30);
  late StoreDatabase db;
  late Store store;
  late String bank;
  late Map<String, String> categories;
  var minute = 0;
  Change change() {
    final Change(:at, :newId) = changeAt(++minute);
    return Change(at: at, today: today, newId: newId);
  }

  Future<String> account(
    String name,
    Currency currency, {
    AccountType type = .current,
  }) => store.accounts.save(
    Account(
      name: name,
      type: type,
      country: 'FR',
      opening: Money.zero(currency),
      openingDay: Day(2025, 1, 1),
    ),
    change(),
  );

  Payment payment(
    Day day,
    int minor, {
    String? category,
    bool isOccasional = false,
    String? from,
    Currency? currency,
  }) {
    final amount = Money(minor, currency ?? _eur);
    return Payment(
      accountId: from ?? bank,
      day: day,
      amount: amount,
      splits: [Split(amount: amount, categoryId: categories[category])],
      isOccasional: isOccasional,
    );
  }

  Future<void> save(List<Payment> all) => store.entries.save(all, change());

  /// Three purchases in each of the eight weeks until Sunday 27 September: 210
  /// a week, or 180 and 240 in the second week from each end.
  List<Payment> weeks({String? category}) => [
    for (final (week, whole) in [
      100,
      180,
      210,
      210,
      210,
      210,
      240,
      300,
    ].indexed)
      for (final (day, share) in [(0, 50), (2, 20), (5, 30)])
        payment(
          Day(2026, 8, 3).addDays(7 * week + day),
          -whole * share,
          category: category,
        ),
  ];

  Future<String> plan(
    int day,
    int minor, {
    SeriesKind kind = .bill,
    String? category,
    String? to,
    bool isCountedOn = true,
  }) async => (await store.series.create(
    (
      kind: kind,
      name: null,
      categoryId: categories[category],
      isAutopay: true,
      noticeDays: null,
      commitmentEndsOn: null,
      plannedEndOn: null,
      isReminderOn: true,
      leadDays: 3,
      isCountedOn: isCountedOn,
    ),
    (
      first: Day(2026, 10, day),
      recurrence: Monthly(day: day),
      price: _euros(minor),
      accountId: bank,
      toAccountId: to,
      payee: to == null ? '$kind $day' : null,
      isAmountVariable: false,
      isChargeUnknown: false,
      trial: null,
    ),
    change(),
  )).id;

  Future<void> limit(
    String category,
    int minor, {
    LimitSpan span = .period,
    CountBasis basis = .accountAmount,
  }) => store.budgets.save(
    (categoryId: categories[category]!, currency: _eur, span: span),
    amount: _euros(minor),
    from: span == .year ? Day(2026, 1, 1) : Day(2026, 9, 1),
    basis: basis,
    change: change(),
  );

  Future<YearAhead> year([Currency? currency]) async =>
      (await store.year.on(today))
          .singleWhere((one) => one.currency.code == (currency ?? _eur).code);
  Future<YearEstimate> known() async => (await year()).end as YearEstimate;

  setUp(() async {
    db = StoreDatabase(NativeDatabase.memory());
    store = Store(db);
    addTearDown(store.close);
    minute = 0;
    await store.identity.createOwner(owner, change());
    categories = {
      for (final one in await store.categories.all()) ?one.nameKey: one.id!,
    };
    bank = await account('Banque', _eur);
  });

  test('an empty ledger says nothing', () async {
    expect(await store.year.on(today), isEmpty);
  });

  test('waits for three whole months', () async {
    await save([
      // The month begins before the first entry: it is not whole.
      payment(Day(2026, 6, 2), 1000),
      payment(Day(2026, 7, 2), 1000),
      ...weeks(),
    ]);
    final (:end, :since, currency: _, occasional: _, unknown: _) = await year();
    expect(end, isA<YearWaits>());
    expect(end.wholeMonths, 2);
    expect(since, Day(2026, 6, 2));
    expect((end as YearWaits).week, isNull);
  });

  group('three months and more', () {
    setUp(() async {
      // The eight weeks cost 1 660.
      await save([
        payment(Day(2025, 12, 1), 500000),
        payment(Day(2026, 5, 28), 346000),
        ...weeks(category: 'food.groceries'),
      ]);
      await plan(5, 200000, kind: .income);
      await plan(3, 65000, category: 'housing.rent_or_mortgage');
    });

    test('vector 2, from the rows', () async {
      final (:end, :since, currency: _, :occasional, :unknown) = await year();
      expect((since, occasional.isZero, unknown), (Day(2026, 1, 1), true, 0));
      final known = end as YearEstimate;
      // Of December, May, August and those since: December and May are whole.
      expect(known.wholeMonths, 3);
      expect(known.result, _euros(180000));
      expect(known.recorded, _euros(0));
      expect(known.income, _euros(600000));
      expect(known.bills, _euros(195000));
      expect(known.usual, _euros(276000));
      expect(known.atUsualPace, (
        expected: _euros(309000),
        low: _euros(269571),
        high: _euros(348429),
      ));
      expect(known.kept, isNull);
    });

    test('vector 3, with a limit on what is usual', () async {
      await limit('food.groceries', 60000);
      final kept = (await known()).kept!;
      // Of September, 600 - 840 is nothing left.
      expect(kept.limits, _euros(180000));
      expect(kept.usual, _euros(0));
      expect(kept.bills, _euros(195000));
      expect(kept.expected, (
        expected: _euros(405000),
        low: _euros(405000),
        high: _euros(405000),
      ));
    });

    test('a bill in a limited category is in its limit', () async {
      await limit('housing', 70000);
      final end = await known();
      final kept = end.kept!;
      // What is left of September, and three months, and the rent is in them.
      expect(kept.limits, _euros(280000));
      expect(kept.bills, _euros(0));
      expect(kept.usual, end.usual);
      // 1800 + 6000 - 2800 - 2760.
      expect(kept.expected.expected, _euros(224000));
    });

    test('a limit for the year counts what is left of it', () async {
      await limit('food.groceries', 300000, span: .year);
      final kept = (await known()).kept!;
      expect(kept.limits, _euros(134000));
      expect(kept.usual, _euros(0));
    });

    test('a limit on prices says nothing of these accounts', () async {
      await limit('food.groceries', 60000, basis: .originalAmount);
      expect((await known()).kept, isNull);
    });

    test('what is dated in the days to come counts, and once', () async {
      await save([
        payment(Day(2026, 11, 10), -12000, category: 'food.groceries'),
        payment(Day(2026, 11, 11), -3000),
        payment(Day(2027, 1, 2), -99000),
      ]);
      await limit('food.groceries', 60000);
      final end = await known();
      expect(end.result, _euros(180000));
      expect(end.recorded, _euros(-15000));
      expect(end.atUsualPace.expected, _euros(294000));
      // The 120 are in the limit.
      expect(end.kept!.recorded, _euros(-3000));
      expect(end.kept!.expected.expected, _euros(402000));
    });

    test('money that is to come back counts, and once', () async {
      final [bought, back] = await store.entries.save([
        payment(Day(2026, 7, 2), -20000),
        payment(Day(2026, 10, 9), 15000),
      ], change());
      await store.repayments.link(bought, back, change());
      final end = await known();
      expect(end.result, _euros(160000));
      expect(end.recorded, _euros(15000));
    });

    test('a bill that was paid ahead is no bill to come', () async {
      final water = await plan(20, 4000);
      expect((await known()).bills, _euros(207000));
      await store.series.pay(
        water,
        Day(2026, 10, 20),
        on: Day(2026, 10, 1),
        change: change(),
      );
      final end = await known();
      expect((end.bills, end.recorded), (_euros(203000), _euros(-4000)));
    });

    test('an income that nobody counts on is said apart', () async {
      await plan(25, 50000, kind: .income, isCountedOn: false);
      final end = await known();
      expect(end.income, _euros(600000));
      expect(end.notCounted, hasLength(3));
    });

    test('what goes to savings is no expense', () async {
      final savings = await account('Livret', _eur, type: .savings);
      final before = await known();
      await plan(7, 30000, kind: .transfer, to: savings);
      final end = await known();
      expect(end.bills, before.bills);
      expect(end.atUsualPace, before.atUsualPace);
    });

    test(
      'occasional expenses are in the result, and none is foreseen',
      () async {
        await save([payment(Day(2026, 9, 2), -40000, isOccasional: true)]);
        final (:end, :occasional, currency: _, since: _, unknown: _) =
            await year();
        expect(occasional, _euros(40000));
        expect((end as YearEstimate).result, _euros(140000));
        expect(end.usual, _euros(276000));
      },
    );

    test('each currency by itself', () async {
      final tunis = await account('Tunis', _tnd);
      await save([
        payment(Day(2026, 9, 2), 700000, from: tunis, currency: _tnd),
      ]);
      final all = await store.year.on(today);
      expect([for (final one in all) one.currency.code], ['EUR', 'TND']);
      expect(all.last.end, isA<YearWaits>());
      expect((await known()).result, _euros(180000));
    });

    test('is read again after a change', () async {
      final said = <Money>[];
      final watched = store.year
          .watch(today)
          .listen(
            (all) =>
                said.add((all.single.end as YearEstimate).atUsualPace.expected),
          );
      addTearDown(watched.cancel);
      await pumpEventQueue();
      await save([payment(Day(2026, 9, 29), 1000)]);
      await pumpEventQueue();
      expect(said, [_euros(309000), _euros(310000)]);
    });
  });
}
