import 'dart:math';

import 'package:engines/engines.dart' hide Series;
import 'package:store/store.dart';
import 'package:store/testing.dart';

import 'pocket_phone.dart';
import 'wall.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final Currency usd = Currency.of('USD');
final Currency gbp = Currency.of('GBP');

/// An entry as this person would tell it. Nothing of the app is asked.
final class Written {
  new({
    required this.id,
    required this.day,
    required this.account,
    required this.minor,
    required this.payee,
    this.category,
    this.original,
    this.into,
    this.arrived = 0,
    this.arrivesOn,
    this.repays,
    this.covered = 0,
  });

  final String id;
  Day day;
  final String account;

  /// In the currency of the account, below zero when it left. Null while only
  /// the [original] is known.
  int? minor;
  final String payee;
  final String? category;
  final ({Currency currency, int minor})? original;

  /// The account it went to, and what arrived there.
  final String? into;
  final int arrived;

  /// Null when it is there the same day.
  final Day? arrivesOn;

  /// The purchase it gives money back for.
  final String? repays;

  /// What the bank account paid of it, when the card for meals does not pay
  /// it all.
  final int covered;

  bool isInBank = false;
}

/// Something that comes back, and what paid each of its dates.
final class Habit {
  new({
    required this.id,
    required this.payee,
    required this.account,
    required this.minor,
    required this.every,
    required this.first,
    required this.isByHand,
    this.currency,
    this.category,
    this.isVariable = false,
    this.into,
    this.worst,
  });

  final String id;
  final String payee;
  final String account;
  int minor;

  /// The least of an income, or the most of a bill, when the phone was told.
  final int? worst;

  /// What is kept in mind before it is known.
  int get counted => min(said, worst ?? said);

  /// What the phone was told that it costs.
  late int said = minor;

  /// How many months from one date to the next.
  final int every;
  final Day first;
  final bool isByHand;

  /// Null for the one of the account.
  final Currency? currency;
  final String? category;
  final bool isVariable;
  final String? into;
  Day? endsOn;

  /// By date: the entry that paid it.
  final Map<Day, String> paid = {};

  /// Its dates, until the day [last].
  List<Day> until(Day last) => [
    for (var month = first.month - 1; month < 60; month += every)
      if (Day(first.year + month ~/ 12, month % 12 + 1, first.day)
          case final day when day <= last && day <= (endsOn ?? day))
        day,
  ];
}

/// One invented person between Lille and Tunis, day after day
/// (docs/spec/06-architecture.md §10.2). The [seed] moves the dates, the
/// amounts and the order. The same person always tells the same story.
final class Household {
  new(this.store, {required this.seed, Day? openedOn})
    : _openedOn = openedOn ?? start,
      _chance = Random(seed);

  static final Day start = Day(2026, 1, 5);

  /// What groceries may cost each month, and since when.
  static const limit = 42000;
  static final Day limitedFrom = Day(2026, 1, 1);
  static const days = 400;

  /// What the card for meals pays in a day, and the last day of what it held
  /// at the start.
  static const _mealsMost = 2500;
  static final _mealsEnd = Day(2026, 2, 28);

  /// Those of France, read on a calendar.
  static final Set<Day> _holidays = {
    for (final (month, day) in [
      (4, 6), (5, 1), (5, 8), (5, 14), (5, 25), (7, 14), (8, 15), //
      (11, 1), (11, 11), (12, 25),
    ])
      Day(2026, month, day),
    Day(2027, 1, 1),
  };

  final Store store;
  final int seed;

  /// Since when the balances are known.
  final Day _openedOn;
  final Random _chance;
  final Wall wall = Wall();
  final PocketPhone phone = PocketPhone();
  late final ReminderRepository reminders = remindersAt(store, wall);

  Day today = start;
  late DateTime now;
  int _ids = 0;

  late final String bank;
  late final String savings;
  late final String purse;
  late final String tunis;
  late final String dinars;
  late final String meals;
  late final Map<String, String> categories;

  /// What each account held on the first day.
  late final Map<String, int> openings;

  /// What is never to be spent, by currency.
  final Map<String, int> reserves = {};
  Map<String, Currency> get currencies => {
    bank: eur,
    savings: eur,
    purse: eur,
    tunis: tnd,
    dinars: tnd,
    meals: eur,
  };

