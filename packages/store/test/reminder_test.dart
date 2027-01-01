import 'dart:math';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// The wall of a place that is so many hours ahead of UTC.
final class _Wall implements WallClock {
  int hours = 1;

  @override
  DateTime at(Moment moment) => DateTime.utc(
    moment.day.year,
    moment.day.month,
    moment.day.day,
    moment.minute ~/ 60 - hours,
    moment.minute % 60,
  );

  @override
  Moment of(DateTime at) {
    final here = at.toUtc().add(Duration(hours: hours));
    return (
      day: Day(here.year, here.month, here.day),
      minute: here.hour * 60 + here.minute,
    );
  }
}

/// The reminders, as the store keeps them (`ENG-012`, `OBL-003`).
void main() {
  late StoreDatabase db;
  late Store store;
  late ReminderRepository reminders;
  late String bank;
  late _Wall wall;
  late DateTime now;

  Change change() {
    final change = changeAt(1);
    return Change(at: now, today: wall.of(now).day, newId: change.newId);
  }

  /// Another hour of a day of March, on the wall.
  void goTo(int day, int hour, [int minute = 0]) =>
      now = wall.at((day: Day(2026, 3, day), minute: hour * 60 + minute));

  setUp(() async {
    db = StoreDatabase(NativeDatabase.memory());
    store = Store(db);
    wall = _Wall();
    reminders = ReminderRepository(db, clock: wall);
    goTo(1, 12);
    await store.identity.createOwner(owner, change());
    bank = await store.accounts.save(
      Account(
        name: 'Banque',
        type: AccountType.current,
        country: 'FR',
        opening: Money(100000, Currency.of('EUR')),
        openingDay: Day(2025, 1, 1),
      ),
      change(),
    );
  });
  tearDown(() => db.close());

  Agreed agreed(
    int day, {
    String payee = 'Énergie',
    Trial? trial,
    bool isVariable = false,
  }) => (
    first: Day(2026, 3, day),
    recurrence: Yearly(month: 3, day: day),
    price: Money(8000, Currency.of('EUR')),
    accountId: bank,
    toAccountId: null,
    payee: payee,
    isAmountVariable: isVariable,
    careful: null,
    isChargeUnknown: false,
    trial: trial,
  );

  Future<String> bill(
    int day, {
    String payee = 'Énergie',
    bool isAutopay = false,
    int? noticeDays,
    Day? plannedEndOn,
    Trial? trial,
    SeriesKind kind = .bill,
    bool isVariable = false,
    bool isReminderOn = true,
  }) async => (await store.series.create(
    (
      kind: kind,
      name: null,
      categoryId: null,
      isAutopay: isAutopay,
      noticeDays: noticeDays,
      commitmentEndsOn: null,
      plannedEndOn: plannedEndOn,
      isReminderOn: isReminderOn,
      leadDays: 3,
      isCountedOn: true,
      isEstimateCounted: true,
      isUseAsked: true,
    ),
    agreed(day, payee: payee, trial: trial, isVariable: isVariable),
    change(),
  )).id;

  Future<HandedOver> look({
    Set<String> waiting = const {},
    Set<String> shown = const {},
  }) => reminders.settle((waiting: waiting, shown: shown), change());

  Future<List<HandedReminder>> settle({Set<String> waiting = const {}}) async =>
      (await look(waiting: waiting)).waiting;

  String sayLine(HandedReminder one) {
    final (:day, :minute) = wall.of(one.at);
    return '${one.kind.name} ${day.day} ${minute ~/ 60}h';
  }

  List<String> said(List<HandedReminder> all) => [
    for (final one in all) sayLine(one),
  ];

  Future<List<ScheduledNotificationRow>> rows() => (db.select(
    db.scheduledNotificationTable,
  )..orderBy([(row) => OrderingTerm(expression: row.platformId)])).get();

  Future<List<String>> states() async => [
    for (final row in await rows()) '${row.step} ${row.state.name}',
  ];

  test('a bill is announced twice, and its absence once', () async {
    await bill(10);
    expect(said(await settle()), ['due 7 9h', 'due 10 9h', 'missed 16 9h']);
    expect([for (final row in await rows()) row.platformId], [1, 2, 3]);
    // Asked again, the same.
    final before = await rows();
    await settle();
    expect(await rows(), before);
  });

  test('an amount that changes is asked for on its day', () async {
    final id = await bill(10, isVariable: true);
    await bill(12, payee: 'Bureau', kind: .income, isVariable: true);
    await bill(11, payee: 'Eau', isVariable: true, isReminderOn: false);
    // Never said to be absent: the question says it.
    expect(said(await settle()), [
      'due 7 9h',
      'check 10 9h',
      'check 11 9h',
      'check 12 9h',
    ]);
    goTo(10, 10);
    await settle();
    final day = Day(2026, 3, 10);
    Future<List<ReminderKind>> missed(Day on) async => [
      for (final one in await reminders.watchMissed(on).first) one.kind,
    ];
    expect(await missed(day), [ReminderKind.check]);
    // "Not paid yet": it is asked for again the next day.
    await reminders.putOff(id, day, until: Day(2026, 3, 11), change: change());
    expect(await missed(day), isEmpty);
    expect(said(await settle()), ['check 11 9h', 'check 11 9h', 'check 12 9h']);
    await store.series.pay(id, day, on: day, change: change());
    expect(said(await settle()), ['check 11 9h', 'check 12 9h']);
  });

  test('eng_012_v_2', () async {
    final id = await bill(10);
    await settle();
    goTo(8, 12);
    await store.series.pay(
      id,
      Day(2026, 3, 10),
      on: Day(2026, 3, 8),
      change: change(),
    );
    expect(await settle(), isEmpty);
    // Its day passed, and it is paid: nothing to say of it.
    expect(await states(), ['3 missed']);
    expect(await reminders.watchMissed(Day(2026, 3, 8)).first, isEmpty);
  });

  test('eng_012_v_3', () async {
    await bill(10);
    final before = await settle();
    final told = said(before);
    wall.hours = 8;
    final after = await settle();
    expect(said(after), told);
    expect(
      before.first.at.difference(after.first.at),
      const Duration(hours: 7),
    );
    expect(
      [for (final one in after) one.id],
      [for (final one in before) one.id],
    );
  });

  test('eng_012_v_5', () async {
    final id = await bill(10);
    await bill(10, payee: 'Eau');
    await settle();
    goTo(7, 12);
    // Not in sight, and never opened.
    await settle();
    Future<List<String?>> missed() async => [
      for (final one in await reminders.watchMissed(Day(2026, 3, 7)).first)
        (one.of as AboutSeries).of.payee,
    ];
    expect(await missed(), ['Énergie', 'Eau']);
    await store.series.pay(
      id,
      Day(2026, 3, 10),
      on: Day(2026, 3, 7),
      change: change(),
    );
    expect(await missed(), ['Eau']);
    final [last] = await reminders.watchMissed(Day(2026, 3, 7)).first;
    await reminders.close(last.ids, now: now);
    expect(await missed(), isEmpty);
    await settle();
    expect(await missed(), isEmpty);
  });

  test('the one that the user came by is opened, and stays so', () async {
    final id = await bill(10);
    final [first, ...] = await settle();
    goTo(7, 12);
    expect(await reminders.open(first.id, now: now), (
      kind: ReminderKind.due,
      seriesId: id,
      accountId: null,
      currency: null,
      about: Day(2026, 3, 10),
    ));
    await settle();
    expect(await states(), ['3 opened', '0 scheduled', '0 scheduled']);
    expect(await reminders.open(changeAt(1).newId(), now: now), isNull);
    // Android gives an app that it brings back what had started it.
    expect(await reminders.open(first.id, now: now), isNull);
  });

  test('who flies east finds it there, where it is tomorrow', () async {
    wall.hours = -8;
    goTo(8, 12);
    await store.settings.write(.reminderMinute, '1200', now: now);
    await bill(10);
    goTo(10, 10);
    expect(said(await settle()), ['due 10 20h', 'missed 16 20h']);
    wall.hours = 9;
    expect(wall.of(now).day, Day(2026, 3, 11));
    expect(said(await settle()), ['due 11 8h', 'missed 16 20h']);
  });

  test('one that is late does not ring in the quiet hours', () async {
    Future<void> at(int minute, {QuietHours quiet = const QuietHours()}) =>
        reminders.choose((
          rules: ReminderRules(minute: minute, quiet: quiet),
          showsAmounts: false,
        ), now: now);
    await at(21 * 60 + 30);
    await bill(10);
    await settle();
    goTo(7, 21, 10);
    expect(
      (await settle()).first.at,
      wall.at((day: Day(2026, 3, 7), minute: 1290)),
    );
    // Its hour of today is gone, and the one it had is quiet now.
    await at(20 * 60, quiet: const QuietHours(from: 21 * 60));
    for (final (day, hour) in [(7, 21), (7, 23), (8, 1)]) {
      goTo(day, hour, 20);
      expect(said(await settle()).first, 'due 8 8h');
    }
  });

  test('one that is still waited for has two hours', () async {
    await bill(10);
    final [first, ...] = await settle();
    goTo(7, 10);
    expect(await settle(waiting: {first.id}), hasLength(3));
    goTo(7, 11);
    expect(await settle(waiting: {first.id}), hasLength(2));
    expect((await states()).first, '3 missed');
  });

  test('one that is shown goes once it has nothing more to say', () async {
    final id = await bill(10);
    final [first, ...] = await settle();
    goTo(7, 10);
    expect((await look(shown: {first.id, 'of another ledger'})).over, {
      'of another ledger',
    });
    await reminders.putOff(
      id,
      Day(2026, 3, 10),
      until: Day(2026, 3, 8),
      change: change(),
    );
    expect((await look(shown: {first.id})).over, {first.id});
    // It left the tray for that, and not unseen.
    await look();
    expect(await reminders.watchMissed(Day(2026, 3, 7)).first, isEmpty);
    await reminders.putOff(id, Day(2026, 3, 10), until: null, change: change());
    expect(await reminders.watchMissed(Day(2026, 3, 7)).first, hasLength(1));
    expect((await look(shown: {first.id})).over, isEmpty);
    await store.series.skip(id, Day(2026, 3, 10), change());
    expect((await look(shown: {first.id})).over, {first.id});
  });

  test('another hour, quiet hours and kinds', () async {
    await bill(10);
    await settle();
    await reminders.choose((
      rules: const ReminderRules(
        minute: 22 * 60 + 30,
        quiet: QuietHours(to: 7 * 60),
        off: {.missed, .accounts},
      ),
      showsAmounts: true,
    ), now: now);
    final (:rules, :showsAmounts) = await reminders.choices();
    expect(
      (rules.minute, rules.quiet.from, rules.quiet.to, showsAmounts),
      (1350, 1320, 420, true),
    );
    expect(rules.off, {ReminderKind.missed, ReminderKind.accounts});
    expect(said(await settle()), ['due 8 7h', 'due 11 7h']);
    // As it ships, nothing is kept.
    await reminders.choose((
      rules: const ReminderRules(),
      showsAmounts: false,
    ), now: now);
    expect(await db.select(db.settingTable).get(), isEmpty);
  });

  test('money to use before a date', () async {
    final shop = await store.accounts.save(
      Account(
        name: 'Amazon',
        type: AccountType.current,
        country: 'FR',
        opening: Money(1000, Currency.of('EUR')),
        openingDay: Day(2026, 2, 1),
        limits: const AccountLimits(onlyAt: 'Amazon', beyond: .stop),
        openingExpiresOn: Day(2026, 3, 20),
      ),
      change(),
    );
    final [one, after] = await settle();
    expect((sayLine(one), one.about), ('expires 13 9h', Day(2026, 3, 20)));
    expect((sayLine(after), after.about), ('expired 21 9h', one.about));
    final of = one.of as AboutLastDay;
    expect(of.of.account.name, 'Amazon');
    expect(of.leftUntil(one.about)?.minor, 1000);
    expect(await reminders.open(one.id, now: now), (
      kind: ReminderKind.expires,
      seriesId: null,
      accountId: shop,
      currency: null,
      about: Day(2026, 3, 20),
    ));
    // Not seen, it is among those that may have been missed, until it is used.
    await db.delete(db.scheduledNotificationTable).go();
    await settle();
    goTo(14, 12);
    await settle();
    Stream<List<MissedReminder>> missed() =>
        reminders.watchMissed(Day(2026, 3, 14));
    expect((await missed().first).single.of, isA<AboutLastDay>());
    await store.entries.save([
      Payment(
        accountId: shop,
        day: Day(2026, 3, 14),
        amount: Money(-1000, Currency.of('EUR')),
        splits: [Split(amount: Money(-1000, Currency.of('EUR')))],
      ),
    ], change());
    expect(await missed().first, isEmpty);
  });

  test('the end of the lunar year is told on its day, until kept', () async {
    // 1 Ramadan 1447 is 2026-02-18; the user knows since when they count.
    final start = Day(2025, 3, 25);
    final end = const HijriCalendar().yearAfter(start);
    expect(end, Day(2026, 3, 14));
    final savings = await store.accounts.save(
      Account(
        name: 'Livret',
        type: AccountType.savings,
        country: 'FR',
        opening: Money(1000000, Currency.of('EUR')),
        openingDay: start,
      ),
      change(),
    );
    await store.zakat.count({savings}, change());
    expect(await settle(), isEmpty);
    await store.zakat.saveThreshold(
      TypedThreshold(
        country: 'FR',
        amount: Money(700000, Currency.of('EUR')),
        from: start,
      ),
      change(),
    );
    final [one] = await settle();
    expect((sayLine(one), one.about), ('lunarYear 14 9h', end));
    expect(one.of, isA<AboutLunarYear>());
    expect(
      (await reminders.open(one.id, now: now))?.kind,
      ReminderKind.lunarYear,
    );
    // Not seen, it may have been missed, until the year is kept.
    await db.delete(db.scheduledNotificationTable).go();
    await settle();
    goTo(15, 12);
    await settle();
    Stream<List<MissedReminder>> missed() =>
        reminders.watchMissed(Day(2026, 3, 15));
    expect((await missed().first).single.kind, ReminderKind.lunarYear);
    final zakat = (await store.zakat.on(Day(2026, 3, 15))).zakat!;
    await store.zakat.keep(zakat.waiting.single, change());
    expect(await missed().first, isEmpty);
  });

  test('money that has passed is asked about until it is answered', () async {
    final shop = await store.accounts.save(
      Account(
        name: 'Card',
        type: AccountType.current,
        country: 'FR',
        opening: Money(1000, Currency.of('EUR')),
        openingDay: Day(2026, 2, 1),
        limits: const AccountLimits(
          expiry: ExpiresEachYear(month: 2, day: 31, yearsAfter: 1),
          beyond: .stop,
        ),
        openingExpiresOn: Day(2026, 3, 3),
      ),
      change(),
    );
    goTo(4, 12);
    await settle();
    // Asked on the first page from then on: put off, it comes back that day.
    await reminders.putOffPassed(
      shop,
      Day(2026, 3, 3),
      until: Day(2026, 3, 10),
      change: change(),
    );
    final [later] = await settle();
    expect((sayLine(later), later.about), ('expired 10 9h', Day(2026, 3, 3)));
    expect((later.of as AboutLastDay).leftUntil(later.about)?.minor, 1000);
    expect(
      (await reminders.open(later.id, now: now))?.kind,
      ReminderKind.expired,
    );
    // Not seen, it may have been missed, until the user says what happened.
    await db.delete(db.scheduledNotificationTable).go();
    await settle();
    goTo(11, 12);
    await settle();
    Stream<List<MissedReminder>> missed() =>
        reminders.watchMissed(Day(2026, 3, 11));
    expect((await missed().first).single.kind, ReminderKind.expired);
    await store.expiries.answer(
      shop,
      Day(2026, 3, 3),
      until: Day(2027, 2, 28),
      note: 'x',
      change: Change(at: now, today: Day(2026, 3, 11), newId: change().newId),
    );
    expect(await missed().first, isEmpty);
    expect(said(await settle()), isEmpty);
  });

  test('a card to use is told twice a month, until it is', () async {
    final free = await store.accounts.save(
      Account(
        name: 'Free',
        type: AccountType.current,
        country: 'FR',
        opening: Money(1000, Currency.of('EUR')),
        openingDay: Day(2026, 2, 1),
        monthlyUse: .purchase,
        monthlyFee: Money(900, Currency.of('EUR')),
        // Its money has a last day too: each says its own.
        limits: const AccountLimits(
          expiry: ExpiresEachYear(month: 2, day: 31, yearsAfter: 1),
          beyond: .stop,
        ),
        openingExpiresOn: Day(2026, 3, 30),
      ),
      change(),
    );
    Future<String> pay(int day, {bool? isByCard}) async =>
        (await store.entries.save([
          Payment(
            accountId: free,
            day: Day(2026, 3, day),
            amount: Money(-100, Currency.of('EUR')),
            splits: [Split(amount: Money(-100, Currency.of('EUR')))],
            isByCard: isByCard,
          ),
        ], change())).single;
    String month(HandedReminder one) => '${sayLine(one)} ${one.about}';
    Future<List<HandedReminder>> uses() async => [
      for (final one in await settle())
        if (one.kind == .cardUse) one,
    ];
    final first = await uses();
    expect(
      [for (final one in first) month(one)],
      [
        'cardUse 20 9h 2026-03-31',
        'cardUse 26 9h 2026-03-31',
        'cardUse 20 9h 2026-04-30',
        'cardUse 25 9h 2026-04-30',
      ],
    );
    final about = first.first.of as AboutCardUse;
    expect(about.of.account.monthlyFee!.minor, 900);
    expect(about.isUnsure(Day(2026, 3, 31)), isFalse);
    expect(
      {for (final one in await settle()) one.kind},
      {ReminderKind.cardUse, ReminderKind.expires, ReminderKind.expired},
    );

    // One of which nobody knows does not end it, and is asked about.
    final one = await pay(1);
    final unsure = (await uses()).first.of as AboutCardUse;
    expect(unsure.isUnsure(Day(2026, 3, 31)), isTrue);
    expect(unsure.isUnsure(Day(2026, 4, 30)), isFalse);

    // Not seen, it may have been missed, until it is done.
    goTo(22, 12);
    await settle();
    Stream<List<MissedReminder>> missed() =>
        reminders.watchMissed(Day(2026, 3, 22));
    final late = (await missed().first).where((one) => one.kind == .cardUse);
    expect(late.single.about, Day(2026, 3, 31));
    expect(late.single.of, isA<AboutCardUse>());
    expect(
      (await reminders.watchComing(() => now).first)
          .firstWhere((one) => one.reminder.kind == .cardUse)
          .of,
      isA<AboutCardUse>(),
    );
    final opened = await reminders.open(late.single.ids.first, now: now);
    expect((opened?.kind, opened?.accountId), (ReminderKind.cardUse, free));

    await store.cards.answer(one, change(), isByCard: true);
    expect(
      (await missed().first).where((one) => one.kind == .cardUse),
      isEmpty,
    );
    expect(month((await uses()).first), 'cardUse 20 9h 2026-04-30');

    // Or the user says it, and can take it back.
    await store.cards.answer(one, change(), isByCard: false);
    expect((await uses()).first.about, Day(2026, 3, 31));
    await store.accounts.sayUsed(free, Day(2026, 3, 22), change());
    expect((await uses()).first.about, Day(2026, 4, 30));
    await store.accounts.sayUsed(free, null, change());
    expect((await uses()).first.about, Day(2026, 3, 31));

    await store.accounts.archive(free, change());
    expect(await uses(), isEmpty);
  });

  test('the accounts to check are told once a month, to who asked', () async {
    List<String> checks(List<HandedReminder> all) => [
      for (final one in all)
        if (one.kind == .accounts) '${sayLine(one)} ${one.about}',
    ];
    goTo(1, 12);
    expect(checks(await settle()), isEmpty);
    await reminders.change(
      (kept) => (
        rules: const ReminderRules(off: {.pace}),
        showsAmounts: kept.showsAmounts,
      ),
      now: now,
    );
    const april = 'accounts 3 9h 2026-04-03';
    // One that was written down this month was right a moment ago.
    expect(checks(await settle()), [april]);
    now = wall.at((day: Day(2026, 2, 10), minute: 720));
    final old = await store.accounts.save(
      Account(
        name: 'Autre',
        type: AccountType.current,
        country: 'FR',
        opening: Money(5057, Currency.of('EUR')),
        openingDay: Day(2026, 2, 1),
      ),
      change(),
    );
    // One that holds nothing and never moves has nothing to check.
    final empty = await store.accounts.save(
      Account(
        name: 'Vide',
        type: AccountType.savings,
        country: 'FR',
        opening: Money.zero(Currency.of('EUR')),
        openingDay: Day(2026, 2, 1),
      ),
      change(),
    );
    final spent = Money(-57, Currency.of('EUR'));
    await store.entries.save([
      Payment(
        accountId: old,
        day: Day(2026, 2, 9),
        amount: spent,
        splits: [Split(amount: spent)],
      ),
    ], change());
    goTo(1, 12);
    expect(checks(await settle()), ['accounts 3 9h 2026-03-03', april]);

    // Checked on the last day of a month: that is the check of the next one.
    goTo(31, 12);
    final read = await store.checks.on(Day(2026, 3, 31));
    final made = [
      for (final one in read)
        if (one.state != .still)
          await store.checks.same(
            one.held.account.id!,
            shown: one.held.balance,
            change: change(),
          ),
    ];
    expect(checks(await settle()), ['accounts 3 9h 2026-05-03']);
    for (final one in made) {
      await store.checks.undo(one, change());
    }
    goTo(1, 12);

    // Put off: that month alone.
    await store.settings.write(.checkPutOff, '2026-03', now: now);
    expect(checks(await settle()), [april]);
    await store.settings.forget(.checkPutOff);
    await settle();

    // Not seen, it waits until all are checked.
    goTo(4, 12);
    final left = await settle();
    const may = 'accounts 3 9h 2026-05-03';
    expect(checks(left), [april, may]);
    expect(left.last.of, isA<AboutAccountsToCheck>());
    Future<MissedReminder?> missed() async =>
        (await reminders.watchMissed(Day(2026, 3, 4)).first)
            .where((one) => one.kind == .accounts)
            .singleOrNull;
    final late = await missed();
    expect(late!.of, isA<AboutAccountsToCheck>());
    final opened = await reminders.open(late.ids.single, now: now);
    expect(
      (opened?.kind, opened?.accountId, opened?.seriesId),
      (ReminderKind.accounts, null, null),
    );
    await store.checks.same(
      old,
      shown: Money(5000, Currency.of('EUR')),
      change: change(),
    );
    expect(await missed(), isNull);
    expect(checks(await settle()), [april, may]);

    // With no account in use, there is nothing to ask.
    await store.accounts.archive(bank, change());
    await store.accounts.archive(old, change());
    await store.accounts.archive(empty, change());
    expect(checks(await settle()), isEmpty);
  });

  group('the check of the next month', () {
    final eur = Currency.of('EUR');
    late String young;
    Future<List<String>> checks() async => [
      for (final one in await settle())
        if (one.kind == .accounts) '${one.about}',
    ];

    setUp(() async {
      await reminders.change(
        (kept) => (
          rules: const ReminderRules(off: {.pace}),
          showsAmounts: kept.showsAmounts,
        ),
        now: now,
      );
      goTo(31, 12);
      young = await store.accounts.save(
        Account(
          name: 'Jeune',
          type: AccountType.current,
          country: 'FR',
          opening: Money.zero(eur),
          openingDay: Day(2026, 3, 1),
          isOpeningKnown: false,
        ),
        change(),
      );
    });

    test('is told of an account written down this month', () async {
      final held = Money(100000, eur);
      await store.checks.same(bank, shown: held, change: change());
      expect(await checks(), ['2026-05-03']);
      final spent = Money(-57, eur);
      await store.entries.save([
        Payment(
          accountId: young,
          day: Day(2026, 3, 30),
          amount: spent,
          splits: [Split(amount: spent)],
        ),
      ], change());
      expect(await checks(), ['2026-04-03', '2026-05-03']);
    });

    test('is told of one whose first entries make nothing', () async {
      await store.accounts.archive(bank, change());
      await store.entries.save([
        for (final amount in [Money(100, eur), Money(-100, eur)])
          Payment(
            accountId: young,
            day: Day(2026, 3, 30),
            amount: amount,
            splits: [Split(amount: amount)],
          ),
      ], change());
      expect(await checks(), contains('2026-04-03'));
    });

    test('is not told of accounts that hold nothing', () async {
      await store.accounts.archive(bank, change());
      expect(await checks(), isEmpty);
    });
  });

  test('put off, and taken back', () async {
    final id = await bill(10);
    await reminders.putOff(
      id,
      Day(2026, 3, 10),
      until: Day(2026, 3, 9),
      change: change(),
    );
    expect(said(await settle()), ['due 9 9h', 'due 10 9h', 'missed 16 9h']);
    await reminders.putOff(id, Day(2026, 3, 10), until: null, change: change());
    expect(said(await settle()), ['due 7 9h', 'due 10 9h', 'missed 16 9h']);
    await reminders.putOff(
      id,
      Day(2026, 3, 10),
      until: Day(2026, 3, 10),
      change: change(),
    );
    expect(said(await settle()), ['due 10 9h', 'missed 16 9h']);
  });

  test('a trial, a notice and a day to cancel by', () async {
    final id = await bill(
      25,
      kind: .subscription,
      isAutopay: true,
      noticeDays: 5,
      plannedEndOn: Day(2026, 3, 18),
      trial: (endsOn: Day(2026, 3, 24), price: Money(0, Currency.of('EUR'))),
    );
    expect(said(await settle()), [
      'lastDay 13 9h', 'plannedEnd 15 9h', 'lastDay 19 9h', //
      'trialEnds 21 9h', 'trialEnds 23 9h', 'due 24 9h', 'missed 31 9h',
    ]);
    // Once it is ended, only what was still to be paid is told.
    await store.series.end(id, Day(2026, 3, 25), change());
    expect(said(await settle()), ['due 24 9h', 'missed 31 9h']);
  });

  test('nothing of an account that is closed, or of what is deleted', () async {
    final id = await bill(10);
    await bill(11, payee: 'Eau');
    await settle();
    await store.series.delete(id, change());
    expect(await settle(), hasLength(3));
    await store.accounts.archive(bank, change());
    expect(await settle(), isEmpty);
    expect(await rows(), isEmpty);
  });

  test('another ledger brings none of its own', () async {
    await bill(10);
    final rowsOfIt = (await store.backup.read(change())).rows!;
    await settle();
    expect(await rows(), isNotEmpty);
    await store.backup.restore(
      rowsOfIt,
      madeAt: now,
      size: 1,
      change: change(),
    );
    expect(await rows(), isEmpty);
    expect(await settle(), hasLength(3));
  });

  test('what is to come, before the phone has it', () async {
    await bill(10);
    Future<List<String>> coming() async => [
      for (final one in await reminders.watchComing(() => now).first)
        one.reminder.kind.name,
    ];
    goTo(7, 10);
    // A payment that is still ahead cannot be absent.
    expect(await coming(), ['due']);
    goTo(12, 10);
    expect(await coming(), ['missed']);
  });

  test('a late date is one line, closed at once', () async {
    await bill(10);
    await settle();
    goTo(17, 12);
    await settle();
    Stream<List<MissedReminder>> missed() =>
        reminders.watchMissed(Day(2026, 3, 17));
    final [one] = await missed().first;
    expect(one.kind, ReminderKind.missed);
    expect(one.ids, hasLength(3));
    await reminders.close(one.ids, now: now);
    expect(await missed().first, isEmpty);
  });

  test('one put off is missed on its new day, wherever that is', () async {
    final id = await bill(10);
    await settle();
    await reminders.putOff(
      id,
      Day(2026, 3, 10),
      until: Day(2026, 3, 8),
      change: change(),
    );
    await settle();
    goTo(8, 12);
    await settle();
    Future<List<MissedReminder>> missed() =>
        reminders.watchMissed(Day(2026, 3, 8)).first;
    expect(await missed(), hasLength(1));
    // Nine in the morning is the evening before, far to the west.
    wall.hours = -12;
    expect(await missed(), hasLength(1));
  });

  test('an absence is told of a date put off too, and closed whole', () async {
    final id = await bill(10);
    await settle();
    goTo(17, 12);
    await settle();
    Future<List<MissedReminder>> missed() =>
        reminders.watchMissed(Day(2026, 3, 17)).first;
    Future<void> putOff(Day? until) =>
        reminders.putOff(id, Day(2026, 3, 10), until: until, change: change());
    await putOff(Day(2026, 3, 20));
    final [one] = await missed();
    expect(one.kind, ReminderKind.missed);
    await reminders.close(one.ids, now: now);
    await putOff(null);
    expect(await missed(), isEmpty);
  });

  test('what became of one is kept for a year or so', () async {
    await bill(10);
    await settle();
    now = DateTime.utc(2027, 2);
    await settle();
    expect((await rows()).first.state, PlannedState.missed);
    now = DateTime.utc(2027, 6);
    await settle();
    expect((await rows()).where((row) => row.aboutOn.year == 2026), isEmpty);
  });

  group('a limit that will not last', () {
    late LineKey line;
    setUp(() async {
      final [food, ...] = [
        for (final one in await store.categories.watch().first)
          if (one.nameKey == 'food.groceries') one.id!,
      ];
      line = (
        categoryId: food,
        currency: Currency.of('EUR'),
        span: LimitSpan.period,
      );
      await store.budgets.save(
        line,
        amount: Money(30000, Currency.of('EUR')),
        from: Day(2026, 3, 1),
        change: change(),
      );
      await reminders.choose((
        rules: const ReminderRules(off: {.accounts}),
        showsAmounts: false,
      ), now: now);
    });

    Future<List<String>> spend(
      int minor, {
      String? id,
      bool isOccasional = false,
    }) => store.entries.save([
      Payment(
        id: id,
        isOccasional: isOccasional,
        accountId: bank,
        day: wall.of(now).day,
        amount: Money(-minor, Currency.of('EUR')),
        splits: [
          Split(
            amount: Money(-minor, Currency.of('EUR')),
            categoryId: line.categoryId,
          ),
        ],
      ),
    ], change());

    test('is said at the next hour, once in the period', () async {
      goTo(10, 12);
      await spend(20000);
      final [one] = (await look()).waiting;
      expect(sayLine(one), 'pace 11 9h');
      expect(one.about, Day(2026, 3, 1));
      final about = one.of as AboutLimit;
      expect(about.line.key, line);
      expect(about.line.state.pace.runsOutOn, Day(2026, 3, 15));
      expect(about.category.nameKey, 'food.groceries');
      goTo(11, 9, 5);
      final after = await look(shown: {one.id});
      expect(after.waiting, isEmpty);
      expect(after.over, isEmpty);
      goTo(12, 12);
      await spend(1000);
      expect(await settle(), isEmpty);
    });

    test('is not said when it lasts again before that hour', () async {
      goTo(10, 12);
      await spend(20000);
      expect(await settle(), hasLength(1));
      await store.budgets.save(
        line,
        amount: Money(90000, Currency.of('EUR')),
        from: Day(2026, 3, 1),
        change: change(),
      );
      expect(await settle(), isEmpty);
      expect(await rows(), isEmpty);
    });

    test('is taken out of sight when it lasts again', () async {
      goTo(10, 12);
      await spend(20000);
      final [one] = await settle();
      goTo(11, 10);
      await look(shown: {one.id});
      await store.budgets.save(
        line,
        amount: Money(90000, Currency.of('EUR')),
        from: Day(2026, 3, 1),
        change: change(),
      );
      expect((await look(shown: {one.id})).over, {one.id});
    });

    test('is said in the next period again', () async {
      goTo(10, 12);
      await spend(20000);
      await settle();
      now = DateTime.utc(2026, 4, 10, 12);
      await spend(20000);
      expect([for (final one in await settle()) one.about], [Day(2026, 4, 1)]);
    });

    test('is not among what was missed: the first page says it', () async {
      goTo(10, 12);
      await spend(20000);
      final [one] = await settle();
      goTo(11, 12);
      await settle();
      expect(await reminders.watchMissed(Day(2026, 3, 11)).first, isEmpty);
      expect((await reminders.open(one.id, now: now))?.kind, ReminderKind.pace);
    });

    test('is not said unless asked', () async {
      await reminders.choose((
        rules: const ReminderRules(),
        showsAmounts: false,
      ), now: now);
      expect((await reminders.choices()).rules.off, const ReminderRules().off);
      goTo(10, 12);
      await spend(20000);
      expect(await settle(), isEmpty);
    });

    test('is asked for, and kept so', () async {
      expect((await reminders.choices()).rules.off, {ReminderKind.accounts});
    });

    test('what was turned off before it existed leaves it off', () async {
      await store.settings.write(.remindersOff, 'NTF-004', now: now);
      expect((await reminders.choices()).rules.off, {
        ReminderKind.missed,
        ReminderKind.pace,
        ReminderKind.accounts,
      });
    });

    test('is among what is to come until it was said', () async {
      goTo(10, 12);
      await spend(20000);
      Future<List<String>> coming() async => [
        for (final one in await reminders.watchComing(() => now).first)
          '${one.reminder.kind.name} ${one.reminder.at.day.day}',
      ];
      expect(await coming(), ['pace 11']);
      await settle();
      expect(await coming(), ['pace 11']);
      goTo(11, 10);
      await settle();
      expect(await coming(), isEmpty);
    });

    test('leaves the occasional expenses out as the budget does', () async {
      goTo(10, 12);
      final [id] = await spend(20000);
      await spend(20000, id: id, isOccasional: true);
      expect(await settle(), hasLength(1));
      await store.settings.write(.budgetsOccasionalOut, 'yes', now: now);
      expect(await settle(), isEmpty);
    });

    test('a purchase makes the phone look again', () async {
      goTo(10, 12);
      final changed = reminders.changes.first;
      await store.budgets.save(
        line,
        amount: Money(100, Currency.of('EUR')),
        from: Day(2026, 3, 1),
        change: change(),
      );
      await changed.timeout(const Duration(seconds: 2));
    });
  });

  group('a pocket that will run short', () {
    // 1 000,00 are there.
    Future<void> rent(int day, [int minor = 120000]) => store.series.create(
      (
        kind: .bill,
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
        first: Day(2026, 3, day),
        recurrence: Yearly(month: 3, day: day),
        price: Money(minor, Currency.of('EUR')),
        accountId: bank,
        toAccountId: null,
        payee: 'Loyer',
        isAmountVariable: false,
        careful: null,
        isChargeUnknown: false,
        trial: null,
      ),
      change(),
    );

    Future<void> earn(int minor) => store.entries.save([
      Payment(
        accountId: bank,
        day: wall.of(now).day,
        amount: Money(minor, Currency.of('EUR')),
        splits: [Split(amount: Money(minor, Currency.of('EUR')))],
      ),
    ], change());

    Future<List<HandedReminder>> warnings({
      Set<String> shown = const {},
    }) async => [
      for (final one in (await look(shown: shown)).waiting)
        if (one.kind == .shortfall) one,
    ];

    test('is said at the next hour, once', () async {
      await rent(8);
      final [one] = await warnings();
      expect(sayLine(one), 'shortfall 2 9h');
      expect(one.about, Day(2026, 3, 8));
      expect((one.of as AboutShortfall).currency.code, 'EUR');
      goTo(2, 10);
      expect(await warnings(shown: {one.id}), isEmpty);
      // Another day of the same want of money is no other warning.
      await earn(5000);
      await rent(5, 90000);
      await rent(6, 90000);
      goTo(3, 10);
      expect(await warnings(shown: {one.id}), isEmpty);
      goTo(4, 10);
      final after = await look(shown: {one.id});
      expect(after.over, isEmpty);
      expect((await reminders.open(one.id, now: now))?.currency, 'EUR');
    });

    test('stays in sight when its day moved before anything looked', () async {
      await rent(8);
      final [one] = await warnings();
      // It rang at 9:00, and nothing has told so yet.
      goTo(2, 10);
      await rent(5, 90000);
      await rent(6, 90000);
      final next = await look(shown: {one.id});
      expect(next.over, isEmpty);
      expect(next.waiting.where((one) => one.kind == .shortfall), isEmpty);
      goTo(3, 10);
      expect((await look(shown: {one.id})).over, isEmpty);
    });

    test('is still to come while the phone is late to show it', () async {
      await rent(8);
      final [one] = await warnings();
      goTo(2, 10);
      await rent(5, 90000);
      await rent(6, 90000);
      final next = await look(waiting: {one.id});
      expect(next.over, isEmpty);
      expect(
        [
          for (final row in await rows())
            if (row.notificationKind == 'NTF-005') row.id,
        ],
        [one.id],
      );
    });

    test('of tomorrow is said tomorrow morning', () async {
      await rent(2);
      final [one] = await warnings();
      expect(sayLine(one), 'shortfall 2 9h');
      // Someone looks before its hour.
      goTo(2, 7);
      final [still] = await warnings();
      expect((still.id, sayLine(still)), (one.id, 'shortfall 2 9h'));
      expect(
        [
          for (final one in await reminders.watchComing(() => now).first)
            if (one.reminder.kind == .shortfall) one.reminder.about,
        ],
        [Day(2026, 3, 2)],
      );
      goTo(2, 10);
      expect((await look(shown: {one.id})).over, isEmpty);
    });

    test('of tomorrow is said although another day was told', () async {
      await rent(5);
      final [first] = await warnings();
      goTo(2, 10);
      expect(await warnings(shown: {first.id}), isEmpty);
      await earn(120000);
      goTo(6, 12);
      expect((await look(shown: {first.id})).over, {first.id});
      await rent(7);
      final [second] = await warnings();
      expect(sayLine(second), 'shortfall 7 9h');
      goTo(7, 1);
      final [still] = await warnings();
      expect((still.id, sayLine(still)), (second.id, 'shortfall 7 9h'));
    });

    test('is not lost when its hour is moved to one that is gone', () async {
      await rent(2);
      final [one] = await warnings();
      goTo(2, 8, 30);
      await reminders.choose((
        rules: const ReminderRules(minute: 8 * 60),
        showsAmounts: false,
      ), now: now);
      for (var looks = 0; looks < 3; looks++) {
        final [late] = await warnings();
        expect((late.id, wall.of(late.at).day), (one.id, Day(2026, 3, 2)));
        expect(wall.of(late.at).minute, 8 * 60 + 32);
        final coming = await reminders.watchComing(() => now).first;
        expect(
          [
            for (final (:reminder, of: _) in coming)
              if (reminder.kind == .shortfall) reminder.at.day,
          ],
          [Day(2026, 3, 2)],
        );
      }
    });

    test('does not ring in quiet hours that were chosen since', () async {
      Future<void> at(int minute, {QuietHours quiet = const QuietHours()}) =>
          reminders.choose((
            rules: ReminderRules(minute: minute, quiet: quiet),
            showsAmounts: false,
          ), now: now);
      await rent(8);
      await at(21 * 60 + 30);
      goTo(2, 21, 10);
      expect(
        [for (final one in await warnings()) sayLine(one)],
        ['shortfall 2 21h'],
      );
      // Quiet begins earlier: its hour of today is inside.
      await at(21 * 60 + 30, quiet: const QuietHours(from: 21 * 60));
      expect(
        [for (final one in await warnings()) wall.of(one.at)],
        [(day: Day(2026, 3, 3), minute: 8 * 60)],
      );
    });

    test('comes at once when its hour of the evening before is gone', () async {
      Future<void> until(int hour) => reminders.choose((
        rules: ReminderRules(
          minute: 23 * 60,
          quiet: QuietHours(to: hour * 60),
        ),
        showsAmounts: false,
      ), now: now);
      await rent(2);
      await until(8);
      expect(sayLine((await warnings()).single), 'shortfall 2 8h');
      goTo(2, 7);
      await until(6);
      expect(
        [for (final one in await warnings()) wall.of(one.at)],
        [(day: Day(2026, 3, 2), minute: 7 * 60 + 2)],
      );
    });

    test(
      'that nothing is left of today for keeps to the hour chosen',
      () async {
        Future<void> at(int hour, {int from = 22}) => reminders.choose((
          rules: ReminderRules(
            minute: hour * 60,
            quiet: QuietHours(from: from * 60),
          ),
          showsAmounts: false,
        ), now: now);
        Future<void> holds(String said) async {
          for (var looks = 0; looks < 2; looks++) {
            expect([for (final one in await warnings()) sayLine(one)], [said]);
          }
          expect(
            [
              for (final (:reminder, of: _)
                  in await reminders.watchComing(() => now).first)
                if (reminder.kind == .shortfall)
                  '${reminder.at.day.day} ${reminder.at.minute ~/ 60}h',
            ],
            [said.substring('shortfall '.length)],
          );
        }

        await rent(8);
        await at(21);
        goTo(2, 20, 50);
        await warnings();
        await at(20, from: 20);
        await holds('shortfall 3 8h');
        await at(19, from: 20);
        await holds('shortfall 3 19h');
        // Planned for the end of the quiet hours, as its hour was: it follows.
        await at(8);
        await holds('shortfall 3 8h');
        goTo(2, 22, 35);
        await at(12);
        await holds('shortfall 3 12h');
        goTo(3, 1);
        await holds('shortfall 3 12h');
      },
    );

    test('is never in the quiet hours, and holds at each look', () async {
      final random = Random(11);
      await rent(9);
      var changes = 0;
      for (var round = 0; round < 250; round++) {
        goTo(1 + random.nextInt(9), random.nextInt(24), random.nextInt(60));
        final quiet = QuietHours(
          from: random.nextInt(1440),
          to: random.nextInt(1440),
        );
        if (random.nextBool()) {
          changes++;
          await reminders.choose((
            rules: ReminderRules(minute: random.nextInt(1440), quiet: quiet),
            showsAmounts: false,
          ), now: now);
        }
        final first = await look();
        final (:rules, showsAmounts: _) = await reminders.choices();
        for (final one in first.waiting) {
          final at = wall.of(one.at);
          expect(rules.quiet.after(at), at, reason: 'round $round');
          expect(one.at.isAfter(now), isTrue, reason: 'round $round');
        }
        List<(ReminderKind, DateTime)> plan(HandedOver all) => [
          for (final one in all.waiting) (one.kind, one.at),
        ];
        expect(plan(await look()), plan(first), reason: 'round $round');
        now = now.add(const Duration(seconds: 20));
        if (first.waiting.every((one) => one.at.isAfter(now))) {
          expect(plan(await look()), plan(first), reason: 'then $round');
        }
      }
      expect(changes, greaterThan(50));
    });

    test(
      'of today is not put off to tomorrow by an hour that is quiet',
      () async {
        await rent(8);
        await reminders.choose((
          rules: const ReminderRules(minute: 21 * 60),
          showsAmounts: false,
        ), now: now);
        goTo(2, 20, 30);
        await warnings();
        await reminders.choose((
          rules: const ReminderRules(minute: 23 * 60),
          showsAmounts: false,
        ), now: now);
        expect(
          [for (final one in await warnings()) wall.of(one.at)],
          // At 8 h it would have been said this morning: it is late.
          [(day: Day(2026, 3, 2), minute: 20 * 60 + 32)],
        );
      },
    );

    test('of today is not said tomorrow', () async {
      Future<void> at(int hour, {int from = 22}) => reminders.choose((
        rules: ReminderRules(
          minute: hour * 60,
          quiet: QuietHours(from: from * 60),
        ),
        showsAmounts: false,
      ), now: now);
      await rent(2);
      goTo(1, 22);
      await at(21);
      await warnings();
      goTo(2, 20, 50);
      expect(sayLine((await warnings()).single), 'shortfall 2 21h');
      await at(20, from: 20);
      for (var looks = 0; looks < 2; looks++) {
        expect([
          for (final (:reminder, of: _)
              in await reminders.watchComing(() => now).first)
            if (reminder.kind == .shortfall) reminder.at,
        ], isEmpty);
        expect(await warnings(), isEmpty);
      }
    });

    test('that is late stays so when its day becomes today', () async {
      const lunch = QuietHours(from: 12 * 60, to: 14 * 60);
      await rent(8);
      await reminders.choose((
        rules: const ReminderRules(minute: 15 * 60, quiet: lunch),
        showsAmounts: false,
      ), now: now);
      goTo(2, 13);
      await warnings();
      await reminders.choose((
        rules: const ReminderRules(minute: 11 * 60, quiet: lunch),
        showsAmounts: false,
      ), now: now);
      expect(
        [for (final one in await warnings()) wall.of(one.at)],
        [(day: Day(2026, 3, 2), minute: 14 * 60)],
      );
      goTo(2, 13, 20);
      // A purchase that puts the pocket below zero at once.
      await earn(-150000);
      for (var looks = 0; looks < 3; looks++) {
        expect(
          [for (final one in await warnings()) (one.about, wall.of(one.at))],
          [(Day(2026, 3, 2), (day: Day(2026, 3, 2), minute: 14 * 60))],
        );
      }
    });

    test('is not said of a day that is further, or not wanted', () async {
      await rent(12);
      expect(await warnings(), isEmpty);
      goTo(2, 12);
      expect(await warnings(), hasLength(1));
      await reminders.choose((
        rules: const ReminderRules(off: {.shortfall, .pace}),
        showsAmounts: false,
      ), now: now);
      expect(await warnings(), isEmpty);
    });

    test('goes away without a word when there is enough again', () async {
      await rent(8);
      final [one] = await warnings();
      await earn(50000);
      // Before its hour: it is never shown.
      expect(await warnings(), isEmpty);
      expect([
        for (final row in await rows())
          if (row.notificationKind == 'NTF-005') row,
      ], isEmpty);
      await rent(9, 60000);
      final [other] = await warnings();
      goTo(2, 10);
      await look(shown: {other.id});
      await earn(90000);
      // In sight: taken back.
      expect((await look(shown: {other.id})).over, {other.id});
      expect(one.id, isNot(other.id));
    });

    test('is among what is to come, and not among the missed', () async {
      await rent(8);
      Future<List<ReminderKind>> coming() async => [
        for (final one in await reminders.watchComing(() => now).first)
          if (one.reminder.kind == .shortfall) one.reminder.kind,
      ];
      expect(await coming(), hasLength(1));
      await look();
      goTo(3, 10);
      await look();
      expect(await coming(), isEmpty);
      expect([
        for (final one in await reminders.watchMissed(Day(2026, 3, 3)).first)
          one.kind,
      ], isNot(contains(ReminderKind.shortfall)));
    });
  });
}
