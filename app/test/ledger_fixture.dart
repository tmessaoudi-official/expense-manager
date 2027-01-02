import 'package:engines/engines.dart';
import 'package:store/store.dart';

import 'phone.dart';

/// A few days of an invented life in two countries, for the tests of the
/// screens. Every account has another type.
Future<void> fillLedger(Store store) async {
  final eur = Currency.of('EUR');
  final tnd = Currency.of('TND');
  final change = testChange();
  await fillOwner(store);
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

/// What the first run writes by itself.
Future<void> fillOwner(Store store) async {
  final change = testChange();
  final eur = Currency.of('EUR');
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
}

/// One purchase in each category, where nobody wrote who was paid. Dinars are
/// the widest amounts, and a category has the longest words.
Future<void> fillUnnamed(Store store) async {
  await fillLedger(store);
  final amount = Money(-38750, Currency.of('TND'));
  final account = (await store.accounts.watch().first).singleWhere(
    (account) => account.currency == amount.currency,
  );
  await store.entries.save([
    for (final category in await store.categories.watch().first)
      Payment(
        accountId: account.id!,
        day: testDay,
        amount: amount,
        splits: [Split(amount: amount, categoryId: category.id)],
      ),
  ], testChange());
}

/// The same life, with what counts for zakat: a lunar year is complete and
/// waits, and another one goes on.
Future<void> fillZakat(Store store) async {
  await fillLedger(store);
  final tnd = Currency.of('TND');
  final since = Day(2025, 6, 27);
  final id = await store.accounts.save(
    Account(
      name: 'Épargne à Tunis',
      type: AccountType.savings,
      country: 'TN',
      opening: Money(45000000, tnd),
      openingDay: since,
      isOnBudget: false,
    ),
    testChange(on: since),
  );
  await store.zakat.count({id}, testChange());
  await store.zakat.saveThreshold(
    TypedThreshold(
      country: 'TN',
      amount: Money(32000000, tnd),
      from: since,
      note: 'Radio nationale',
    ),
    testChange(),
  );
  await store.rates.keep([
    DatedRate(
      day: Day(2026, 12, 1),
      rate: FxRate(
        base: Currency.of('EUR'),
        quote: tnd,
        value: Decimal.parse('3.4'),
        day: Day(2026, 12, 1),
        provider: FxProvider.bct,
      ),
    ),
  ], testChange());
  await store.zakat.saveItem(
    ZakatItem(
      label: 'Or',
      kind: ZakatItemKind.owned,
      amount: Money(150000, Currency.of('EUR')),
      from: Day(2026, 12, 1),
    ),
    testChange(),
  );
  await store.zakat.saveItem(
    ZakatItem(
      label: 'Dette au garage',
      kind: ZakatItemKind.owed,
      amount: Money(850000, tnd),
      from: Day(2026, 12, 10),
    ),
    testChange(later: const Duration(minutes: 1)),
  );
}

/// The same, once the year that was complete is kept.
Future<void> fillKeptZakat(Store store) async {
  await fillZakat(store);
  final book = await store.zakat.on(testDay);
  await store.zakat.keep(book.zakat!.waiting.single, testChange());
}

/// The same, with euros that count too: the year rests on a rate.
Future<void> fillConvertedZakat(Store store) async {
  await fillZakat(store);
  final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
  final since = Day(2025, 6, 27);
  for (final (value, day) in [('3.3', since), ('3.5', Day(2026, 6, 16))]) {
    await store.rates.keep([
      DatedRate(
        day: day,
        rate: FxRate(
          base: eur,
          quote: tnd,
          value: Decimal.parse(value),
          day: day,
          provider: FxProvider.bct,
        ),
      ),
    ], testChange());
  }
  await store.zakat.saveItem(
    ZakatItem(
      label: 'Prêt',
      kind: ZakatItemKind.owned,
      amount: Money(100000, eur),
      from: since,
    ),
    testChange(later: const Duration(minutes: 2)),
  );
}

/// Once it is kept.
Future<void> fillKeptConvertedZakat(Store store) async {
  await fillConvertedZakat(store);
  final book = await store.zakat.on(testDay);
  await store.zakat.keep(book.zakat!.waiting.single, testChange());
}

/// What counts is below the threshold.
Future<void> fillPoorZakat(Store store) async {
  await fillZakat(store);
  await store.zakat.saveThreshold(
    TypedThreshold(
      country: 'TN',
      amount: Money(98000000, Currency.of('TND')),
      from: Day(2025, 6, 27),
    ),
    testChange(later: const Duration(minutes: 2)),
  );
}

/// The same life, with the account that someone else has at the same bank.
Future<void> fillOwned(Store store) async {
  await fillLedger(store);
  await store.accounts.save(
    Account(
      name: 'Compte courant',
      owner: 'Femme',
      type: AccountType.current,
      country: 'FR',
      opening: Money(90000, Currency.of('EUR')),
      openingDay: Day(2026, 12, 1),
    ),
    testChange(),
  );
}

/// The same life with a purse nobody opened: 10,00 € were paid from it, and
/// something in francs that has no rate.
Future<void> fillPurse(Store store) async {
  await fillLedger(store);
  final eur = Currency.of('EUR');
  final purse = await store.accounts.save(
    Account(
      name: 'Tirelire',
      type: AccountType.cash,
      country: 'FR',
      opening: Money.zero(eur),
      openingDay: Day(2026, 12, 1),
      isOpeningKnown: false,
    ),
    testChange(),
  );
  await store.entries.save([
    for (final (amount, foreign) in [
      (Money(-1000, eur), null),
      (
        Money.zero(eur),
        ForeignAmount(
          original: Money(-15000, Currency.of('XOF')),
          status: FxStatus.unconverted,
        ),
      ),
    ])
      Payment(
        accountId: purse,
        day: testDay,
        amount: amount,
        splits: [Split(amount: amount)],
        foreign: foreign,
      ),
  ], testChange());
}

/// The same life, with money that friends owe: 45,00 € for a dinner and 60,00 €
/// for train tickets. 31,50 € came in the day after.
Future<void> fillLent(Store store) async {
  await fillLedger(store);
  final eur = Currency.of('EUR');
  final current = (await store.accounts.watch().first).singleWhere(
    (account) => account.name == 'Compte courant',
  );
  await store.entries.save([
    for (final (payee, minor, day) in [
      ('Chez Nadia', -4500, 20),
      ('Billets de train', -6000, 20),
      ('Nadia', 3150, 21),
    ])
      Payment(
        accountId: current.id!,
        day: Day(2026, 12, day),
        amount: Money(minor, eur),
        splits: [Split(amount: Money(minor, eur))],
        payee: payee,
        isExpectedBack: minor < 0,
      ),
  ], testChange());
}

/// Part of the dinner came back: 31,50 €, and 34,000 TND that are 10,00 €.
Future<void> fillPaidBack(Store store) async {
  await fillLent(store);
  final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
  final day = Day(2026, 12, 21);
  await store.rates.keep([
    DatedRate(
      day: day,
      rate: FxRate(
        base: eur,
        quote: tnd,
        value: Decimal.parse('3.4'),
        day: day,
        provider: FxProvider.bct,
      ),
    ),
  ], testChange());
  final accounts = {
    for (final account in await store.accounts.watch().first)
      account.name: account.id!,
  };
  final [samir, _] = await store.entries.save([
    for (final (payee, account, money) in [
      ('Samir', 'Compte à Tunis', Money(34000, tnd)),
      ('Paul', 'Compte courant', Money(500, eur)),
    ])
      Payment(
        accountId: accounts[account]!,
        day: day,
        amount: money,
        splits: [Split(amount: money)],
        payee: payee,
      ),
  ], testChange());
  final ids = {
    for (final entry in await store.entries.watchLatest(limit: 99).first)
      if (entry case Payment(:final payee?, :final id?)) payee: id,
  };
  for (final repayment in [ids['Nadia']!, samir]) {
    await store.repayments.link(ids['Chez Nadia']!, repayment, testChange());
  }
}

/// The same life, with a canteen for Léa twice, shoes for Sami, and one shop
/// for both of them and for nobody.
Future<void> fillPeople(Store store) async {
  await fillLedger(store);
  final eur = Currency.of('EUR');
  final current = (await store.accounts.watch().first).singleWhere(
    (account) => account.name == 'Compte courant',
  );
  await store.entries.save([
    for (final (day, payee, parts) in [
      (3, 'Cantine', [(-4000, 'Léa')]),
      (10, 'Cantine', [(-4200, 'Léa')]),
      (12, 'Chausseur', [(-6000, 'Sami')]),
      (14, 'Bazar', [(-1000, 'Léa'), (-500, 'Sami'), (-250, null)]),
    ])
      Payment(
        accountId: current.id!,
        day: Day(2026, 12, day),
        amount: Money(parts.fold(0, (sum, part) => sum + part.$1), eur),
        payee: payee,
        splits: [
          for (final (minor, person) in parts)
            Split(amount: Money(minor, eur), person: person),
        ],
      ),
  ], testChange());
}

/// The same life, with money that goes between friends: Sami gave one loan back
/// and owes the next, Léa lent more than she got back, Nadia is even, Inès
/// gives hers back in January, and Karim owed something before the app.
Future<void> fillLoans(Store store) async {
  await fillLedger(store);
  final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
  final current = (await store.accounts.watch().first).singleWhere(
    (account) => account.name == 'Compte courant',
  );
  await store.entries.save([
    for (final (day, person, minor, note) in [
      (Day(2026, 11, 5), 'Sami', -20000, 'Réparation du vélo'),
      (Day(2026, 12, 10), 'Sami', 20000, null),
      (Day(2026, 12, 15), 'Sami', -5000, null),
      (Day(2026, 12, 2), 'Léa', 12000, null),
      (Day(2026, 12, 18), 'Léa', -4000, null),
      (Day(2026, 11, 20), 'Nadia', -3000, null),
      (Day(2026, 12, 4), 'Nadia', 3000, null),
      (Day(2026, 12, 1), 'Inès', -6000, null),
      (Day(2027, 1, 2), 'Inès', 6000, null),
    ])
      Payment(
        accountId: current.id!,
        day: day,
        amount: Money(minor, eur),
        isLoan: true,
        note: note,
        splits: [Split(amount: Money(minor, eur), person: person)],
      ),
  ], testChange());
  await store.loans.start(
    'Karim',
    Money(500000, tnd),
    Day(2026, 6, 1),
    testChange(),
  );
}

/// A trip that goes on, paid in two currencies, a wedding to come, and a move
/// that cost more than what was planned.
Future<void> fillEvents(Store store) async {
  await fillLedger(store);
  final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
  await store.rates.keep([
    DatedRate(
      day: Day(2026, 12, 18),
      rate: FxRate(
        base: eur,
        quote: tnd,
        value: Decimal.parse('3.3353'),
        day: Day(2026, 12, 18),
        provider: FxProvider.bct,
      ),
    ),
  ], testChange());
  final accounts = {
    for (final account in await store.accounts.watch().first)
      account.name: account.id!,
  };
  final categories = {
    for (final category in await store.categories.watch().first)
      ?category.nameKey: category.id!,
  };
  for (final (name, kind, first, last, planned, isProposed) in [
    (
      'Déménagement',
      EventKind.move,
      Day(2026, 12, 2),
      Day(2026, 12, 4),
      40000,
      false,
    ),
    (
      'Tunis en famille',
      EventKind.trip,
      Day(2026, 12, 19),
      Day(2027, 1, 3),
      90000,
      true,
    ),
    (
      'Mariage de Leïla',
      EventKind.party,
      Day(2027, 2, 12),
      Day(2027, 2, 14),
      null,
      true,
    ),
  ]) {
    await store.events.save((
      name: name,
      kind: kind,
      first: first,
      last: last,
      currency: eur,
      planned: planned == null ? null : Money(planned, eur),
      isOutOfUsual: true,
      isProposed: isProposed,
    ), testChange());
  }
  final events = {
    for (final event in await store.events.all())
      event.facts.name: event.inEntry,
  };
  final (trip, move) = (events['Tunis en famille'], events['Déménagement']);
  await store.entries.save([
    for (final (day, payee, amount, category, event) in [
      (
        Day(2026, 12, 3),
        'Location camion',
        Money(-45400, eur),
        'housing.repairs',
        move,
      ),
      (
        Day(2026, 12, 4),
        'Vols vers Tunis',
        Money(-21200, eur),
        'leisure.travel',
        trip,
      ),
      (
        Day(2026, 12, 20),
        'Hôtel Carthage',
        Money(-310000, tnd),
        'leisure.travel',
        trip,
      ),
      (Day(2026, 12, 21), 'Taxi', Money(-25500, tnd), 'transport.taxi', trip),
      (
        Day(2026, 12, 28),
        'Musée du Bardo',
        Money(-39000, tnd),
        'leisure.outings',
        trip,
      ),
    ])
      Payment(
        accountId:
            accounts[amount.currency.code == 'EUR'
                ? 'Compte courant'
                : 'Compte à Tunis']!,
        day: day,
        amount: amount,
        splits: [Split(amount: amount, categoryId: categories[category])],
        payee: payee,
        event: event,
      ),
  ], testChange());
}

/// Dinars paid since 17 December, after months in euro: a stay that no event
/// holds (`INS-017`).
Future<void> fillStay(Store store) async {
  await fillLedger(store);
  final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
  final accounts = {
    for (final account in await store.accounts.watch().first)
      account.name: account.id!,
  };
  await store.entries.save([
    for (final (day, payee, amount) in [
      for (var week = 0; week < 24; week++)
        (Day(2026, 7, 1).addDays(week * 6), 'Primeur', Money(-2150, eur)),
      (Day(2026, 12, 17), 'Café des Nattes', Money(-8500, tnd)),
      (Day(2026, 12, 18), 'Taxi', Money(-12000, tnd)),
      (Day(2026, 12, 19), 'Marché central', Money(-43700, tnd)),
      (Day(2026, 12, 21), 'Taxi', Money(-9000, tnd)),
    ])
      Payment(
        accountId:
            accounts[amount.currency.code == 'EUR'
                ? 'Compte courant'
                : 'Compte à Tunis']!,
        day: day,
        amount: amount,
        splits: [Split(amount: amount)],
        payee: payee,
      ),
  ], testChange());
}

/// The same life since June, a month of each kind: about even in June, nothing
/// in July, only a transfer in August, nothing that came in in September, a
/// repair in October that cost more than the rest, money saved in November.
Future<void> fillMonths(Store store) async {
  await fillLedger(store);
  final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
  final accounts = {
    for (final account in await store.accounts.watch().first)
      account.name: account.id!,
  };
  final current = accounts['Compte courant']!;
  final tunis = accounts['Compte à Tunis']!;
  final ids = await store.entries.save([
    for (final (month, day, payee, minor, isOccasional) in [
      (6, 3, 'Loyer de juin', -89000, false),
      (6, 27, 'Employeur', 90000, false),
      (9, 9, 'Pharmacie du port', -6420, false),
      (10, 5, 'Loyer d’octobre', -85000, false),
      (10, 12, 'Garage Lopez', -148000, true),
      (10, 20, 'Marché', -38800, false),
      (10, 27, 'Employeur', 231400, false),
      (11, 5, 'Loyer', -85000, false),
      (11, 8, 'Chez Nadia', -9000, false),
      (11, 10, 'Nadia', 6000, false),
      (11, 20, 'Primeur', -41230, false),
      (11, 27, 'Employeur', 231400, false),
      (12, 12, 'Mariage de Leïla', -20000, true),
    ])
      Payment(
        accountId: current,
        day: Day(2026, month, day),
        amount: Money(minor, eur),
        splits: [Split(amount: Money(minor, eur))],
        payee: payee,
        isOccasional: isOccasional,
      ),
    Payment(
      accountId: tunis,
      day: Day(2026, 11, 16),
      amount: Money(-120500, tnd),
      splits: [Split(amount: Money(-120500, tnd))],
      payee: 'Monoprix Tunis',
    ),
    Payment(
      accountId: current,
      day: Day(2026, 11, 15),
      amount: Money.zero(eur),
      splits: [Split(amount: Money.zero(eur))],
      payee: 'Taxi Yoff',
      foreign: ForeignAmount(
        original: Money(-15000, Currency.of('XOF')),
        status: FxStatus.unconverted,
      ),
    ),
    Transfer(
      fromId: current,
      toId: accounts['Livret']!,
      day: Day(2026, 8, 4),
      sent: Money(50000, eur),
      received: Money(50000, eur),
    ),
    Transfer(
      fromId: current,
      toId: tunis,
      day: Day(2026, 11, 14),
      sent: Money(20000, eur),
      received: Money(655000, tnd),
    ),
  ], testChange());
  await store.repayments.link(ids[8], ids[9], testChange());
}

/// The same life with limits, one in each state: groceries that hold and carry
/// what is left, coffee that runs out, repairs that are over with an occasional
/// one, restaurants in dinars, transport from January on, and two for the year.
Future<void> fillBudget(Store store) async {
  await fillMonths(store);
  final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
  final categories = {
    for (final category in await store.categories.watch().first)
      ?category.nameKey: category.id!,
  };
  final current = (await store.accounts.watch().first).singleWhere(
    (account) => account.name == 'Compte courant',
  );
  await store.entries.save([
    for (final (month, day, minor, category, isOccasional) in [
      (11, 12, -21500, 'food.groceries', false),
      (12, 4, -14000, 'food.groceries', false),
      (12, 9, -2400, 'food.coffee', false),
      (12, 15, -30000, 'housing.repairs', true),
    ])
      Payment(
        accountId: current.id!,
        day: Day(2026, month, day),
        amount: Money(minor, eur),
        splits: [
          Split(amount: Money(minor, eur), categoryId: categories[category]),
        ],
        isOccasional: isOccasional,
      ),
  ], testChange());
  final november = Change(
    at: testNow.toUtc(),
    today: Day(2026, 11, 10),
    newId: testChange().newId,
  );
  for (final (category, minor, currency, span, from, carry) in [
    ('food.groceries', 25000, eur, LimitSpan.period, (11, 1), _surplus),
    ('food.groceries', 30000, eur, LimitSpan.period, (12, 1), _surplus),
    ('food.coffee', 3000, eur, LimitSpan.period, (12, 1), _nothing),
    ('housing.repairs', 10000, eur, LimitSpan.period, (12, 1), _nothing),
    ('food.restaurants', 200000, tnd, LimitSpan.period, (12, 1), _nothing),
    ('food', 240000, eur, LimitSpan.year, (1, 1), _nothing),
    ('housing.repairs', 20000, eur, LimitSpan.year, (1, 1), _nothing),
  ]) {
    await store.budgets.save(
      (categoryId: categories[category]!, currency: currency, span: span),
      amount: Money(minor, currency),
      from: Day(2026, from.$1, from.$2),
      carry: carry,
      change: from.$1 == 12 ? testChange() : november,
    );
  }
  await store.budgets.save(
    (
      categoryId: categories['transport']!,
      currency: eur,
      span: LimitSpan.period,
    ),
    amount: Money(6000, eur),
    from: Day(2027, 1, 1),
    change: testChange(),
  );
  // 0,25 € for a dinar until the 11th, and 0,5 € on the eleven days since.
  await store.rates.keep([
    for (final (day, value) in [
      (Day(2026, 11, 30), '4'),
      (Day(2026, 12, 12), '2'),
    ])
      DatedRate(
        day: day,
        rate: FxRate(
          base: eur,
          quote: tnd,
          value: Decimal.parse(value),
          day: day,
          provider: FxProvider.bct,
        ),
      ),
  ], testChange());
}

/// The same life, with a budget by the week that has no limit yet.
Future<void> fillWeeks(Store store) async {
  await fillLedger(store);
  await store.budgets.chooseCycle(const .weekly(), testChange());
}

/// The same life with limits, and weeks that begin on the 28th.
Future<void> fillWeeksToCome(Store store) async {
  await fillBudget(store);
  const weeks = BudgetCycle.weekly();
  final plan = await store.budgets.planCycle(weeks, today: testDay);
  await store.budgets.changeCycle(plan, weeks, testChange());
}

/// The same life with payments that are not like the others: a market that cost
/// much more than usual, a car park paid twice on one day, and a shop in dinars
/// paid twice in three days.
Future<void> fillInsights(Store store) async {
  await fillBudget(store);
  final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
  final accounts = {
    for (final account in await store.accounts.watch().first)
      account.name: account.id!,
  };
  await store.entries.save([
    for (final (month, day, payee, amount) in [
      for (final (month, day, minor) in [
        (10, 17, 2890),
        (10, 24, 3140),
        (10, 31, 3020),
        (11, 7, 2975),
        (11, 21, 3260),
        (12, 5, 2905),
        (12, 19, 9640),
      ])
        (month, day, 'Marché des Capucins', Money(-minor, eur)),
      (12, 21, 'Parking Gambetta', Money(-1200, eur)),
      (12, 21, 'Parking Gambetta', Money(-1200, eur)),
      (12, 16, 'Pâtisserie du Lac', Money(-24500, tnd)),
      (12, 18, 'Pâtisserie du Lac', Money(-24500, tnd)),
    ])
      Payment(
        accountId:
            accounts[amount.currency.code == 'EUR'
                ? 'Compte courant'
                : 'Compte à Tunis']!,
        day: Day(2026, month, day),
        amount: amount,
        splits: [Split(amount: amount)],
        payee: payee,
      ),
  ], testChange());
}

const CarryOver _surplus = CarryOver.carrySurplus;
const CarryOver _nothing = CarryOver.none;

/// The same life, with a file of the bank in it. The app found six categories
/// by itself: three from what was paid at Nadia's, three from its own list.
Future<void> fillGuesses(Store store) async {
  await fillLedger(store);
  final eur = Currency.of('EUR');
  final current = (await store.accounts.watch().first)
      .singleWhere((account) => account.name == 'Compte courant')
      .id!;
  final restaurants = (await store.categories.watch().first)
      .singleWhere((category) => category.nameKey == 'food.restaurants')
      .id;
  await store.entries.save([
    for (final day in [3, 4])
      Payment(
        accountId: current,
        day: Day(2026, 12, day),
        amount: Money(-2100, eur),
        splits: [
          Split(
            amount: Money(-2100, eur),
            categoryId: restaurants,
            source: CategorySource.user,
          ),
        ],
        payee: 'Chez Nadia',
      ),
  ], testChange());
  final nadia = (await store.payees.watch().first).singleWhere(
    (payee) => payee.name == 'Chez Nadia',
  );
  await store.payees.claim(nadia.id, 'CB NADIA SARL', testChange());
  final lines = await store.imports.judge(current, [
    for (final (line, (day, minor, label)) in [
      (9, -1850, 'CB NADIA SARL 09/12'),
      (10, -1920, 'CB NADIA SARL 10/12'),
      (11, -2240, 'CB NADIA SARL 11/12'),
      (12, -1130, 'CB PHARMACIE DU PORT 12/12'),
      (14, -870, 'CB PHARMACIE DU PORT 14/12'),
      (15, -420, 'CB BOULANGERIE ANGE 15/12'),
    ].indexed)
      StatementLine(
        line: line + 1,
        day: Day(2026, 12, day),
        amount: Money(minor, eur),
        label: label,
      ),
  ]);
  await store.imports.save(
    StatementImport(
      accountId: current,
      fileName: 'releve.csv',
      sha256: 'releve',
      lines: [
        for (final seen in lines) (seen: seen, choice: const CreateEntry()),
      ],
    ),
    testChange(),
  );
}

/// The same life, once it has several currencies. The rates are invented.
Future<void> fillTravels(Store store) async {
  await fillLedger(store);
  final eur = Currency.of('EUR');
  final tnd = Currency.of('TND');
  final usd = Currency.of('USD');
  final xof = Currency.of('XOF');
  await store.rates.keep([
    for (final (quote, value, provider) in [
      (tnd, '3.3353', FxProvider.bct),
      (usd, '1.1', FxProvider.ecb),
    ])
      DatedRate(
        day: Day(2026, 12, 18),
        rate: FxRate(
          base: eur,
          quote: quote,
          value: Decimal.parse(value),
          day: Day(2026, 12, 18),
          provider: provider,
        ),
      ),
  ], testChange());
  final accounts = {
    for (final held in await store.accounts.watchBalances(testDay).first)
      held.account.name: held.account.id!,
  };
  final current = accounts['Compte courant']!;
  Payment abroad(
    String payee,
    Day day,
    Money amount,
    Money original,
    FxStatus status,
  ) => Payment(
    accountId: current,
    day: day,
    amount: amount,
    splits: [Split(amount: amount)],
    payee: payee,
    foreign: ForeignAmount(original: original, status: status),
  );
  await store.entries.save([
    Transfer(
      fromId: current,
      toId: accounts['Compte à Tunis']!,
      day: Day(2026, 12, 19),
      sent: Money(20000, eur),
      received: Money(655000, tnd),
      method: 'Au guichet',
      fees: [Fee(accountId: current, amount: Money(300, eur))],
    ),
    abroad(
      'Libreria',
      Day(2026, 12, 20),
      Money(-5000, eur),
      Money(-5500, usd),
      FxStatus.estimated,
    ),
    abroad(
      'Taxi Yoff',
      Day(2026, 12, 21),
      Money.zero(eur),
      Money(-15000, xof),
      FxStatus.unconverted,
    ),
    abroad(
      'Dar Zarrouk',
      Day(2026, 12, 21),
      Money(-3050, eur),
      Money(-100000, tnd),
      FxStatus.realised,
    ),
  ], testChange());
}

/// The travels, with a server that is paid in dollars and costs more in euros
/// than the month before, eleven payments without a category, and cash that
/// nobody has counted since October.
Future<void> fillMissing(Store store) async {
  await fillTravels(store);
  final (eur, usd) = (Currency.of('EUR'), Currency.of('USD'));
  final current = (await store.accounts.watch().first)
      .firstWhere((one) => one.name == 'Compte courant')
      .id!;
  await comesBack(
    store,
    accountId: current,
    price: Money(1000, usd),
    first: Day(2026, 11, 5),
    payee: 'Serveur',
  );
  Payment pay(Day day, int minor, String payee, {ForeignAmount? foreign}) =>
      Payment(
        accountId: current,
        day: day,
        amount: Money(-minor, eur),
        splits: [Split(amount: Money(-minor, eur))],
        payee: payee,
        foreign: foreign,
      );
  // Each is written on its day: one written weeks later is history, and no card
  // is made of that.
  Future<void> keep(Payment one) =>
      store.entries.save([one], testChange(on: one.day));
  for (final (month, minor) in [(11, 920), (12, 990)]) {
    await keep(
      pay(
        Day(2026, month, 5),
        minor,
        'Serveur',
        foreign: ForeignAmount(
          original: Money(-1000, usd),
          status: FxStatus.realised,
        ),
      ),
    );
  }
  for (var day = 1; day <= 11; day++) {
    await keep(pay(Day(2026, 12, day), 1000 + day * 35, 'Marché $day'));
  }
  await store.accounts.save(
    Account(
      name: 'Tirelire',
      type: AccountType.cash,
      country: 'FR',
      opening: Money(4000, eur),
      openingDay: Day(2026, 10, 3),
    ),
    testChange(),
  );
}

/// Another life, counted in dinars, with one account in euros and no rate.
Future<void> fillTunis(Store store) async {
  final eur = Currency.of('EUR');
  final tnd = Currency.of('TND');
  final change = testChange();
  await store.identity.createOwner(
    Person(
      id: change.newId(),
      householdId: change.newId(),
      name: '',
      locale: 'fr-TN',
      homeCurrency: tnd,
      reportingCurrency: tnd,
      digits: DigitsStyle.latin,
      weekStart: 1,
      country: 'TN',
    ),
    change,
  );
  for (final (name, type, opening, country, convertibility) in [
    (
      'Compte à Tunis',
      AccountType.current,
      Money(1000000, tnd),
      'TN',
      Convertibility.localOnly,
    ),
    (
      'Épargne',
      AccountType.savings,
      Money(500000, tnd),
      'TN',
      Convertibility.localOnly,
    ),
    (
      'Euros',
      AccountType.current,
      Money(50000, eur),
      'FR',
      Convertibility.unknown,
    ),
  ]) {
    await store.accounts.save(
      Account(
        name: name,
        type: type,
        country: country,
        opening: opening,
        openingDay: Day(2026, 12, 1),
        isOnBudget: type != AccountType.savings,
        convertibility: convertibility,
      ),
      change,
    );
  }
}

/// The same life with what comes back: a rent that is paid, a phone that is
/// not, a price that rose, a trial, a bill in dinars, a salary, what goes to
/// the savings, and what is over.
Future<void> fillSeries(Store store) async {
  await fillLedger(store);
  final (eur, tnd, usd) = (
    Currency.of('EUR'),
    Currency.of('TND'),
    Currency.of('USD'),
  );
  final accounts = {
    for (final account in await store.accounts.watch().first)
      account.name: account.id!,
  };
  final categories = {
    for (final category in await store.categories.watch().first)
      ?category.nameKey: category.id!,
  };
  Future<void> paid(String payee, int minor, List<(int month, int day)> days) =>
      store.entries.save([
        for (final (month, day) in days)
          Payment(
            accountId: accounts['Compte courant']!,
            day: Day(2026, month, day),
            amount: Money(-minor, eur),
            splits: [Split(amount: Money(-minor, eur))],
            payee: payee,
          ),
      ], testChange());
  await paid('Agence des Lilas', 75000, [(10, 3), (11, 4), (12, 3)]);
  await paid('Ciné+', 1599, [(10, 10), (11, 10)]);
  await paid('Ciné+', 1799, [(12, 10)]);
  await paid('Mobile Nord', 1299, [(10, 12), (11, 12)]);
  await paid('Salle Vauban', 2990, [(10, 1), (11, 1)]);
  Future<String> add(
    String? payee,
    Money price,
    Day first, {
    SeriesKind kind = SeriesKind.bill,
    Recurrence? recurrence,
    String account = 'Compte courant',
    String? to,
    String? name,
    String? category,
    bool isAutopay = false,
    bool isVariable = false,
    bool isUnknown = false,
    int? noticeDays,
    Trial? trial,
  }) async => (await store.series.create(
    (
      kind: kind,
      name: name,
      categoryId: categories[category],
      isAutopay: isAutopay,
      noticeDays: noticeDays,
      commitmentEndsOn: null,
      plannedEndOn: null,
      isReminderOn: true,
      leadDays: 3,
      isCountedOn: true,
      isEstimateCounted: true,
      isUseAsked: true,
    ),
    (
      first: first,
      recurrence: recurrence ?? Monthly(day: first.day),
      price: price,
      accountId: accounts[account]!,
      toAccountId: accounts[to],
      payee: payee,
      isAmountVariable: isVariable,
      careful: null,
      isChargeUnknown: isUnknown,
      trial: trial,
    ),
    testChange(),
  )).id;
  await add(
    'Agence des Lilas',
    Money(75000, eur),
    Day(2026, 10, 3),
    name: 'Loyer',
    category: 'housing.rent_or_mortgage',
  );
  await add('Mobile Nord', Money(1299, eur), Day(2026, 10, 12));
  await add(
    'Énergie du Port',
    Money(8500, eur),
    Day(2026, 12, 23),
    recurrence: const Monthly(day: 23, every: 2),
    isAutopay: true,
    isVariable: true,
  );
  await add(
    'Réseau Carthage',
    Money(45000, tnd),
    Day(2026, 12, 26),
    account: 'Compte à Tunis',
  );
  await add(
    'Ciné+',
    Money(1599, eur),
    Day(2026, 10, 10),
    kind: SeriesKind.subscription,
    isAutopay: true,
    noticeDays: 10,
  );
  await add(
    'Dessins en ligne',
    Money(1200, usd),
    Day(2026, 12, 29),
    kind: SeriesKind.subscription,
    isAutopay: true,
    trial: (endsOn: Day(2027, 1, 15), price: Money(0, usd)),
  );
  await add(
    'Nuage',
    Money(299, eur),
    Day(2027, 1, 7),
    kind: SeriesKind.subscription,
    isUnknown: true,
  );
  await add(
    'Atelier Moreau',
    Money(231400, eur),
    Day(2026, 12, 31),
    kind: SeriesKind.income,
    recurrence: const Monthly(day: lastDayOfMonth),
    category: 'income.salary',
  );
  await add(
    null,
    Money(20000, eur),
    Day(2027, 1, 5),
    kind: SeriesKind.transfer,
    to: 'Livret',
    isAutopay: true,
  );
  final over = await add('Salle Vauban', Money(2990, eur), Day(2026, 10, 1));
  await store.series.end(over, Day(2026, 11, 30), testChange());
}

/// The same life with a budget from payday to payday.
Future<void> fillPaydays(Store store) async {
  await fillSeries(store);
  final income = (await store.series.watch(testDay).first).firstWhere(
    (of) => of.isIncome,
  );
  await store.budgets.chooseCycle(
    .payday(Paydays(incomeId: income.id, terms: income.series.terms)),
    testChange(),
  );
}

/// All that a user may have to confirm.
Future<void> fillAllToConfirm(Store store) =>
    fillPairs(store, withGuesses: true);

/// Two pairs of entries that may each be one transfer, among categories that
/// wait too when [withGuesses].
Future<void> fillPairs(Store store, {bool withGuesses = false}) async {
  await (withGuesses ? fillGuesses : fillLedger)(store);
  final eur = Currency.of('EUR');
  final accounts = {
    for (final account in await store.accounts.watch().first)
      account.name: account.id!,
  };
  final food = (await store.categories.watch().first)
      .singleWhere((category) => category.nameKey == 'food.groceries')
      .id;
  Payment one(
    String account,
    int day,
    int minor, {
    String? payee,
    String? note,
    String? category,
  }) => Payment(
    accountId: accounts[account]!,
    day: Day(2026, 12, day),
    amount: Money(minor, eur),
    splits: [Split(amount: Money(minor, eur), categoryId: category)],
    payee: payee,
    note: note,
  );

  await store.entries.save([
    one(
      'Compte courant',
      20,
      -25000,
      payee: 'Épargne du mois',
      note: 'Comme prévu',
      category: food,
    ),
    one('Livret', 21, 25000, payee: 'Versement'),
    one('Livret', 13, -4000),
    one('Espèces', 13, 4000, payee: 'Retrait'),
  ], testChange());
}

/// Eight weeks of shopping that make a usual week, and bills, an income that is
/// counted on and one that is not in the weeks to come. [bank] is what the
/// account held on the first day.
Future<void> fillAhead(Store store, {int bank = 190000}) async {
  await fillOwner(store);
  final eur = Currency.of('EUR');
  final account = await store.accounts.save(
    Account(
      name: 'Compte courant',
      type: AccountType.current,
      country: 'FR',
      opening: Money(bank, eur),
      openingDay: Day(2026, 10, 19),
    ),
    testChange(),
  );
  await store.entries.save([
    for (var week = 0; week < 9; week++)
      for (final (day, minor) in [
        (0, 1850 + 310 * (week % 3)),
        (3, 2600 + 450 * (week % 4)),
        (5, 3900 + 900 * (week % 2)),
      ])
        Payment(
          accountId: account,
          day: Day(2026, 10, 19).addDays(7 * week + day),
          amount: Money(-minor, eur),
          splits: [Split(amount: Money(-minor, eur))],
          payee: 'Marché Vauban',
        ),
  ], testChange());
  for (final (payee, kind, day, minor, isCountedOn) in [
    ('Loyer', SeriesKind.bill, Day(2027, 1, 3), 41000, true),
    ('Assurance', SeriesKind.bill, Day(2027, 1, 9), 6200, true),
    ('Employeur', SeriesKind.income, Day(2027, 1, 15), 84000, true),
    ('Cours particuliers', SeriesKind.income, Day(2027, 1, 24), 12000, false),
  ]) {
    await store.series.create(
      (
        kind: kind,
        name: null,
        categoryId: null,
        isAutopay: true,
        noticeDays: null,
        commitmentEndsOn: null,
        plannedEndOn: null,
        isReminderOn: false,
        leadDays: 3,
        isCountedOn: isCountedOn,
        isEstimateCounted: true,
        isUseAsked: true,
      ),
      (
        first: day,
        recurrence: Monthly(day: day.day),
        price: Money(minor, eur),
        accountId: account,
        toAccountId: null,
        payee: payee,
        isAmountVariable: false,
        careful: null,
        isChargeUnknown: false,
        trial: null,
      ),
      testChange(),
    );
  }
  await store.foresight.keepAside(Money(10000, eur), testChange());
}

/// A ledger that began on 1 August, long enough for the end of the year to be
/// estimated: weeks of 60,00, 70,00, 80,00 and 90,00 €, a third of it coffee,
/// the rest groceries with a limit when it [isLimited]; pay and rent each
/// month, with one more of each to come this year; an occasional repair; two
/// lessons that may be paid, and a bill in francs that has no rate.
Future<void> fillYear(Store store, {bool isLimited = true}) async {
  await fillOwner(store);
  final (eur, chf) = (Currency.of('EUR'), Currency.of('CHF'));
  final categories = {
    for (final category in await store.categories.watch().first)
      ?category.nameKey: category.id!,
  };
  final account = await store.accounts.save(
    Account(
      name: 'Compte courant',
      type: AccountType.current,
      country: 'FR',
      opening: Money(120000, eur),
      openingDay: Day(2026, 8, 1),
    ),
    testChange(),
  );
  Payment one(
    Day day,
    String payee,
    int minor, {
    String? category,
    bool isOccasional = false,
  }) => Payment(
    accountId: account,
    day: day,
    amount: Money(minor, eur),
    splits: [
      Split(amount: Money(minor, eur), categoryId: categories[category]),
    ],
    payee: payee,
    isOccasional: isOccasional,
  );
  await store.entries.save([
    one(Day(2026, 8, 1), 'Boulangerie', -1000, category: 'food.groceries'),
    // Monday 3 August is the first of twenty whole weeks.
    for (var week = 0; week < 20; week++) ...[
      for (final day in [1, 4])
        one(
          Day(2026, 8, 3).addDays(7 * week + day),
          'Marché Vauban',
          -(2000 + 1000 * (week % 4) ~/ 3),
          category: 'food.groceries',
        ),
      one(
        Day(2026, 8, 3).addDays(7 * week + 5),
        'Café du port',
        -(6000 + 1000 * (week % 4)) + 2 * (2000 + 1000 * (week % 4) ~/ 3),
        category: 'food.coffee',
      ),
    ],
    for (var month = 8; month < 12; month++) ...[
      one(Day(2026, month, 28), 'Loyer', -65000),
      one(Day(2026, month, 29), 'Employeur', 120000),
    ],
    one(
      Day(2026, 10, 12),
      'Garage Lopez',
      -14800,
      category: 'housing.repairs',
      isOccasional: true,
    ),
  ], testChange());
  for (final (payee, kind, day, price, recurrence, isCountedOn)
      in <(String, SeriesKind, Day, Money, Recurrence, bool)>[
        (
          'Loyer',
          .bill,
          Day(2026, 8, 28),
          Money(65000, eur),
          const Monthly(day: 28),
          true,
        ),
        (
          'Employeur',
          .income,
          Day(2026, 8, 29),
          Money(120000, eur),
          const Monthly(day: 29),
          true,
        ),
        (
          'Cours particuliers',
          .income,
          Day(2026, 12, 24),
          Money(2500, eur),
          Weekly(weekdays: const [4]),
          false,
        ),
        (
          'Chalet Morel',
          .bill,
          Day(2026, 12, 30),
          Money(4000, chf),
          const Monthly(day: 30),
          true,
        ),
      ]) {
    await store.series.create(
      (
        kind: kind,
        name: null,
        categoryId: null,
        isAutopay: true,
        noticeDays: null,
        commitmentEndsOn: null,
        plannedEndOn: null,
        isReminderOn: false,
        leadDays: 3,
        isCountedOn: isCountedOn,
        isEstimateCounted: true,
        isUseAsked: true,
      ),
      (
        first: day,
        recurrence: recurrence,
        price: price,
        accountId: account,
        toAccountId: null,
        payee: payee,
        isAmountVariable: false,
        careful: null,
        isChargeUnknown: false,
        trial: null,
      ),
      testChange(),
    );
  }
  if (!isLimited) return;
  await store.budgets.save(
    (
      categoryId: categories['food.groceries']!,
      currency: eur,
      span: LimitSpan.period,
    ),
    amount: Money(26000, eur),
    from: Day(2026, 12, 1),
    change: testChange(),
  );
}

/// The same with less: from 29 December on, money is missing. A transfer to the
/// savings, an income that is late and dinars, some of which stay in Tunisia,
/// can help. 130,60 € are there.
Future<void> fillShort(Store store) async {
  await fillAhead(store, bank: 100000);
  final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
  final account = (await store.accounts.watch().first).single.id!;
  Future<String> open(
    String name,
    Money opening, {
    AccountType type = .current,
    Convertibility convertibility = .unknown,
  }) => store.accounts.save(
    Account(
      name: name,
      type: type,
      country: opening.currency == eur ? 'FR' : 'TN',
      convertibility: convertibility,
      isOnBudget: type == .current,
      opening: opening,
      openingDay: Day(2026, 10, 19),
    ),
    testChange(),
  );
  final savings = await open('Livret A', Money(210000, eur), type: .savings);
  await open('Compte Tunis', Money(340000, tnd), convertibility: .convertible);
  await open('Dinars', Money(900000, tnd), convertibility: .localOnly);
  for (final (payee, kind, day, minor) in [
    (null, SeriesKind.transfer, Day(2026, 12, 29), 5000),
    ('Mutuelle', SeriesKind.income, Day(2026, 12, 19), 4100),
  ]) {
    await store.series.create(
      (
        kind: kind,
        name: null,
        categoryId: null,
        isAutopay: true,
        noticeDays: null,
        commitmentEndsOn: null,
        plannedEndOn: null,
        isReminderOn: false,
        leadDays: 3,
        isCountedOn: true,
        isEstimateCounted: true,
        isUseAsked: true,
      ),
      (
        first: day,
        recurrence: Monthly(day: day.day),
        price: Money(minor, eur),
        accountId: account,
        toAccountId: kind == .transfer ? savings : null,
        payee: payee,
        isAmountVariable: false,
        careful: null,
        isChargeUnknown: false,
        trial: null,
      ),
      testChange(),
    );
  }
}

/// A small income comes before the rent, and the salary after it.
Future<void> fillTwoIncomes(Store store) async {
  await fillOwner(store);
  final eur = Currency.of('EUR');
  final account = await store.accounts.save(
    Account(
      name: 'Compte courant',
      type: AccountType.current,
      country: 'FR',
      opening: Money(120000, eur),
      openingDay: Day(2026, 12, 1),
    ),
    testChange(),
  );
  for (final (payee, kind, day, minor) in [
    ('Remise Mobile', SeriesKind.income, Day(2026, 12, 24), 2000),
    ('Loyer', SeriesKind.bill, Day(2026, 12, 27), 90000),
    ('Employeur', SeriesKind.income, Day(2027, 1, 3), 210000),
  ]) {
    await comesBack(
      store,
      accountId: account,
      price: Money(minor, eur),
      first: day,
      kind: kind,
      payee: payee,
    );
  }
}

/// Adds what comes back to a ledger.
Future<String> comesBack(
  Store store, {
  required String accountId,
  required Money price,
  required Day first,
  SeriesKind kind = SeriesKind.subscription,
  String? payee,
  Recurrence? recurrence,
  String? toAccountId,
  int? noticeDays,
  Day? plannedEndOn,
  Trial? trial,
  String? categoryId,
  bool isAmountVariable = false,
}) async => (await store.series.create(
  (
    kind: kind,
    name: null,
    categoryId: categoryId,
    isAutopay: true,
    noticeDays: noticeDays,
    commitmentEndsOn: null,
    plannedEndOn: plannedEndOn,
    isReminderOn: false,
    leadDays: 3,
    isCountedOn: true,
    isEstimateCounted: true,
    isUseAsked: true,
  ),
  (
    first: first,
    recurrence: recurrence ?? Monthly(day: first.day),
    price: price,
    accountId: accountId,
    toAccountId: toAccountId,
    payee: payee ?? (toAccountId == null ? 'Club' : null),
    isAmountVariable: isAmountVariable,
    careful: null,
    isChargeUnknown: false,
    trial: trial,
  ),
  testChange(),
)).id;

/// A week of purchases to look back on, and two subscriptions whose use of
/// November is asked about. The films were not used in October.
Future<void> fillReview(Store store) async {
  await fillAhead(store);
  final eur = Currency.of('EUR');
  final current = (await store.accounts.watch().first).single.id!;
  final [fun, health] = [
    for (final (name, nature) in [
      ('Loisirs', CategoryNature.discretionary),
      ('Santé', CategoryNature.essential),
    ])
      await store.categories.save(
        Category(
          name: name,
          kind: CategoryKind.expense,
          nature: nature,
          colour: '#AA5500',
          icon: 'ticket',
        ),
        testChange(),
        language: 'fr',
      ),
  ];
  await store.entries.save([
    for (final (day, payee, minor, category) in [
      (Day(2026, 12, 15), 'Billets du concert', 8400, fun),
      (Day(2026, 12, 17), 'Pharmacie du Port', 3500, health),
      (Day(2026, 12, 18), 'Librairie Kléber', 4250, fun),
      (Day(2026, 12, 18), 'Café du Théâtre', 640, fun),
      (Day(2026, 12, 19), 'Casque audio', 12900, fun),
      for (final month in [10, 11, 12]) ...[
        (Day(2026, month, 5), 'Films en ligne', 1349, fun),
        (Day(2026, month, 16), 'Salle Vauban', 2990, fun),
      ],
    ])
      Payment(
        accountId: current,
        day: day,
        amount: Money(-minor, eur),
        splits: [Split(amount: Money(-minor, eur), categoryId: category)],
        payee: payee,
      ),
  ], testChange());
  final films = await comesBack(
    store,
    accountId: current,
    payee: 'Films en ligne',
    price: Money(1349, eur),
    first: Day(2026, 10, 5),
    categoryId: fun,
  );
  await comesBack(
    store,
    accountId: current,
    payee: 'Salle Vauban',
    price: Money(2990, eur),
    first: Day(2026, 10, 16),
    categoryId: fun,
  );
  await store.ratings.tellUse(
    films,
    const Month(2026, 10),
    const Use.level(UseLevel.never),
    testChange(),
  );
}

/// The same, once the films were not used in November either.
Future<void> fillUnused(Store store) async {
  await fillReview(store);
  final series = await store.series.watch(testDay).first;
  await store.ratings.tellUse(
    series.firstWhere((one) => one.payee == 'Films en ligne').id,
    const Month(2026, 11),
    const Use.level(UseLevel.never),
    testChange(),
  );
}

/// Weeks that are known, too little money in January, and one of each thing
/// that can be proposed: a trial that ends, a subscription to leave, savings to
/// put off, a price that rose, a payment made twice, and a purchase that nobody
/// paid back. The insurance of the year is left for later: a week has room for
/// three.
Future<void> fillSuggestions(Store store) async {
  await fillAhead(store, bank: 100000);
  final eur = Currency.of('EUR');
  final current = (await store.accounts.watch().first).single.id!;
  final savings = await store.accounts.save(
    Account(
      name: 'Livret',
      type: AccountType.savings,
      country: 'FR',
      opening: Money(50000, eur),
      isOnBudget: false,
      openingDay: Day(2026, 10, 19),
    ),
    testChange(),
  );
  await comesBack(
    store,
    accountId: current,
    payee: 'Dessins en ligne',
    price: Money(999, eur),
    first: Day(2026, 11, 25),
    trial: (endsOn: Day(2026, 12, 24), price: Money(0, eur)),
  );
  await comesBack(
    store,
    accountId: current,
    payee: 'Salle Vauban',
    price: Money(2990, eur),
    first: Day(2027, 1, 7),
    noticeDays: 10,
    plannedEndOn: Day(2026, 12, 28),
  );
  await comesBack(
    store,
    accountId: current,
    toAccountId: savings,
    kind: SeriesKind.transfer,
    price: Money(15000, eur),
    first: Day(2026, 12, 27),
  );
  await store.entries.save([
    for (final (day, payee, minor) in [
      (Day(2026, 11, 10), 'Ciné+', 1599),
      (Day(2026, 12, 10), 'Ciné+', 1799),
      (Day(2026, 12, 21), 'Parking Gambetta', 1200),
      (Day(2026, 12, 21), 'Parking Gambetta', 1200),
    ])
      Payment(
        accountId: current,
        day: day,
        amount: Money(-minor, eur),
        splits: [Split(amount: Money(-minor, eur))],
        payee: payee,
      ),
  ], testChange());
  // Written down that day: what is entered long after is no news.
  await store.entries.save([
    Payment(
      accountId: current,
      day: Day(2026, 11, 12),
      amount: Money(-8400, eur),
      splits: [Split(amount: Money(-8400, eur))],
      payee: 'Billets du concert',
      isExpectedBack: true,
    ),
  ], testChange(on: Day(2026, 11, 12)));
  await comesBack(
    store,
    accountId: current,
    payee: 'Ciné+',
    price: Money(1599, eur),
    first: Day(2026, 11, 10),
  );
}

/// The same weeks, with enough money, savings, and an insurance that is paid
/// once a year.
Future<void> fillYearly(Store store) async {
  await fillAhead(store);
  final eur = Currency.of('EUR');
  final current = (await store.accounts.watch().first).single.id!;
  await store.accounts.save(
    Account(
      name: 'Livret',
      type: AccountType.savings,
      country: 'FR',
      opening: Money(50000, eur),
      isOnBudget: false,
      openingDay: Day(2026, 10, 19),
    ),
    testChange(),
  );
  await comesBack(
    store,
    accountId: current,
    payee: 'Assurance auto',
    kind: SeriesKind.bill,
    price: Money(48000, eur),
    first: Day(2027, 4, 15),
    recurrence: const Yearly(month: 4, day: 15),
  );
}

/// One bill, whose day was the day before yesterday.
Future<void> fillLate(Store store) async {
  await fillOwner(store);
  final eur = Currency.of('EUR');
  final current = await store.accounts.save(
    Account(
      name: 'Compte courant',
      type: AccountType.current,
      country: 'FR',
      opening: Money(100000, eur),
      openingDay: Day(2026, 1, 1),
    ),
    testChange(),
  );
  await comesBack(
    store,
    accountId: current,
    payee: 'Énergie du Port',
    kind: SeriesKind.bill,
    price: Money(8500, eur),
    first: testDay.addDays(-2),
  );
}

/// Subscriptions that the user ended: one that stopped, one that came back
/// after a month, one that never stopped, and one that nobody can tell yet.
Future<void> fillSavings(Store store) async {
  await fillAhead(store);
  final eur = Currency.of('EUR');
  final current = (await store.accounts.watch().first).single.id!;
  for (final (payee, minor, first, endedOn, charges) in [
    ('Musique en ligne', 1099, Day(2026, 10, 22), Day(2026, 10, 30), [22]),
    ('Revue Lune', 1290, Day(2026, 10, 20), Day(2026, 10, 25), [20]),
    ('Club Azur', 2500, Day(2026, 10, 21), Day(2026, 11, 10), [21]),
    ('Presse du soir', 990, Day(2026, 11, 24), Day(2026, 12, 15), <int>[]),
  ]) {
    await store.entries.save([
      for (final day in [
        for (final one in charges) Day(2026, 10, one),
        if (payee == 'Revue Lune') Day(2026, 12, 20),
        if (payee == 'Club Azur') Day(2026, 11, 21),
        if (payee == 'Presse du soir') Day(2026, 11, 24),
      ])
        Payment(
          accountId: current,
          day: day,
          amount: Money(-minor, eur),
          splits: [Split(amount: Money(-minor, eur))],
          payee: payee,
        ),
    ], testChange());
    final id = await comesBack(
      store,
      accountId: current,
      payee: payee,
      price: Money(minor, eur),
      first: first,
    );
    await store.series.end(id, endedOn, testChange());
  }
}

/// The same things to do, after the user said "not now" to three prices in a
/// row.
Future<void> fillPaused(Store store) async {
  await fillSuggestions(store);
  final eur = Currency.of('EUR');
  for (final one in ['a', 'b', 'c']) {
    await store.suggestions.answer(
      Candidate(
        kind: .price,
        target: one,
        pocket: eur,
        impact: Money(1200, eur),
      ),
      .dismissed,
      testChange(),
    );
  }
}

/// The same life with a card for restaurants: 25,00 € a day, neither on Sundays
/// nor on public holidays, 150,00 € on it. The current account pays the rest,
/// unless [beyond] says to stop. [spent] was paid with it today, and [closed]
/// are other days it does not work.
Future<void> fillMealCard(
  Store store, {
  BeyondLimit beyond = BeyondLimit.rest,
  int spent = 1500,
  int held = 15000,
  Set<int> closed = const {DateTime.sunday},
}) async {
  await fillLedger(store);
  final eur = Currency.of('EUR');
  final accounts = await store.accounts.watch().first;
  final current = accounts.firstWhere((one) => one.name == 'Compte courant');
  final card = await store.accounts.save(
    Account(
      name: 'Carte resto',
      type: AccountType.card,
      country: 'FR',
      opening: Money(held, eur),
      openingDay: Day(2026, 12, 1),
      isOnBudget: false,
      limits: AccountLimits(
        beyond: beyond,
        dayMostMinor: 2500,
        closedWeekdays: closed,
        holidaysOf: 'FR',
        restAccountId: beyond == BeyondLimit.rest ? current.id : null,
      ),
    ),
    testChange(),
  );
  if (spent == 0) return;
  await store.entries.save([
    Payment(
      accountId: card,
      day: testDay,
      amount: Money(-spent, eur),
      splits: [Split(amount: Money(-spent, eur))],
      payee: 'Boulangerie',
    ),
  ], testChange(later: const Duration(minutes: -2)));
}

/// A usual week, with two payments to a power company, and its bill that was
/// written down today only (`OBL-001`).
Future<void> fillLateBill(Store store) async {
  await fillLedger(store);
  final eur = Currency.of('EUR');
  final current = (await store.accounts.watch().first)
      .firstWhere((one) => one.name == 'Compte courant')
      .id!;
  Payment pay(int ago, int minor, String payee) => Payment(
    accountId: current,
    day: testDay.addDays(-ago),
    amount: Money(-minor, eur),
    splits: [Split(amount: Money(-minor, eur))],
    payee: payee,
  );
  await store.entries.save([
    for (var at = 0; at < 24; at++) pay(3 + at * 2, 900 + at * 10, 'Marché'),
    pay(11, 6200, 'Volta'),
    pay(41, 6200, 'Volta'),
  ], testChange());
  await comesBack(
    store,
    accountId: current,
    price: Money(6200, eur),
    first: testDay.addDays(20),
    kind: SeriesKind.bill,
    payee: 'Volta',
  );
}

/// Money that only works at Amazon: 40,00 € until 30 June, and 12,00 € whose
/// day passed a week ago (`LED-015`).
Future<void> fillGiftCard(Store store, {String name = 'Amazon'}) async {
  await fillLedger(store);
  final eur = Currency.of('EUR');
  final id = await store.accounts.save(
    Account(
      name: name,
      type: AccountType.wallet,
      country: 'FR',
      opening: Money(4000, eur),
      openingDay: Day(2026, 12, 1),
      isOnBudget: false,
      limits: const AccountLimits(beyond: BeyondLimit.stop, onlyAt: 'Amazon'),
      openingExpiresOn: Day(2027, 6, 30),
    ),
    testChange(),
  );
  await store.entries.save([
    Payment(
      accountId: id,
      day: Day(2026, 12, 2),
      amount: Money(1200, eur),
      splits: [Split(amount: Money(1200, eur))],
      payee: 'Club Employeur',
      expiresOn: Day(2026, 12, 15),
    ),
  ], testChange(later: const Duration(minutes: -2)));
}

/// A meal card whose money works until the end of February of the year after:
/// 60,00 € of last year, whose day has passed, and 90,00 € of this one. With
/// [isDated] false the 60,00 € were there before the rule.
Future<void> fillPassed(Store store, {bool isDated = true}) async {
  await fillLedger(store);
  final eur = Currency.of('EUR');
  final id = await store.accounts.save(
    Account(
      name: 'Carte resto',
      type: AccountType.card,
      country: 'FR',
      opening: Money(6000, eur),
      openingDay: Day(2025, 12, 10),
      isOnBudget: false,
      limits: const AccountLimits(
        beyond: BeyondLimit.stop,
        expiry: ExpiresEachYear(month: 2, day: 31, yearsAfter: 1),
      ),
      openingExpiresOn: isDated ? Day(2026, 2, 28) : null,
    ),
    testChange(),
  );
  await store.entries.save([
    Payment(
      accountId: id,
      day: Day(2026, 12, 2),
      amount: Money(9000, eur),
      splits: [Split(amount: Money(9000, eur))],
      payee: 'Club Employeur',
      expiresOn: Day(2027, 2, 28),
    ),
  ], testChange(later: const Duration(minutes: -2)));
}

/// The same card once it was answered: 40,00 € of the 60,00 € were kept and the
/// rest was taken off, then an older purchase was typed. With [until] in the
/// past, it is asked again.
Future<void> fillKept(Store store, {Day? until}) async {
  await fillPassed(store);
  final eur = Currency.of('EUR');
  final card = (await store.accounts.watch().first)
      .firstWhere((one) => one.name == 'Carte resto')
      .id!;
  await store.expiries.answer(
    card,
    Day(2026, 2, 28),
    kept: Money(4000, eur),
    until: until ?? Day(2027, 2, 28),
    note: 'Argent non utilisé à temps',
    change: testChange(on: until?.addDays(-90)),
  );
  if (until != null) return;
  await store.entries.save([
    Payment(
      accountId: card,
      day: Day(2026, 1, 15),
      amount: Money(-1000, eur),
      splits: [Split(amount: Money(-1000, eur))],
      payee: 'Boulangerie',
    ),
    Payment(
      accountId: card,
      day: Day(2026, 12, 20),
      amount: Money(700, eur),
      splits: [Split(amount: Money(700, eur))],
      payee: 'Club Employeur',
    ),
  ], testChange(later: const Duration(minutes: 1)));
}

/// 40,00 € that were kept once, and whose new day has passed too.
Future<void> fillKeptOnce(Store store) =>
    fillKept(store, until: Day(2026, 11, 30));

Future<void> fillMealCardStopped(Store store) =>
    fillMealCard(store, beyond: BeyondLimit.stop);

/// A purchase of 32,00 € with that card, of which the current account paid
/// 22,00 €.
Future<void> fillCovered(Store store, {Day? day}) async {
  await fillMealCard(store);
  final eur = Currency.of('EUR');
  final ids = {
    for (final one in await store.accounts.watch().first) one.name: one.id!,
  };
  await store.entries.save([
    Payment(
      accountId: ids['Carte resto']!,
      day: day ?? testDay,
      amount: Money(-3200, eur),
      splits: [Split(amount: Money(-3200, eur))],
      payee: 'Chez Zoubida',
      cover: (accountId: ids['Compte courant']!, amount: Money(2200, eur)),
    ),
  ], testChange(later: const Duration(minutes: -1)));
}

/// Amounts that wait for an answer (`OBL-009`): a salary and a bill that count
/// until then, and one of which nothing is counted.
Future<void> fillToCheck(
  Store store, {
  AccountType type = AccountType.current,
}) async {
  await fillOwner(store);
  final eur = Currency.of('EUR');
  final bank = await store.accounts.save(
    Account(
      name: 'Banque',
      type: type,
      country: 'FR',
      opening: Money(60000, eur),
      openingDay: Day(2025, 1, 1),
    ),
    testChange(),
  );
  for (final (:kind, :payee, :day, :price, :careful, :isCounted) in [
    (
      kind: SeriesKind.income,
      payee: 'Employeur',
      day: 21,
      price: 240000,
      careful: 210000,
      isCounted: true,
    ),
    (
      kind: SeriesKind.bill,
      payee: 'Énergie',
      day: 22,
      price: 12000,
      careful: 16000,
      isCounted: true,
    ),
    (
      kind: SeriesKind.bill,
      payee: 'Eau',
      day: 20,
      price: 4500,
      careful: null,
      isCounted: false,
    ),
  ]) {
    await store.series.create(
      (
        kind: kind,
        name: null,
        categoryId: null,
        isAutopay: kind == SeriesKind.bill,
        noticeDays: null,
        commitmentEndsOn: null,
        plannedEndOn: null,
        isReminderOn: true,
        leadDays: 3,
        isCountedOn: true,
        isEstimateCounted: isCounted,
        isUseAsked: true,
      ),
      (
        first: Day(2026, 12, day),
        recurrence: Monthly(day: day),
        price: Money(price, eur),
        accountId: bank,
        toAccountId: null,
        payee: payee,
        isAmountVariable: true,
        careful: careful == null ? null : Money(careful, eur),
        isChargeUnknown: false,
        trial: null,
      ),
      // What was due before nobody asks.
      testChange(on: Day(2026, 12, 1)),
    );
  }
}

/// The same, with money of another name that may be the salary.
Future<void> fillMaybeIt(Store store) async {
  await fillToCheck(store);
  final bank = (await store.accounts.watch().first).single.id!;
  await store.entries.save([
    Payment(
      accountId: bank,
      day: Day(2026, 12, 21),
      amount: Money(231500, Currency.of('EUR')),
      splits: [Split(amount: Money(231500, Currency.of('EUR')))],
      payee: 'Virement reçu',
    ),
  ], testChange());
}

/// A salary whose last amounts are not the one that is counted on
/// (`SUG-014`).
Future<void> fillUsual(Store store) async {
  await fillOwner(store);
  final eur = Currency.of('EUR');
  final bank = await store.accounts.save(
    Account(
      name: 'Banque',
      type: AccountType.current,
      country: 'FR',
      opening: Money(60000, eur),
      openingDay: Day(2025, 1, 1),
    ),
    testChange(),
  );
  await store.series.create(
    (
      kind: SeriesKind.income,
      name: null,
      categoryId: null,
      isAutopay: false,
      noticeDays: null,
      commitmentEndsOn: null,
      plannedEndOn: null,
      isReminderOn: true,
      leadDays: 3,
      isCountedOn: true,
      isEstimateCounted: true,
      isUseAsked: true,
    ),
    (
      first: Day(2026, 9, 21),
      recurrence: const Monthly(day: 21),
      price: Money(240000, eur),
      accountId: bank,
      toAccountId: null,
      payee: 'Bureau',
      isAmountVariable: true,
      careful: null,
      isChargeUnknown: false,
      trial: null,
    ),
    testChange(on: Day(2026, 9, 1)),
  );
  for (final (month, minor) in [
    (9, 230000),
    (10, 230500),
    (11, 229000),
    (12, 231000),
  ]) {
    await store.entries.save([
      Payment(
        accountId: bank,
        day: Day(2026, month, 21),
        amount: Money(minor, eur),
        splits: [Split(amount: Money(minor, eur))],
        payee: 'Bureau',
      ),
    ], testChange());
  }
}

/// 600,00, and a salary due today that is not always the same.
Future<void> fillUnsure(Store store) async {
  await fillOwner(store);
  final account = await store.accounts.save(
    Account(
      name: 'Courant',
      type: AccountType.current,
      country: 'FR',
      opening: Money(60000, Currency.of('EUR')),
      openingDay: testDay,
    ),
    testChange(),
  );
  await store.series.create(
    (
      kind: SeriesKind.income,
      name: 'Salaire',
      categoryId: null,
      isAutopay: false,
      noticeDays: null,
      commitmentEndsOn: null,
      plannedEndOn: null,
      isReminderOn: false,
      leadDays: 3,
      isCountedOn: true,
      isEstimateCounted: true,
      isUseAsked: true,
    ),
    (
      first: testDay,
      recurrence: const Monthly(day: 22),
      price: Money(240000, Currency.of('EUR')),
      accountId: account,
      toAccountId: null,
      payee: 'Employeur',
      isAmountVariable: true,
      careful: Money(210000, Currency.of('EUR')),
      isChargeUnknown: false,
      trial: null,
    ),
    testChange(),
  );
}

/// A purchase of 18,00 € at the shop of the example of a receipt, the day
/// before.
Future<void> fillReceiptPaid(Store store, {int minor = 1800}) async {
  await fillMealCard(store);
  final bank = (await store.accounts.watch().first).firstWhere(
    (one) => one.name == 'Compte courant',
  );
  final amount = Money(-minor, Currency.of('EUR'));
  await store.entries.save([
    Payment(
      accountId: bank.id!,
      day: Day(2026, 12, 21),
      amount: amount,
      splits: [Split(amount: amount)],
      payee: 'Chez Lea',
    ),
  ], testChange(later: const Duration(minutes: -3)));
}

/// The same life with a bank that is free only if its card pays once a month
/// (`LED-018`): nobody knows yet how Monoprix was paid, and the train was not
/// paid by card. With [isDone], the market was. The card for restaurants is
/// there too.
Future<void> fillCards(
  Store store, {
  bool isDone = false,
  MonthlyUse use = MonthlyUse.purchase,
}) async {
  await fillMealCard(store, spent: 0);
  final eur = Currency.of('EUR');
  final bank = await store.accounts.save(
    Account(
      name: 'Banque en ligne',
      type: AccountType.current,
      country: 'FR',
      opening: Money(80000, eur),
      openingDay: Day(2026, 12, 1),
      monthlyUse: use,
      monthlyFee: Money(900, eur),
    ),
    testChange(),
  );
  Payment pay(int ago, int minor, String payee, {bool? isByCard}) => Payment(
    accountId: bank,
    day: testDay.addDays(-ago),
    amount: Money(-minor, eur),
    splits: [Split(amount: Money(-minor, eur))],
    payee: payee,
    isByCard: isByCard,
  );
  await store.entries.save([
    pay(4, 2450, 'Monoprix'),
    pay(16, 8640, 'Train', isByCard: false),
    if (isDone) pay(2, 1230, 'Marché', isByCard: true),
  ], testChange(later: const Duration(minutes: -2)));
}

/// The same life, with two entries to come back to (`LED-017`): a purchase and
/// a transfer.
Future<void> fillToReview(Store store) async {
  await fillLedger(store);
  final all = await store.entries.watchLatest(limit: 99).first;
  for (final one in [
    all.whereType<Payment>().first,
    all.whereType<Transfer>().first,
  ]) {
    await store.entries.mark(one.id!, testChange(), isToReview: true);
  }
}

/// Accounts written down in November, two months after which some moved
/// (`LED-022`): one that the bank confirmed, one whose statement agrees no
/// more, one below zero, and savings that stayed as they were.
Future<void> fillChecks(Store store) async {
  await fillOwner(store);
  final eur = Currency.of('EUR');
  final written = Change(
    at: DateTime.utc(2026, 11, 2, 9),
    today: Day(2026, 11, 2),
    newId: testChange().newId,
  );
  final ids = <String, String>{};
  for (final (name, type, minor) in [
    ('Banque', AccountType.current, 184230),
    ('Poche', AccountType.cash, 6000),
    ('Carte du midi', AccountType.card, 9000),
    ('En ligne', AccountType.current, 25000),
    ('Maison', AccountType.current, 40000),
    ('Tirelire', AccountType.cash, 500),
    ('Livret', AccountType.savings, 520000),
  ]) {
    ids[name] = await store.accounts.save(
      Account(
        name: name,
        type: type,
        country: 'FR',
        opening: Money(minor, eur),
        openingDay: Day(2026, 11, 1),
      ),
      written,
    );
  }
  Future<void> pay(String account, int minor, Day day) => store.entries.save([
    Payment(
      accountId: ids[account]!,
      day: day,
      amount: Money(minor, eur),
      splits: [Split(amount: Money(minor, eur))],
    ),
  ], testChange());
  for (final (account, minor) in [
    ('Banque', -3215),
    ('Banque', -8640),
    ('Poche', -250),
    ('Carte du midi', -1150),
    ('En ligne', -1999),
    ('Maison', -4500),
    ('Tirelire', -700),
  ]) {
    await pay(account, minor, Day(2026, 12, 18));
  }
  for (final (account, minor) in [('En ligne', 23001), ('Maison', 35500)]) {
    await store.accounts.reconcile(
      ids[account]!,
      day: Day(2026, 12, 20),
      stated: Money(minor, eur),
      change: testChange(),
    );
  }
  // What the statement of one confirmed is not there any more.
  final gone =
      (await store.entries.readAll(
        from: Day(2026, 12, 1),
        to: testDay,
      )).firstWhere(
        (entry) => entry.moves.any((m) => m.accountId == ids['Maison']),
      );
  await store.entries.delete(gone.id!, testChange(), evenReconciled: true);
}

/// Two bills over two years: one that varies, and one whose price changed
/// again and again (`OBL-010`). Two payments were there before the first was
/// followed.
Future<void> fillPrices(Store store) async {
  await fillOwner(store);
  final eur = Currency.of('EUR');
  final change = testChange(on: Day(2025, 1, 1));
  final bank = await store.accounts.save(
    Account(
      name: 'Banque',
      type: AccountType.current,
      country: 'FR',
      opening: Money(1000000, eur),
      openingDay: Day(2024, 1, 1),
    ),
    change,
  );
  final home = (await store.categories.watch().first)
      .firstWhere((category) => category.nameKey == 'housing.energy')
      .id!;
  // Small steps: one that is too large is another purchase at the shop.
  final often = [for (var i = 0; i < 18; i++) 1999 + i ~/ 2 * 40];
  for (final (payee, day, prices, isVaried) in [
    (
      'Énergie',
      12,
      [for (var i = 0; i < 24; i++) 7200 + (i * 37 % 11) * 510],
      true,
    ),
    ('Fibre', 15, often, false),
  ]) {
    final first = const Month(2026, 12).plus(1 - prices.length);
    Payment paid(int i) => Payment(
      accountId: bank,
      day: Day(first.plus(i).year, first.plus(i).month, day),
      amount: Money(-prices[i], eur),
      splits: [Split(amount: Money(-prices[i], eur), categoryId: home)],
      payee: payee,
    );
    final before = isVaried ? 2 : 0;
    await store.entries.save([
      for (var i = 0; i < before; i++) paid(i),
    ], change);
    await comesBack(
      store,
      accountId: bank,
      price: Money(prices[before], eur),
      first: paid(before).day,
      kind: SeriesKind.bill,
      payee: payee,
      categoryId: home,
      isAmountVariable: isVaried,
    );
    await store.entries.save([
      for (var i = before; i < prices.length; i++) paid(i),
    ], testChange());
  }
}