  final List<Written> written = [];
  final List<Habit> habits = [];

  /// The rates that the phone has, by currency: what one euro is worth, in ten
  /// thousandths.
  final Map<String, Map<Day, int>> _held = {};
  final Map<String, Map<Day, int>> _published = {};

  String? _loan;

  /// Where this person is in the story.
  int get _at => today.daysSince(start);
  bool get isOffline => _at >= 100 && _at < 107;
  bool get isInTunis => _at >= 195 && _at < 210 || _at >= 350 && _at < 356;

  int _between(int least, int most) =>
      least + _chance.nextInt(most - least + 1);
  bool _once(int inHundred) => _chance.nextInt(100) < inHundred;
  T _oneOf<T>(List<T> all) => all[_chance.nextInt(all.length)];

  Change get change => Change(
    at: now.toUtc(),
    today: today,
    newId: () => '00000000-0000-7000-8000-${'${++_ids}'.padLeft(12, '0')}',
  );

  void _goTo(int hour, [int minute = 0]) {
    now = wall.at((day: today, minute: hour * 60 + minute));
    phone.ringUntil(now);
  }

  /// The day a month at the soonest from the start that has this [day] in it.
  Day _next(int day) =>
      [for (var i = 0; i < 31; i++) start.addDays(i)]
          .firstWhere((one) => one.day == day);

  Future<void> moveIn() async {
    now = wall.at((day: today, minute: 8 * 60));
    _publish();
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
    categories = {
      for (final one in await store.categories.all()) ?one.nameKey: one.id!,
    };
    Future<String> open(
      String name,
      AccountType type,
      int minor,
      Currency currency,
      String country,
      Convertibility convertibility,
    ) => store.accounts.save(
      Account(
        name: name,
        type: type,
        country: country,
        convertibility: convertibility,
        opening: Money(minor, currency),
        openingDay: _openedOn,
        isOnBudget: type != AccountType.savings,
      ),
      change,
    );
    bank = await open(
      'Compte courant',
      .current,
      185000,
      eur,
      'FR',
      .convertible,
    );
    savings = await open('Livret', .savings, 320000, eur, 'FR', .convertible);
    purse = await open('Porte-monnaie', .cash, 8500, eur, 'FR', .convertible);
    tunis = await open(
      'Compte à Tunis',
      .current,
      2400000,
      tnd,
      'TN',
      .localOnly,
    );
    dinars = await open('Espèces', .cash, 150000, tnd, 'TN', .localOnly);
    meals = await store.accounts.save(
      Account(
        name: 'Titres-repas',
        type: .card,
        country: 'FR',
        opening: Money(40000, eur),
        openingDay: _openedOn,
        isOnBudget: false,
        limits: AccountLimits(
          beyond: .rest,
          restAccountId: bank,
          dayMostMinor: _mealsMost,
          closedWeekdays: const {DateTime.sunday},
          holidaysOf: 'FR',
          expiry: const ExpiresEachYear(month: 2, day: 28, yearsAfter: 1),
        ),
        openingExpiresOn: _mealsEnd,
      ),
      change,
    );
    openings = {
      meals: 40000,
      bank: 185000,
      savings: 320000,
      purse: 8500,
      tunis: 2400000,
      dinars: 150000,
    };
    await _settleIn();
    await reminders.choose((
      rules: const ReminderRules(off: {.accounts}),
      showsAmounts: true,
    ), now: now);
    await store.budgets.save(
      (
        categoryId: categories['food.groceries']!,
        currency: eur,
        span: LimitSpan.period,
      ),
      amount: Money(limit, eur),
      from: limitedFrom,
      carry: .carryBoth,
      change: change,
    );
  }

