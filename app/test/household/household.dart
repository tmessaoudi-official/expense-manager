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
    this.repays,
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

  /// The purchase it gives money back for.
  final String? repays;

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
  });

  final String id;
  final String payee;
  final String account;
  int minor;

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
  static const days = 400;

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
  late final Map<String, String> categories;

  /// What each account held on the first day.
  late final Map<String, int> openings;
  Map<String, Currency> get currencies => {
    bank: eur,
    savings: eur,
    purse: eur,
    tunis: tnd,
    dinars: tnd,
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
    openings = {
      bank: 185000,
      savings: 320000,
      purse: 8500,
      tunis: 2400000,
      dinars: 150000,
    };
    await _settleIn();
    await reminders.choose((
      rules: const ReminderRules(off: {}),
      showsAmounts: true,
    ), now: now);
    await store.budgets.save(
      (
        categoryId: categories['food.groceries']!,
        currency: eur,
        span: LimitSpan.period,
      ),
      amount: Money(42000, eur),
      from: Day(2026, 1, 1),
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
      ),
      await _follow('', .transfer, 15000, _next(2), into: savings),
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
        careful: null,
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
      if (one.into case final into?) sums[into] = sums[into]! + one.arrived;
    }
    return sums;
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
  }) async {
    final [id] = await store.entries.save([
      Transfer(
        fromId: from,
        toId: to,
        day: today,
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
    final minor = one.isVariable ? one.minor + _between(-900, 900) : one.minor;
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
          if (one.payee == 'Café Rihour' && !one.isInBank) one,
      ];
      if (last.isNotEmpty) {
        await store.entries.delete(last.last.id, change);
        written.remove(last.last);
      }
    }
  }

  Future<void> _tellTheStory() async {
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
  }

  String? _trial;
  String? get trial => _trial;

  Future<void> _endTrial() async {
    await store.series.end(_trial!, today, change);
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
      if (one.account != bank && one.into != bank) continue;
      final label = one.into == null
          ? _asTheBank(one.payee)
          : one.into == purse
          ? 'RETRAIT DAB LILLE'
          : 'VIR LIVRET';
      final booked = one.day.addDays(_between(0, 1));
      final minor = switch (one.original) {
        // The bank takes its share.
        _? => costOf(one)! + (costOf(one)! * _between(5, 25) ~/ 1000),
        null => one.minor!,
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
    final chosen = <ChosenLine>[];
    for (final (i, verdict) in seen.indexed) {
      final of = lines[i].of;
      final isIt = switch (verdict) {
        NewLine() => false,
        KnownLine() => throw StateError('$seed: a first file knows nothing'),
        MergeLine(:final entry) => _isSame(entry.id, of),
        AskLine(:final entries) => entries.any((one) => _isSame(one.id, of)),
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
                  entries.firstWhere((one) => _isSame(one.id, of)).id,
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
      of
        ..minor = line.amount.minor
        ..isInBank = true;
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

  bool _isSame(String id, Written? of) => id == of?.id;

  static String _asTheBank(String payee) => cleanLabel(payee).toUpperCase();
}
