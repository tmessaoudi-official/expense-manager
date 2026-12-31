import 'dart:math';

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
      isEstimateCounted: true,
      isUseAsked: true,
    ),
    (
      first: Day(2026, 10, day),
      recurrence: Monthly(day: day),
      price: _euros(minor),
      accountId: bank,
      toAccountId: to,
      payee: to == null ? '$kind $day' : null,
      isAmountVariable: false,
      careful: null,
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
    CarryOver? carry,
    Day? from,
  }) => store.budgets.save(
    (categoryId: categories[category]!, currency: _eur, span: span),
    amount: _euros(minor),
    from: span == .year ? Day(2026, 1, 1) : from ?? Day(2026, 9, 1),
    basis: basis,
    carry: carry,
    change: from == null
        ? change()
        : Change(at: change().at, today: from, newId: change().newId),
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
    final (
      :end,
      :since,
      currency: _,
      occasional: _,
      unknown: _,
      unknownLater: _,
    ) = await year();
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
      final (
        :end,
        :since,
        currency: _,
        :occasional,
        :unknown,
        unknownLater: _,
      ) = await year();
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
      // Of September, 600 - 855 is nothing left.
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

    group('money that comes back can be spent again in its limit', () {
      Future<void> buy(Day day, {required Day backOn}) async {
        final [bought, back] = await store.entries.save([
          payment(day, -10000, category: 'food.groceries'),
          payment(backOn, 6000),
        ], change());
        await store.repayments.link(bought, back, change());
      }

      Future<Money> limitsOn(Day day) async =>
          ((await store.year.on(day))
                      .singleWhere((one) => one.currency.code == 'EUR')
                      .end
                  as YearEstimate)
              .kept!
              .limits;

      test('of the year', () async {
        await limit('food.groceries', 300000, span: .year);
        await buy(Day(2026, 9, 5), backOn: Day(2026, 10, 20));
        final end = await known();
        // 3000 less the 1660 of the weeks and the 100, and the 60 again.
        expect(end.kept!.limits, _euros(130000));
        // 1700 + 60 + 6000 - 1950 - 1300: what the page will say once the 60
        // are there.
        expect(end.kept!.expected.expected, _euros(451000));
      });

      test('of the period, while it runs', () async {
        await limit('food.groceries', 100000);
        final day = Day(2026, 9, 24);
        await buy(Day(2026, 9, 5), backOn: Day(2026, 9, 28));
        // 1000 less 765 of the weeks and the 100, the 60 again, three months.
        expect(await limitsOn(day), _euros(319500));
      });

      test('of the period, and not once it is over', () async {
        await limit('food.groceries', 100000);
        await buy(Day(2026, 9, 5), backOn: Day(2026, 10, 20));
        // 1000 - 855 - 100.
        expect((await known()).kept!.limits, _euros(304500));
      });

      test('of the period before, when what is left is carried', () async {
        await limit(
          'food.groceries',
          100000,
          carry: .carrySurplus,
          from: Day(2026, 8, 1),
        );
        // August leaves 1000 - 805, and September 1000 - 855.
        expect((await known()).kept!.limits, _euros(334000));
        await buy(Day(2026, 8, 20), backOn: Day(2026, 10, 20));
        expect((await known()).kept!.limits, _euros(330000));
      });

      test('of a period that was over its limit until then', () async {
        // August spends 805 and the 100, September 855.
        await limit(
          'food.groceries',
          88000,
          carry: .carrySurplus,
          from: Day(2026, 8, 1),
        );
        await buy(Day(2026, 8, 20), backOn: Day(2026, 10, 20));
        // 880 - 855 for September, and 880 for each of the three months. With
        // the 60 August leaves 880 - 845.
        expect((await known()).kept!.limits, _euros(270000));
      });

      test('and not once a later period keeps nothing of it', () async {
        await limit('food.groceries', 100000, carry: .carryBoth);
        await limit(
          'food.groceries',
          100000,
          carry: CarryOver.none,
          from: Day(2026, 10, 1),
        );
        // It would only raise what September leaves to October.
        await buy(Day(2026, 9, 5), backOn: Day(2026, 11, 20));
        expect((await known()).kept!.limits, _euros(304500));
      });

      test('and until the last of those that carry is over', () async {
        await limit('food.groceries', 100000, carry: .carryBoth);
        await limit(
          'food.groceries',
          100000,
          carry: CarryOver.none,
          from: Day(2026, 10, 1),
        );
        await buy(Day(2026, 9, 5), backOn: Day(2026, 10, 31));
        expect((await known()).kept!.limits, _euros(310500));
      });
    });

    test('what was spent over a limit is taken off the next period', () async {
      await limit('food.groceries', 60000, carry: .carryBoth);
      // September is 255 over.
      expect((await known()).kept!.limits, _euros(154500));
    });

    test('an entry of a later day without a rate is told apart', () async {
      final before = await year();
      expect((before.unknown, before.unknownLater), (0, 0));
      await store.entries.save([
        for (final day in [Day(2026, 9, 29), Day(2026, 12, 28)])
          Payment(
            accountId: bank,
            day: day,
            amount: Money.zero(_eur),
            splits: [Split(amount: Money.zero(_eur))],
            foreign: ForeignAmount(
              original: Money(-90000, Currency.of('XOF')),
              status: FxStatus.unconverted,
            ),
          ),
      ], change());
      final after = await year();
      expect((after.unknown, after.unknownLater), (1, 1));
      expect((after.end as YearEstimate).recorded, _euros(0));
    });

    test('money that comes back later without a rate is one entry', () async {
      Payment xof(Day day, int minor) => Payment(
        accountId: bank,
        day: day,
        amount: Money.zero(_eur),
        splits: [Split(amount: Money.zero(_eur))],
        foreign: ForeignAmount(
          original: Money(minor, Currency.of('XOF')),
          status: FxStatus.unconverted,
        ),
      );
      final [bought, back] = await store.entries.save([
        payment(Day(2026, 9, 5), -10000, category: 'food.groceries'),
        xof(Day(2026, 10, 20), 30000),
      ], change());
      await store.repayments.link(bought, back, change());
      final after = await year();
      expect((after.unknown, after.unknownLater), (0, 1));
    });

    test('one without a rate is not a later one for what comes back', () async {
      final [bought, back] = await store.entries.save([
        Payment(
          accountId: bank,
          day: Day(2026, 9, 5),
          amount: Money.zero(_eur),
          splits: [Split(amount: Money.zero(_eur))],
          foreign: ForeignAmount(
            original: Money(-90000, Currency.of('XOF')),
            status: FxStatus.unconverted,
          ),
        ),
        payment(Day(2026, 10, 20), 6000),
      ], change());
      await store.repayments.link(bought, back, change());
      final after = await year();
      expect((after.unknown, after.unknownLater), (1, 0));
    });

    test('says what a list kept by hand says, whatever is written', () async {
      final random = Random(30);
      final first = Day(2025, 11, 1);
      final last = Day(2026, 12, 31);
      // Each entry by its identifier, and the purchase that it pays back.
      final byHand = <String, ({Day day, int minor, bool isOccasional})>{};
      final paysBack = <String, String>{};
      Future<String> write(Day day, int minor, {bool isOccasional = false}) =>
          store.entries
              .save([payment(day, minor, isOccasional: isOccasional)], change())
              .then((ids) {
                byHand[ids.single] = (
                  day: day,
                  minor: minor,
                  isOccasional: isOccasional,
                );
                return ids.single;
              });
      for (var round = 0; round < 12; round++) {
        for (var step = 0; step < 14; step++) {
          final day = first.addDays(random.nextInt(last.daysSince(first) + 1));
          switch (random.nextInt(6)) {
            case 0:
              await write(day, random.nextInt(90000) + 1);
            case 1:
              final free = [
                for (final id in byHand.keys)
                  if (!paysBack.containsKey(id) && !paysBack.containsValue(id))
                    id,
              ];
              if (free.isEmpty) continue;
              final gone = free[random.nextInt(free.length)];
              await store.entries.delete(gone, change());
              byHand.remove(gone);
            case 2:
              final bought = random.nextInt(40000) + 2;
              final id = await write(
                day,
                -bought,
                isOccasional: random.nextBool(),
              );
              final later = day.addDays(random.nextInt(200));
              if (last < later) continue;
              final back = await write(later, random.nextInt(bought) + 1);
              await store.repayments.link(id, back, change());
              paysBack[back] = id;
            default:
              await write(
                day,
                -random.nextInt(60000) - 1,
                isOccasional: random.nextInt(4) == 0,
              );
          }
        }
        // What was there before, all of it in the year.
        var (result, whole, occasional) = (180000, 180000, 0);
        for (final MapEntry(key: id, value: one) in byHand.entries) {
          // What is paid back belongs to the month of its purchase.
          final of = byHand[paysBack[id]] ?? one;
          if (of.day.year != 2026) continue;
          whole += one.minor;
          if (today < of.day || today < one.day) continue;
          result += one.minor;
          if (of.isOccasional) occasional -= one.minor;
        }
        final read = await year();
        final end = read.end as YearEstimate;
        final why = 'round $round';
        expect(end.result, _euros(result), reason: why);
        expect(end.recorded, _euros(whole - result), reason: why);
        expect(read.occasional, _euros(occasional), reason: why);
        expect(
          end.atUsualPace.expected,
          // Three months of pay less three of rent.
          _euros(whole + 405000) - end.usual,
          reason: why,
        );
      }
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
        final (
          :end,
          :occasional,
          currency: _,
          since: _,
          unknown: _,
          unknownLater: _,
        ) = await year();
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