  Future<void> _settleIn() async {
    habits.addAll([
      await _follow(
        'Agence du Port',
        .bill,
        78000,
        _next(3),
        category: 'housing.rent',
        isByHand: true,
      ),
      await _follow('Mobile du Nord', .subscription, 1599, _next(8)),
      await _follow('Fibre Vauban', .subscription, 2999, _next(12)),
      await _follow(
        'Énergie des Flandres',
        .bill,
        6400,
        _next(17),
        every: 2,
        isVariable: true,
        worst: 7200,
      ),
      await _follow('Tramway', .bill, 6150, _next(1)),
      await _follow(
        'Assurance Beffroi',
        .bill,
        18600,
        Day(2026, 3, 20),
        every: 12,
      ),
      await _follow(
        'Salle Vauban',
        .subscription,
        2990,
        _next(6),
        noticeDays: 30,
      ),
      await _follow('Musique Zénith', .subscription, 1099, _next(22)),
      await _follow(
        'Serveur Lune',
        .subscription,
        1000,
        _next(9),
        currency: usd,
      ),
      await _follow('Nuage Lune', .subscription, 299, _next(25), currency: usd),
      await _follow(
        'Lumière de Tunis',
        .bill,
        62400,
        _next(14),
        every: 2,
        account: tunis,
        isByHand: true,
      ),
      await _follow(
        'Atelier Escaut',
        .income,
        235000,
        _next(28),
        category: 'income.salary',
        isVariable: true,
        worst: 205000,
      ),
      await _follow('', .transfer, 15000, _next(2), into: savings),
      // A small income, that hides none of the bills after it.
      await _follow('Remise Mobile', .income, 1000, _next(23)),
    ]);
  }

  Future<Habit> _follow(
    String payee,
    SeriesKind kind,
    int minor,
    Day first, {
    int every = 1,
    String? account,
    Currency? currency,
    String? category,
    String? into,
    bool isByHand = false,
    bool isVariable = false,
    int? noticeDays,
    int? worst,
    Trial? trial,
  }) async {
    final from = account ?? bank;
    final (:id, undo: _) = await store.series.create(
      (
        kind: kind,
        name: null,
        categoryId: categories[category],
        isAutopay: !isByHand,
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
        recurrence: every == 12
            ? Yearly(month: first.month, day: first.day)
            : Monthly(day: first.day, every: every),
        price: Money(minor, currency ?? currencies[from]!),
        accountId: from,
        toAccountId: into,
        payee: into == null ? payee : null,
        isAmountVariable: isVariable,
        careful: worst == null ? null : Money(worst, currencies[from]!),
        isChargeUnknown: false,
        trial: trial,
      ),
      change,
    );
    return Habit(
      id: id,
      payee: payee,
      account: from,
      minor: kind == SeriesKind.income ? minor : -minor,
      every: every,
      first: first,
      isByHand: isByHand,
      currency: currency,
      category: category,
      isVariable: isVariable,
      into: into,
      worst: worst == null || kind == SeriesKind.income ? worst : -worst,
    );
  }

  /// What the banks publish, on the days they work.
  void _publish() {
    for (final (code, first) in [
      ('USD', 11400),
      ('GBP', 8600),
      ('TND', 33900),
    ]) {
      var value = first;
      for (var i = -20; i <= days; i++) {
        final day = start.addDays(i);
        if (day.weekday > 5) continue;
        value += _between(-first ~/ 250, first ~/ 250);
        (_published[code] ??= {})[day] = value;
      }
    }
  }

  /// The phone asks for what it needs, when it has a network.
  Future<void> _refreshRates() async {
    if (isOffline) return;
    final (:currencies, :since) = await store.rates.needed(today);
    final kept = <DatedRate>[];
    for (final currency in currencies) {
      if (currency.code == 'EUR') continue;
      final held = _held[currency.code] ??= {};
      for (final MapEntry(key: day, :value)
          in _published[currency.code]!.entries) {
        if (day < since.addDays(-7) || day > today || held.containsKey(day)) {
          continue;
        }
        held[day] = value;
        kept.add(
          DatedRate(
            day: day,
            rate: FxRate(
              base: eur,
              quote: currency,
              value: Decimal.parse(
                '${value ~/ 10000}.${'${value % 10000}'.padLeft(4, '0')}',
              ),
              day: day,
              provider: currency.code == 'TND'
                  ? FxProvider.bct
                  : FxProvider.ecb,
            ),
          ),
        );
      }
    }
    if (kept.isNotEmpty) await store.rates.keep(kept, change);
  }

