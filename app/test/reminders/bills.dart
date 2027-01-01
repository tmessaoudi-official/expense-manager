import 'package:engines/engines.dart';
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

/// A ledger with one bank account. Gives it.
Future<String> oneBank(Store store) async {
  await fillOwner(store);
  return await store.accounts.save(
    Account(
      name: 'Banque',
      type: AccountType.current,
      country: 'FR',
      opening: Money(100000, Currency.of('EUR')),
      openingDay: Day(2025, 1, 1),
    ),
    testChange(),
  );
}

/// Something of 84,50 € that comes back each year, and is announced three days
/// before.
Future<String> remindedBill(
  Store store,
  String bank,
  Day first, {
  String payee = 'Énergie',
  bool isAutopay = false,
  bool isVariable = false,
  SeriesKind kind = .bill,
  int? noticeDays,
  Day? commitmentEndsOn,
  Day? plannedEndOn,
  Trial? trial,
  Money? price,
}) async {
  final (:id, undo: _) = await store.series.create(
    (
      kind: kind,
      name: null,
      categoryId: null,
      isAutopay: isAutopay,
      commitmentEndsOn: commitmentEndsOn,
      noticeDays: noticeDays,
      plannedEndOn: plannedEndOn,
      isReminderOn: true,
      leadDays: 3,
      isCountedOn: true,
      isEstimateCounted: true,
      isUseAsked: true,
    ),
    (
      first: first,
      recurrence: Yearly(month: first.month, day: first.day),
      price: price ?? Money(8450, Currency.of('EUR')),
      accountId: bank,
      toAccountId: null,
      payee: payee,
      isAmountVariable: isVariable,
      careful: null,
      isChargeUnknown: false,
      trial: trial,
    ),
    testChange(),
  );
  return id;
}

/// Of 300,00 € for the food of a month, 250,00 € are gone on [testDay]: nothing
/// is left on the 26th. Gives the purchase.
Future<String> shortLimit(
  Store store,
  String bank, {
  bool isOccasional = false,
}) async {
  final eur = Currency.of('EUR');
  final food = (await store.categories.all())
      .firstWhere((one) => one.nameKey == 'food.groceries')
      .id!;
  await store.budgets.save(
    (categoryId: food, currency: eur, span: LimitSpan.period),
    amount: Money(30000, eur),
    from: Day(2026, 12, 1),
    change: testChange(),
  );
  final [id] = await store.entries.save([
    Payment(
      accountId: bank,
      day: testDay,
      amount: Money(-25000, eur),
      splits: [Split(amount: Money(-25000, eur), categoryId: food)],
      isOccasional: isOccasional,
    ),
  ], testChange());
  return id;
}

/// 40,00 € that can only be used until [until].
Future<String> giftCard(Store store, Day until) => store.accounts.save(
  Account(
    name: 'Amazon',
    type: AccountType.wallet,
    country: 'FR',
    opening: Money(4000, Currency.of('EUR')),
    openingDay: Day(2026, 12, 1),
    isOnBudget: false,
    limits: const AccountLimits(beyond: BeyondLimit.stop, onlyAt: 'Amazon'),
    openingExpiresOn: until,
  ),
  testChange(),
);

/// What counts for zakat, above its threshold since the 5th of January: the
/// lunar year is complete on the 26th of December.
Future<void> lunarYear(Store store) async {
  final eur = Currency.of('EUR');
  final since = Day(2026, 1, 5);
  final id = await store.accounts.save(
    Account(
      name: 'Livret',
      type: AccountType.savings,
      country: 'FR',
      opening: Money(900000, eur),
      openingDay: since,
    ),
    testChange(),
  );
  await store.zakat.count({id}, testChange());
  await store.zakat.saveThreshold(
    TypedThreshold(country: 'FR', amount: Money(700000, eur), from: since),
    testChange(),
  );
}

/// A bank that costs 9,00 € each month its card pays nothing. Gives it.
Future<String> cardToUse(Store store, {MonthlyUse use = MonthlyUse.purchase}) =>
    store.accounts.save(
      Account(
        name: 'En ligne',
        type: AccountType.current,
        country: 'FR',
        opening: Money(50000, Currency.of('EUR')),
        openingDay: Day(2026, 12, 1),
        monthlyUse: use,
        monthlyFee: Money(900, Currency.of('EUR')),
      ),
      testChange(),
    );

/// An account whose opening balance was given in November, and that moved
/// since. The user asks to be told of the check of each month.
Future<void> accountToCheck(Store store) async {
  final eur = Currency.of('EUR');
  final id = await store.accounts.save(
    Account(
      name: 'En ligne',
      type: AccountType.current,
      country: 'FR',
      opening: Money(50000, eur),
      openingDay: Day(2026, 11, 1),
    ),
    testChange(on: Day(2026, 11, 1)),
  );
  final sum = Money(-1200, eur);
  await store.entries.save([
    Payment(
      accountId: id,
      day: testDay,
      amount: sum,
      splits: [Split(amount: sum)],
    ),
  ], testChange());
  await store.reminders.choose((
    rules: const ReminderRules(off: {.pace}),
    showsAmounts: true,
  ), now: testNow.toUtc());
}

/// The user asks for the reminders of the limits.
Future<void> askForLimits(Store store) => store.reminders.choose((
  rules: const ReminderRules(off: {.accounts}),
  showsAmounts: false,
), now: testNow.toUtc());
