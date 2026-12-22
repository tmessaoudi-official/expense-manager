import 'package:engines/engines.dart';
import 'package:store/store.dart';

import 'phone.dart';

/// A few days of an invented life in two countries, for the tests of the
/// screens. Every account has another type.
Future<void> fillLedger(Store store) async {
  final eur = Currency.of('EUR');
  final tnd = Currency.of('TND');
  final change = testChange();
  await store.identity.createOwner(
    Person(
      id: change.newId(),
      householdId: change.newId(),
      name: '',
      locale: 'fr-FR',
      homeCurrency: eur,
      reportingCurrency: eur,
      digits: DigitsStyle.latin,
      weekStart: 1,
      country: 'FR',
    ),
    change,
  );
  Future<String> account(
    String name,
    AccountType type,
    Money opening, {
    String country = 'FR',
    bool isOnBudget = true,
    bool isOpeningKnown = true,
    Convertibility convertibility = Convertibility.unknown,
  }) => store.accounts.save(
    Account(
      name: name,
      type: type,
      country: country,
      opening: opening,
      openingDay: Day(2026, 12, 1),
      isOnBudget: isOnBudget,
      isOpeningKnown: isOpeningKnown,
      convertibility: convertibility,
    ),
    change,
  );
  final current = await account(
    'Compte courant',
    AccountType.current,
    Money(184230, eur),
  );
  final cash = await account('Espèces', AccountType.cash, Money(6000, eur));
  await account(
    'Livret',
    AccountType.savings,
    Money(520000, eur),
    isOnBudget: false,
  );
  final tunis = await account(
    'Compte à Tunis',
    AccountType.current,
    Money(1250500, tnd),
    country: 'TN',
    convertibility: Convertibility.localOnly,
  );
  await store.accounts.archive(
    await account(
      'Ancienne carte',
      AccountType.card,
      Money(0, eur),
      isOpeningKnown: false,
    ),
    change,
  );
  final categories = {
    for (final category in await store.categories.watch().first)
      ?category.nameKey: category.id!,
  };
  Payment pay(
    String account,
    Money amount,
    Day day,
    String category, {
    String? payee,
    String? note,
    Set<String> tags = const {},
  }) => Payment(
    accountId: account,
    day: day,
    amount: amount,
    splits: [Split(amount: amount, categoryId: categories[category])],
    payee: payee,
    note: note,
    tags: tags,
  );
  await store.entries.save([
    pay(current, Money(231400, eur), Day(2026, 12, 18), 'income.salary'),
    Transfer(
      fromId: current,
      toId: cash,
      day: Day(2026, 12, 19),
      sent: Money(10000, eur),
      received: Money(10000, eur),
    ),
    pay(
      tunis,
      Money(-38750, tnd),
      Day(2026, 12, 20),
      'food.restaurants',
      payee: 'Dar El Marsa',
      tags: {'voyage'},
    ),
    Payment(
      accountId: current,
      day: Day(2026, 12, 21),
      amount: Money(-8640, eur),
      splits: [
        Split(
          amount: Money(-6240, eur),
          categoryId: categories['food.groceries'],
        ),
        Split(
          amount: Money(-2400, eur),
          categoryId: categories['housing.repairs'],
        ),
      ],
      payee: 'Le Marché du coin',
    ),
    pay(cash, Money(-250, eur), Day(2026, 12, 22), 'food.coffee'),
    pay(
      current,
      Money(-3215, eur),
      Day(2026, 12, 22),
      'food.groceries',
      payee: 'Épicerie Barbès',
      note: 'Le petit déjeuner de dimanche',
    ),
  ], change);
}