  /// What [one] took from its account, or null when nobody knows yet. An
  /// estimate follows the last rate on or before its day.
  int? costOf(Written one) {
    if (one.minor case final minor?) return minor;
    final (:currency, minor: from) = one.original!;
    final days = [
      for (final day in (_held[currency.code] ?? const {}).keys)
        if (day <= one.day) day,
    ]..sort();
    if (days.isEmpty) return null;
    final rate = _held[currency.code]![days.last]!;
    // A dinar has a thousand parts, a euro a hundred.
    final into =
        BigInt.from(rate) * BigInt.from(currency.code == 'TND' ? 10 : 1);
    final top = BigInt.from(from.abs()) * BigInt.from(10000);
    final (whole, rest) = (top ~/ into, top.remainder(into) * BigInt.two);
    final isUp = rest > into || rest == into && whole.isOdd;
    return (whole.toInt() + (isUp ? 1 : 0)) * from.sign;
  }

  Map<String, int> balances() {
    final sums = {...openings};
    for (final one in written) {
      if (one.day > today) continue;
      sums[one.account] = sums[one.account]! + (costOf(one) ?? 0);
      if (one.into case final into? when (one.arrivesOn ?? one.day) <= today) {
        sums[into] = sums[into]! + one.arrived;
      }
      sums[one.account] = sums[one.account]! + one.covered;
      sums[bank] = sums[bank]! - one.covered;
    }
    return sums;
  }

  /// What is still to come and to leave in the money of [accounts], in the days
  /// until [last], as this person would count it: as a rule, and at its worst.
  List<({Day day, int minor, int counted, bool isIncome, bool isMove})> planned(
    Set<String> accounts,
    Day last,
  ) {
    int costNow(Habit one) {
      final paid = [
        for (final entry in written)
          if (one.paid.containsValue(entry.id)) entry,
      ]..sort((a, b) => a.day.compareTo(b.day));
      return paid.isEmpty || costOf(paid.last) == null
          ? costOf(
                  Written(
                    id: '',
                    day: today,
                    account: one.account,
                    minor: null,
                    payee: '',
                    original: (currency: one.currency!, minor: one.said),
                  ),
                ) ??
                0
          : costOf(paid.last)!;
    }

    return [
      for (final one in habits)
        if (accounts.contains(one.account))
          for (final day in one.until(last))
            if (!one.paid.containsKey(day))
              (
                day: day,
                minor: one.currency == null ? one.said : costNow(one),
                counted: one.currency == null ? one.counted : costNow(one),
                isIncome: one.said > 0,
                isMove: false,
              ),
      if (_trialFirst case final first?)
        if (accounts.contains(bank))
          for (var month = first.month - 1; month < 24; month++)
            if (Day(first.year + month ~/ 12, month % 12 + 1, first.day)
                case final day when day <= last && first.addDays(30) < day)
              (
                day: day,
                minor: -999,
                counted: -999,
                isIncome: false,
                isMove: false,
              ),
      for (final one in written) ...[
        if (one.day > today && one.day <= last)
          if (accounts.contains(one.account))
            (
              day: one.day,
              minor: costOf(one)!,
              counted: costOf(one)!,
              isIncome: one.minor! > 0,
              isMove: false,
            ),
        if (one.arrivesOn case final day? when day > today)
          if (accounts.contains(one.into))
            (
              day: day,
              minor: one.arrived,
              counted: one.arrived,
              isIncome: false,
              isMove: true,
            ),
      ],
    ];
  }

  /// What went today out of the money of [accounts] that nobody had planned.
  int spentToday(Set<String> accounts) {
    final planned = {for (final one in habits) ...one.paid.values};
    var sum = 0;
    for (final one in written) {
      if (one.day != today || one.into != null) continue;
      if (planned.contains(one.id)) continue;
      if (accounts.contains(one.account)) sum -= min(0, costOf(one) ?? 0);
      if (accounts.contains(bank)) sum += one.covered;
    }
    return sum;
  }

  /// What the card for meals still pays today.
  int mealsLeft() {
    if (today.weekday == DateTime.sunday || _holidays.contains(today)) return 0;
    final spent = [
      for (final one in written)
        if (one.account == meals && one.day == today && one.minor! < 0)
          one.minor! + one.covered,
    ].fold(0, (sum, minor) => sum - minor);
    return max(0, min(_mealsMost - spent, balances()[meals]!));
  }

