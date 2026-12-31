import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
const _december = Month(2026, 12);
const _january = Month(2027, 1);

/// The days of a calendar, as the ledger gives them (`FOR-008`, `ENG-037`).
/// Today is Tuesday 22 December 2026.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Store store;
  late String bank;
  late String savings;
  late String dinars;
  late Map<String, String> categories;
  var minute = 0;
  Change change() => changeAt(++minute);

  Future<String> account(
    String name,
    Currency currency, {
    bool isOnBudget = true,
  }) => store.accounts.save(
    Account(
      name: name,
      type: .current,
      country: 'FR',
      opening: Money(100000, currency),
      openingDay: Day(2026, 1, 1),
      isOnBudget: isOnBudget,
    ),
    change(),
  );

  Future<String> pay(
    Day day,
    int minor, {
    String? from,
    String? category,
  }) async {
    final amount = Money(minor, from == dinars ? _tnd : _eur);
    return (await store.entries.save([
      Payment(
        accountId: from ?? bank,
        day: day,
        amount: amount,
        splits: [Split(amount: amount, categoryId: categories[category])],
      ),
    ], change())).single;
  }

  Future<void> plan(
    Day day,
    Money price, {
    SeriesKind kind = .bill,
    String? from,
    String? to,
    bool isCountedOn = true,
  }) => store.series.create(
    (
      kind: kind,
      name: null,
      categoryId: null,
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
      first: day,
      recurrence: Yearly(month: day.month, day: day.day),
      price: price,
      accountId: from ?? bank,
      toAccountId: to,
      payee: to == null ? 'Payee ${price.minor}' : null,
      isAmountVariable: false,
      careful: null,
      isChargeUnknown: false,
      trial: null,
    ),
    change(),
  );

  Future<MonthDays> days([Month month = _december, Day? on]) =>
      store.months.watchDays(month, today: on ?? today).first;

  (int, int) was(MonthDays days, Day day, [Currency? currency]) {
    final one = days.on(day, currency ?? _eur);
    return (one.moneyIn.minor, one.moneyOut.minor);
  }

  (int, int) will(MonthDays days, Day day, [Currency? currency]) {
    final one = days.on(day, currency ?? _eur);
    return (one.plannedIn.minor, one.plannedOut.minor);
  }

  bool marked(MonthDays days, Day day) => days.on(day, _eur).isMarked;

  setUp(() async {
    final db = StoreDatabase(memory());
    addTearDown(db.close);
    store = Store(db);
    minute = 0;
    await store.identity.createOwner(owner, change());
    bank = await account('Banque', _eur);
    savings = await account('Livret', _eur, isOnBudget: false);
    dinars = await account('Tunis', _tnd);
    categories = {
      for (final category in await store.categories.watch().first)
        ?category.nameKey: category.id!,
    };
  });

  test('a ledger without an owner has empty days', () async {
    final db = StoreDatabase(memory());
    addTearDown(db.close);
    final days = await Store(db).months
        .watchDays(_december, today: today)
        .first;
    expect(days.currencies, isEmpty);
    expect(days.on(today, _eur).isMarked, isFalse);
  });

  test('a day tells what was recorded, on every account', () async {
    await pay(Day(2026, 12, 3), -1200, category: 'food.groceries');
    await pay(Day(2026, 12, 3), -800, from: savings);
    await pay(Day(2026, 12, 5), 200000, category: 'income.salary');
    await pay(Day(2026, 12, 6), -5000, from: dinars);
    await pay(Day(2026, 11, 30), -700);
    final read = await days();
    expect(was(read, Day(2026, 12, 3)), (0, 2000));
    expect(was(read, Day(2026, 12, 5)), (200000, 0));
    expect(was(read, Day(2026, 12, 6)), (0, 0));
    expect(was(read, Day(2026, 12, 6), _tnd), (0, 5000));
    expect(marked(read, Day(2026, 12, 6)), isTrue);
    expect(read.currencies, {'EUR', 'TND'});
  });

  test('the days when money moved or came back have a mark', () async {
    await store.entries.save([
      Transfer(
        fromId: bank,
        toId: savings,
        day: Day(2026, 12, 7),
        sent: Money(5000, _eur),
        received: Money(5000, _eur),
        arrivalDay: Day(2026, 12, 9),
      ),
    ], change());
    final bought = await pay(Day(2026, 12, 3), -5000);
    final back = await pay(Day(2026, 12, 12), 5000);
    await store.repayments.link(bought, back, change());
    final read = await days();
    expect(
      [
        for (var day = 1; day <= 31; day++)
          if (marked(read, Day(2026, 12, day))) day,
      ],
      [7, 9, 12],
    );
    expect(was(read, Day(2026, 12, 3)), (0, 0));
  });

  test('what is dated changes nothing of the days until today', () async {
    final bought = await pay(Day(2026, 12, 20), -5000);
    final back = await pay(Day(2026, 12, 27), 5000);
    await store.repayments.link(bought, back, change());
    await pay(Day(2026, 12, 24), -1500);
    final read = await days();
    expect(was(read, Day(2026, 12, 20)), (0, 5000));
    expect(was(read, Day(2026, 12, 24)), (0, 1500));
    expect(was(read, Day(2026, 12, 27)), (0, 0));
    expect(marked(read, Day(2026, 12, 27)), isTrue);
  });

  test('a purchase of an older month that comes back beyond its price, in part '
      'today and in part later', () async {
    final bought = await pay(Day(2026, 10, 3), -5000);
    for (final (day, minor) in [
      (Day(2026, 11, 10), 6000),
      (Day(2026, 12, 28), 1000),
    ]) {
      await store.repayments.link(bought, await pay(day, minor), change());
    }
    // 10,00 were beyond the price in November, and 10,00 more are to come.
    expect(was(await days(), Day(2026, 12, 28)), (1000, 0));
    expect(was(await days(const Month(2026, 11)), Day(2026, 11, 10)), (
      1000,
      0,
    ));
  });

  test('a dated purchase is told with what is dated to come back for it, in '
      'another month too', () async {
    final bought = await pay(Day(2026, 12, 28), -5000);
    final back = await pay(Day(2027, 1, 5), 7000);
    await store.repayments.link(bought, back, change());
    expect(was(await days(), Day(2026, 12, 28)), (0, 0));
    expect(was(await days(_january), Day(2027, 1, 5)), (2000, 0));
  });

  test('what is planned, and what is only marked', () async {
    await plan(Day(2026, 12, 28), Money(70000, _eur));
    await plan(
      Day(2026, 12, 29),
      Money(20000, _eur),
      kind: .transfer,
      to: savings,
    );
    await plan(
      Day(2026, 12, 30),
      Money(9000, _eur),
      kind: .income,
      isCountedOn: false,
    );
    await plan(Day(2026, 12, 31), Money(150000, _eur), kind: .income);
    // From an account that is not to be spent from, too.
    await plan(Day(2026, 12, 26), Money(400, _eur), from: savings);
    final read = await days();
    expect(will(read, Day(2026, 12, 28)), (0, 70000));
    expect(will(read, Day(2026, 12, 29)), (0, 0));
    expect(will(read, Day(2026, 12, 30)), (0, 0));
    expect(will(read, Day(2026, 12, 31)), (150000, 0));
    expect(will(read, Day(2026, 12, 26)), (0, 400));
    expect(
      [
        for (var day = 1; day <= 31; day++)
          if (marked(read, Day(2026, 12, day))) day,
      ],
      [29, 30],
    );
    // What is planned is never in what was recorded.
    expect(was(read, Day(2026, 12, 28)), (0, 0));
    expect(read.plannedOn(Day(2026, 12, 29)), hasLength(1));
  });

  test('what is planned stops after 45 days', () async {
    await plan(Day(2027, 2, 5), Money(100, _eur));
    await plan(Day(2027, 2, 6), Money(200, _eur));
    final read = await days(const Month(2027, 2));
    expect(will(read, Day(2027, 2, 5)), (0, 100));
    expect(will(read, Day(2027, 2, 6)), (0, 0));
    expect(read.plannedOn(Day(2027, 2, 6)), isEmpty);
  });

  test('a month that is over has nothing planned', () async {
    await plan(Day(2026, 12, 28), Money(70000, _eur));
    final read = await days(const Month(2026, 11));
    expect(read.currencies, isEmpty);
  });

  test('the last day of a month still has what is planned today', () async {
    await plan(Day(2026, 12, 31), Money(3000, _eur));
    final last = await days(_december, Day(2026, 12, 31));
    expect(will(last, Day(2026, 12, 31)), (0, 3000));
  });

  test('they are read again after a change', () async {
    final read = store.months
        .watchDays(_december, today: today)
        .map((days) => (was(days, today), will(days, Day(2026, 12, 28))));
    final seen = expectLater(
      read,
      emitsInOrder([
        ((0, 0), (0, 0)),
        ((0, 900), (0, 0)),
        emitsThrough(((0, 900), (0, 70000))),
      ]),
    );
    await pumpEventQueue();
    await pay(today, -900);
    await pumpEventQueue();
    await plan(Day(2026, 12, 28), Money(70000, _eur));
    await seen;
  });
}
