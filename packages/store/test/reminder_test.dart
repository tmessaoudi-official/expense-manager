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

  Agreed agreed(int day, {String payee = 'Énergie', Trial? trial}) => (
    first: Day(2026, 3, day),
    recurrence: Yearly(month: 3, day: day),
    price: Money(8000, Currency.of('EUR')),
    accountId: bank,
    toAccountId: null,
    payee: payee,
    isAmountVariable: false,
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
  }) async => (await store.series.create(
    (
      kind: kind,
      name: null,
      categoryId: null,
      isAutopay: isAutopay,
      noticeDays: noticeDays,
      commitmentEndsOn: null,
      plannedEndOn: plannedEndOn,
      isReminderOn: true,
      leadDays: 3,
    ),
    agreed(day, payee: payee, trial: trial),
    change(),
  )).id;

  Future<HandedOver> look({
    Set<String> waiting = const {},
    Set<String> shown = const {},
    bool wasAllowed = true,
  }) => reminders.settle((
    waiting: waiting,
    shown: shown,
    wasAllowed: wasAllowed,
  ), change());

  Future<List<HandedReminder>> settle({
    Set<String> waiting = const {},
    bool wasAllowed = true,
  }) async => (await look(waiting: waiting, wasAllowed: wasAllowed)).waiting;

  String line(HandedReminder one) {
    final (:day, :minute) = wall.of(one.at);
    return '${one.kind.name} ${day.day} ${minute ~/ 60}h';
  }

  List<String> said(List<HandedReminder> all) => [
    for (final one in all) line(one),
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
    expect(await states(), ['3 delivered']);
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
    // The phone was not allowed to show any.
    await settle(wasAllowed: false);
    Future<List<String?>> missed() async => [
      for (final one in await reminders.watchMissed(Day(2026, 3, 7)).first)
        one.of.payee,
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
    await settle(wasAllowed: false);
    expect(await missed(), isEmpty);
  });

  test('the one that the user came by is opened, and stays so', () async {
    final id = await bill(10);
    final [first, ...] = await settle();
    goTo(7, 12);
    expect(await reminders.open(first.id, now: now), (
      kind: ReminderKind.due,
      seriesId: id,
      about: Day(2026, 3, 10),
    ));
    await settle();
    expect(await states(), ['3 opened', '0 scheduled', '0 scheduled']);
    expect(await reminders.open(changeAt(1).newId(), now: now), isNull);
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
    await reminders.putOff(id, Day(2026, 3, 10), until: null, change: change());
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
        off: {ReminderKind.missed},
      ),
      showsAmounts: true,
    ), now: now);
    final (:rules, :showsAmounts) = await reminders.choices();
    expect(
      (rules.minute, rules.quiet.from, rules.quiet.to, showsAmounts),
      (1350, 1320, 420, true),
    );
    expect(rules.off, {ReminderKind.missed});
    expect(said(await settle()), ['due 8 7h', 'due 11 7h']);
    // As it ships, nothing is kept.
    await reminders.choose((
      rules: const ReminderRules(),
      showsAmounts: false,
    ), now: now);
    expect(await db.select(db.settingTable).get(), isEmpty);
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
    await settle(wasAllowed: false);
    Stream<List<MissedReminder>> missed() =>
        reminders.watchMissed(Day(2026, 3, 17));
    final [one] = await missed().first;
    expect(one.kind, ReminderKind.missed);
    expect(one.ids, hasLength(3));
    await reminders.close(one.ids, now: now);
    expect(await missed().first, isEmpty);
  });

  test('what became of one is kept for a year or so', () async {
    await bill(10);
    await settle();
    now = DateTime.utc(2027, 2);
    await settle();
    expect((await rows()).first.state, PlannedState.delivered);
    now = DateTime.utc(2027, 6);
    await settle();
    expect((await rows()).where((row) => row.aboutOn.year == 2026), isEmpty);
  });
}