  /// A meal: the card pays what it can, the bank account the rest.
  Future<void> _eat() async {
    final price = _between(700, 3400);
    final limits = await store.accounts.limitsOn(meals, today);
    final (:share, :rest, reason: _) = limits!.shareOf(
      Money(price, eur),
      today,
    );
    final own = min(price, mealsLeft());
    if (share.minor != own || rest.minor != price - own) {
      throw StateError('seed $seed, $today: the card pays $share, not $own');
    }
    if (own == 0) {
      await _pay(bank, -price, payee: 'Cantine du port');
      return;
    }
    final amount = Money(-price, eur);
    final [id] = await store.entries.save([
      Payment(
        accountId: meals,
        day: today,
        amount: amount,
        splits: [Split(amount: amount)],
        payee: 'Cantine du port',
        cover: rest.isZero ? null : (accountId: bank, amount: rest),
      ),
    ], change);
    written.add(
      Written(
        id: id,
        day: today,
        account: meals,
        minor: -price,
        payee: 'Cantine du port',
        covered: price - own,
      ),
    );
  }

  /// What the employer puts on the card, until the end of February of the year
  /// after.
  Future<void> _fillCard() async {
    final amount = Money(18000, eur);
    final [id] = await store.entries.save([
      Payment(
        accountId: meals,
        day: today,
        amount: amount,
        splits: [Split(amount: amount)],
        payee: 'Titres',
        expiresOn: Day(today.year + 1, 2, 28),
      ),
    ], change);
    written.add(
      Written(
        id: id,
        day: today,
        account: meals,
        minor: 18000,
        payee: 'Titres',
      ),
    );
  }

  /// Some of the money of the card has passed its last day: half of it could
  /// still be used, the rest is gone.
  Future<void> _answerThePassed() async {
    final used = [
      for (final one in written)
        if (one.account == meals && one.day <= _mealsEnd && one.minor! < 0)
          one.minor! + one.covered,
    ].fold(0, (sum, minor) => sum - minor);
    final passed = max(0, openings[meals]! - used);
    final asked = [
      for (final one in await store.accounts.limitedOn(today))
        for (final (:on, :left, keptBefore: _) in one.askedOn(today))
          (on, left.minor),
    ];
    if ('$asked' != '${[if (passed > 0) (_mealsEnd, passed)]}') {
      throw StateError('seed $seed: asked of $asked, and $passed has passed');
    }
    if (passed == 0) return;
    final kept = passed ~/ 2;
    final before = {for (final one in await store.entries.readAll()) one.id};
    await store.expiries.answer(
      meals,
      _mealsEnd,
      note: 'Expiré',
      kept: Money(kept, eur),
      until: kept == 0 ? null : Day(2027, 2, 28),
      change: change,
    );
    final gone = (await store.entries.readAll()).singleWhere(
      (one) => !before.contains(one.id),
    );
    written.add(
      Written(
        id: gone.id!,
        day: _mealsEnd.addDays(1),
        account: meals,
        minor: kept - passed,
        payee: '',
      ),
    );
  }

  Future<Written> _pay(
    String account,
    int minor, {
    required String payee,
    String? category,
    Day? day,
    Currency? currency,
    bool isExpectedBack = false,
  }) async {
    final (of, on) = (currencies[account]!, day ?? today);
    final (:amount, :foreign, rate: _) = currency == null
        ? (amount: Money(minor, of), foreign: null, rate: null)
        : estimate(
            Money(minor, currency),
            of,
            rates: await store.rates.on(on),
            day: on,
          );
    final [id] = await store.entries.save([
      Payment(
        accountId: account,
        day: on,
        amount: amount,
        splits: [Split(amount: amount, categoryId: categories[category])],
        payee: payee,
        foreign: foreign,
        isExpectedBack: isExpectedBack,
      ),
    ], change);
    final one = Written(
      id: id,
      day: on,
      account: account,
      minor: currency == null ? minor : null,
      payee: payee,
      category: category,
      original: currency == null ? null : (currency: currency, minor: minor),
    );
    written.add(one);
    return one;
  }

  Future<Written> _move(
    String from,
    String to,
    int sent, {
    int? received,
    Day? arrivesOn,
  }) async {
    final [id] = await store.entries.save([
      Transfer(
        fromId: from,
        toId: to,
        day: today,
        arrivalDay: arrivesOn,
        sent: Money(sent, currencies[from]!),
        received: Money(received ?? sent, currencies[to]!),
      ),
    ], change);
    final one = Written(
      id: id,
      day: today,
      account: from,
      minor: -sent,
      payee: '',
      into: to,
      arrived: received ?? sent,
      arrivesOn: arrivesOn,
    );
    written.add(one);
    return one;
  }

  /// The day begins: the phone looks by itself, then rings.
  Future<void> begin() async {
    wall.isAway = _at >= 250 && _at < 258;
    now = wall.at((day: today, minute: 6 * 60 + 10));
    phone.ringUntil(now);
    if (_at == 150) phone.restart();
    await _refreshRates();
    phone.take(await reminders.settle(phone.tells, change));
    _goTo(12);
    await _lookAtTheLimit();
  }

  /// The first morning of each month on which the limit would not last until
  /// its end: the phone says so at nine.
  final Map<Day, Day> shortOn = {};

  Future<void> _lookAtTheLimit() async {
    final budget = await store.budgets.watch(on: today, today: today).first;
    if (budget.lines.single.state.pace.state != PaceState.runsOut) return;
    shortOn.putIfAbsent(budget.period.first, () => today);
  }

  /// The evening: what happened today is written down.
  Future<void> live() async {
    _goTo(20, 30);
    await _payHabits();
    await _spend();
    await _tellTheStory();
    if (_once(30)) phone.clearTray();
    _goTo(20, 50);
    await _refreshRates();
    phone.take(await reminders.settle(phone.tells, change));
  }

  void sleep() => today = today.addDays(1);

  Future<void> _payHabits() async {
    for (final one in habits) {
      // The bank is late by a day sometimes, and so is this person.
      final late = one.isByHand ? _between(0, 2) : (_once(20) ? 1 : 0);
      for (final day in one.until(today)) {
        if (one.paid.containsKey(day)) continue;
        // The one that was forgotten.
        final isForgotten =
            one.payee == 'Lumière de Tunis' && one.paid.length == 2;
        if (isForgotten && today.daysSince(day) < 16) continue;
        if (today.daysSince(day) < late) continue;
        await _payDate(one, day);
      }
    }
  }

  Future<void> _payDate(Habit one, Day day) async {
    if (one.into case final into?) {
      one.paid[day] = (await _move(one.account, into, -one.minor)).id;
      return;
    }
    if (one.isByHand) {
      final before = {for (final one in await store.entries.readAll()) one.id};
      await store.series.pay(one.id, day, on: today, change: change);
      final entry = (await store.entries.readAll()).singleWhere(
        (one) => !before.contains(one.id),
      );
      written.add(
        Written(
          id: entry.id!,
          day: today,
          account: one.account,
          minor: one.minor,
          payee: one.payee,
          category: one.category,
        ),
      );
      one.paid[day] = entry.id!;
      return;
    }
    final minor = one.isVariable
        ? one.minor + _between(-one.minor.abs() ~/ 8, one.minor.abs() ~/ 8)
        : one.minor;
    one.paid[day] = (await _pay(
      one.account,
      minor,
      payee: one.payee,
      category: one.category,
      currency: one.currency,
    )).id;
  }

  Future<void> _spend() async {
    if (isInTunis) {
      for (var i = _between(0, 2); i > 0; i--) {
        await _pay(
          dinars,
          -_between(3, 90) * 500,
          payee: _oneOf(['Marché central', 'Café des Nattes', 'Louage']),
          category: _oneOf(['food.groceries', 'food.coffee', null]),
        );
      }
      if (_once(25)) {
        await _pay(
          bank,
          -_between(20, 200) * 1000,
          payee: 'Hôtel Carthage',
          currency: tnd,
        );
      }
      return;
    }
    if (_once(45)) {
      await _pay(
        _once(75) ? bank : purse,
        -_between(1100, 6400),
        payee: _oneOf(['Épicerie du port', 'Halles Wazemmes', 'Boulangerie']),
        category: 'food.groceries',
      );
    }
    if (_once(35)) await _eat();
    if (_once(30)) {
      await _pay(
        purse,
        -_between(150, 620),
        payee: 'Café Rihour',
        category: 'food.coffee',
      );
    }
    if (_once(4)) {
      await _pay(
        bank,
        -_between(500, 6000),
        payee: _oneOf(['Books Abroad', 'Harbour Shop']),
        currency: _oneOf([usd, gbp]),
      );
    }
    // Something that is known to come.
    if (_once(2)) {
      await _pay(
        bank,
        -_between(2000, 9000),
        payee: 'Garage Lys',
        day: today.addDays(_between(3, 12)),
      );
    }
    // A slip, taken back at once or some days later.
    if (_once(3)) {
      final last = [
        for (final one in written)
          if (const {'Café Rihour', 'Cantine du port'}.contains(one.payee) &&
              !one.isInBank)
            one,
      ];
      if (last.isNotEmpty) {
        await store.entries.delete(last.last.id, change);
        written.remove(last.last);
      }
    }
  }

  Future<void> _tellTheStory() async {
    if (today.day == 25) await _fillCard();
    if (balances()[purse]! < 3000) await _move(bank, purse, 6000);
    switch (_at) {
      case 20:
        await _startTrial();
      case 40:
        _loan = (await _pay(
          bank,
          -20000,
          payee: 'Sami',
          isExpectedBack: true,
        )).id;
      case 47:
        await _endTrial();
      case 57:
        await _answerThePassed();
      case 60:
        await _keepAside(20000);
      case 210:
        await _keepAside(4500);
      case 64:
        await _move(bank, purse, 9000, arrivesOn: today.addDays(2));
      case 75:
        await _paidBack(8000);
      case 103:
        // Nothing can be known of these before the network is back.
        await _pay(bank, -1850, payee: 'Harbour Shop', currency: gbp);
        await _pay(bank, -2700, payee: 'Books Abroad', currency: usd);
      case 110:
        await _paidBack(12000);
      case 130:
        _habit('Musique Zénith').minor = -1299;
      case 95 || 290:
        await _import();
      case 194 || 349:
        await _move(
          bank,
          dinars,
          25000,
          received: 250 * (_published['TND']![_workDay()]! ~/ 10 - 40),
        );
      case 230:
        await _leaveTheGym();
    }
    await _answer();
  }

  Future<void> _keepAside(int minor) async {
    await store.foresight.keepAside(Money(minor, eur), change);
    reserves['EUR'] = minor;
  }

  Habit _habit(String payee) => habits.singleWhere((one) => one.payee == payee);

  /// The last day that the banks worked.
  Day _workDay() {
    var day = today;
    while (day.weekday > 5) {
      day = day.addDays(-1);
    }
    return day;
  }

  Future<void> _startTrial() async {
    final one = await _follow(
      'Ciné Plus',
      .subscription,
      999,
      today,
      trial: (endsOn: today.addDays(30), price: Money.zero(eur)),
    );
    _trial = one.id;
    _trialFirst = today;
  }

  String? _trial;
  String? get trial => _trial;
  Day? _trialFirst;

  Future<void> _endTrial() async {
    await store.series.end(_trial!, today, change);
    _trialFirst = null;
  }

  Future<void> _leaveTheGym() async {
    final gym = _habit('Salle Vauban');
    final end = today.addDays(30);
    gym.endsOn = end;
    await store.series.end(gym.id, end, change);
  }

  Future<void> _paidBack(int minor) async {
    final back = await _pay(bank, minor, payee: 'Sami');
    await store.repayments.link(_loan!, back.id, change);
    written
      ..remove(back)
      ..add(
        Written(
          id: back.id,
          day: back.day,
          account: bank,
          minor: minor,
          payee: 'Sami',
          repays: _loan,
        ),
      );
  }

  /// What the user says of a new price: it is the right one.
  Future<void> _answer() async {
    if (!_once(10)) return;
    for (final one in await store.series.all(today)) {
      if (one.newPrice != null && one.endedOn == null) {
        await store.series.keepPrice(one.id, change);
        final of = habits.singleWhere((habit) => habit.id == one.id);
        of.said = of.minor;
      }
    }
  }

  /// The file of the last 45 days: what was written, as the bank says it, and
  /// four purchases that were forgotten.
  Future<void> _import() async {
    final from = today.addDays(-45);
    final lines = <({StatementLine line, Written? of})>[];
    void add(Day day, int minor, String label, Written? of, [Money? original]) {
      lines.add((
        line: StatementLine(
          line: lines.length + 1,
          day: day,
          amount: Money(minor, eur),
          label: label,
          original: original,
        ),
        of: of,
      ));
    }

    for (final one in written) {
      if (one.day < from || one.day > today.addDays(-3)) continue;
      if (one.covered == 0 && one.account != bank && one.into != bank) {
        continue;
      }
      final label = one.into == null
          ? _asTheBank(one.payee)
          : one.into == purse
          ? 'RETRAIT DAB LILLE'
          : 'VIR LIVRET';
      final booked = one.day.addDays(_between(0, 1));
      final minor = switch (one.original) {
        // The bank takes its share.
        _? => costOf(one)! + (costOf(one)! * _between(5, 25) ~/ 1000),
        null => one.covered == 0 ? one.minor! : -one.covered,
      };
      add(booked, minor, label, one, switch (one.original) {
        (:final currency, :final minor) => Money(minor, currency),
        null => null,
      });
    }
    for (var i = 0; i < 4; i++) {
      add(
        from.addDays(_between(2, 40)),
        -_between(700, 900) * 10 - i,
        'CB PRESSE GAMBETTA $i',
        null,
      );
    }
    lines.shuffle(_chance);
    final seen = await store.imports.judge(bank, [
      for (final one in lines) one.line,
    ]);
    // What the bank account paid of a meal stands for the meal.
    final wholes = <String, String>{
      for (final verdict in seen)
        for (final KnownEntry(:id) in switch (verdict) {
          MergeLine(:final entry) => [entry],
          AskLine(:final entries) => entries,
          _ => const <KnownEntry>[],
        })
          id: (await store.entries.read(id))!.id!,
    };
    bool isIts(String id, Written? of) => wholes[id] == of?.id;
    final chosen = <ChosenLine>[];
    for (final (i, verdict) in seen.indexed) {
      final of = lines[i].of;
      final isIt = switch (verdict) {
        NewLine() => false,
        KnownLine() => throw StateError('$seed: a first file knows nothing'),
        MergeLine(:final entry) => isIts(entry.id, of),
        AskLine(:final entries) => entries.any((one) => isIts(one.id, of)),
      };
      if (isIt != (of != null)) {
        throw StateError(
          'seed $seed, day $_at: ${verdict.line.label} of '
          '${verdict.line.day} is judged ${verdict.runtimeType}',
        );
      }
      chosen.add((
        seen: verdict,
        choice: of == null
            ? const CreateEntry()
            : CompleteEntry(switch (verdict) {
                AskLine(:final entries) =>
                  entries.firstWhere((one) => isIts(one.id, of)).id,
                MergeLine(:final entry) => entry.id,
                _ => throw StateError('no entry'),
              }),
      ));
    }
    final before = {for (final one in await store.entries.readAll()) one.id};
    await store.imports.save(
      StatementImport(
        accountId: bank,
        fileName: 'releve-$_at.csv',
        sha256: 'file $_at',
        lines: chosen,
      ),
      change,
    );
    for (final (:line, :of) in lines) {
      if (of == null) continue;
      of.isInBank = true;
      if (of.covered == 0) of.minor = line.amount.minor;
    }
    final created = [
      for (final one in await store.entries.readAll())
        if (!before.contains(one.id)) one as Payment,
    ];
    if (created.length != 4) {
      throw StateError('seed $seed, day $_at: ${created.length} new entries');
    }
    for (final one in created) {
      written.add(
        Written(
          id: one.id!,
          day: one.day,
          account: bank,
          minor: one.amount.minor,
          payee: one.payee ?? '',
        )..isInBank = true,
      );
    }
  }

  static String _asTheBank(String payee) => cleanLabel(payee).toUpperCase();
}
