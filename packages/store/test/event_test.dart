import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
Money _euros(int minor) => Money(minor, _eur);
Money _dinars(int minor) => Money(minor, _tnd);

/// `LED-021`. Today is Tuesday 22 December 2026.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late StoreDatabase db;
  late Store store;
  late String paris;
  late String tunis;
  late List<String> categories;
  var minute = 0;
  Change change() => changeAt(++minute);
  Day on(int days) => today.addDays(days);

  Future<String> account(String name, Currency currency) => store.accounts.save(
    Account(
      name: name,
      type: .current,
      country: currency == _eur ? 'FR' : 'TN',
      opening: Money(100000000, currency),
      openingDay: Day(2026, 1, 1),
    ),
    change(),
  );

  setUp(() async {
    minute = 0;
    db = StoreDatabase(memory());
    addTearDown(db.close);
    store = Store(db);
    await store.identity.createOwner(owner, change());
    paris = await account('Paris', _eur);
    tunis = await account('Tunis', _tnd);
    categories = [
      for (final one in await store.categories.watch().first)
        if (one.parentId == null && one.kind == CategoryKind.expense) one.id!,
    ].take(2).toList();
  });

  EventFacts trip({
    String name = 'Djerba',
    int first = -3,
    int last = 12,
    Currency? currency,
    Money? planned,
    bool isOutOfUsual = true,
    bool isProposed = true,
  }) => (
    name: name,
    kind: .trip,
    first: on(first),
    last: on(last),
    currency: currency ?? _eur,
    planned: planned,
    isOutOfUsual: isOutOfUsual,
    isProposed: isProposed,
  );

  Future<InEvent> event([EventFacts? facts]) async {
    final id = await store.events.save(facts ?? trip(), change());
    return (await store.events.all()).singleWhere((e) => e.id == id).inEntry;
  }

  Future<Payment> read(String id) async =>
      (await store.entries.read(id))! as Payment;

  Future<String> pay(
    int days,
    Money amount, {
    InEvent? event,
    String? payee,
    String? category,
    List<Fee> fees = const [],
    String? note,
  }) async => (await store.entries.save([
    Payment(
      accountId: amount.currency == _eur ? paris : tunis,
      day: on(days),
      amount: amount,
      splits: [
        Split(
          amount: amount,
          categoryId: category,
          source: category == null ? .none : .user,
        ),
      ],
      payee: payee,
      fees: fees,
      event: event,
      note: note,
    ),
  ], change())).single;

  /// Dinars for one euro.
  Future<void> rate(int day, String units) => store.rates.keep([
    DatedRate(
      day: on(day),
      rate: FxRate(
        base: _eur,
        quote: _tnd,
        value: Decimal.parse(units),
        day: on(day),
        provider: .bct,
      ),
    ),
  ], change());

  Future<EventSpent> spent(InEvent of) async =>
      (await store.events.watchSpent(today).first).singleWhere(
        (one) => one.event.id == of.id,
      );

  test('an event is kept as it was said, and changed', () async {
    final facts = trip(planned: _euros(90000), isProposed: false);
    final id = await store.events.save(facts, change());
    expect((await store.events.watch().first).single.facts, facts);
    final other = (
      name: '  Mariage ',
      kind: EventKind.party,
      first: on(1),
      last: on(1),
      currency: _tnd,
      planned: null,
      isOutOfUsual: false,
      isProposed: true,
    );
    expect(await store.events.save(other, change(), id: id), id);
    final kept = (await store.events.all()).single.facts;
    expect(
      (kept.name, kept.kind, kept.currency),
      ('Mariage', other.kind, _tnd),
    );
    expect((kept.planned, kept.isOutOfUsual), (null, false));
  });

  test('what no event can be is refused', () async {
    for (final facts in [
      trip(name: ' '),
      trip(first: 2, last: 1),
      trip(planned: _euros(0)),
      trip(planned: _dinars(5)),
    ]) {
      await expectLater(
        store.events.save(facts, change()),
        throwsArgumentError,
      );
    }
    await expectLater(
      store.events.save(trip(), change(), id: 'nobody'),
      throwsArgumentError,
    );
    expect(await store.events.all(), isEmpty);
  });

  test(
    'of a day, the event that began last, then the one written last',
    () async {
      await event(trip(name: 'Long', first: -30, last: 30));
      await event(trip(name: 'First'));
      await event(trip(name: 'Second'));
      await event(trip(name: 'Over', first: -2, last: -1));
      final all = await store.events.all();
      expect(
        [for (final one in all) one.facts.name],
        ['Over', 'Second', 'First', 'Long'],
      );
      String? of(int day) => eventOn(on(day), all)?.facts.name;
      expect(of(0), 'Second');
      expect(of(-1), 'Over');
      expect(of(-3), 'Second');
      expect(of(13), 'Long');
      expect(of(31), isNull);
      expect(all.first.daysFrom(on(0)), 1);
      expect(all.first.daysFrom(on(-2)), 0);
      expect(all.first.daysFrom(on(-5)), 3);
    },
  );

  group('an expense', () {
    test(
      'is in the event it was saved with, and its mark is its own',
      () async {
        final djerba = await event();
        final id = await pay(-1, _euros(-2000), event: djerba);
        final kept = await read(id);
        expect(kept.event, djerba);
        expect((kept.isOccasional, kept.isOutOfUsual), (false, true));
        await store.events.save(
          trip(isOutOfUsual: false),
          change(),
          id: djerba.id,
        );
        expect((await read(id)).isOutOfUsual, isFalse);
      },
    );

    test('only an expense has one, and no fee', () async {
      final djerba = await event();
      final income = await pay(-1, _euros(2000), event: djerba);
      expect((await read(income)).event, isNull);
      await pay(
        -1,
        _euros(-2000),
        event: djerba,
        fees: [Fee(accountId: paris, amount: _euros(120))],
      );
      final rows = await db
          .customSelect(
            'SELECT count(*) AS n FROM "transaction" '
            'WHERE event_id IS NOT NULL',
          )
          .getSingle();
      expect(rows.read<int>('n'), 1);
      expect((await spent(djerba)).cost.spent, _euros(2120));
    });

    test(
      'that becomes an income leaves it, and the undo brings it back',
      () async {
        final djerba = await event();
        final id = await pay(-1, _euros(-2000), event: djerba);
        final before = await read(id);
        await store.entries.save([
          Payment(
            id: id,
            accountId: paris,
            day: on(-1),
            amount: _euros(2000),
            splits: [Split(amount: _euros(2000))],
            event: djerba,
          ),
        ], change());
        expect((await read(id)).event, isNull);
        expect((await spent(djerba)).expenses, 0);
        await store.entries.save([before], change());
        expect((await read(id)).event, djerba);
      },
    );
  });

  test(
    'a deleted event leaves its expenses, and comes back with them',
    () async {
      final djerba = await event();
      final id = await pay(-1, _euros(-2000), event: djerba);
      final other = await pay(-1, _euros(-500), event: djerba);
      await store.events.delete(djerba.id, change());
      expect(await store.events.all(), isEmpty);
      expect((await read(id)).event, isNull);
      expect((await read(id)).isOutOfUsual, isFalse);
      // One is changed meanwhile, the other is put in another event.
      final sfax = await event(trip(name: 'Sfax'));
      await store.entries.save([(await read(id))], change());
      await store.events.put({other: sfax.id}, change());
      await store.events.bringBack(djerba.id, change());
      expect((await read(id)).event, djerba);
      expect((await read(other)).event, sfax);
    },
  );

  group('putting expenses in an event', () {
    test('changes nothing else, and is undone', () async {
      final djerba = await event();
      final sfax = await event(trip(name: 'Sfax'));
      final one = await pay(-1, _euros(-2000), note: 'n');
      final two = await pay(-1, _euros(-500), event: sfax);
      final income = await pay(-1, _euros(500));
      final before = await store.events.put({
        one: djerba.id,
        two: djerba.id,
        income: djerba.id,
        'nobody': djerba.id,
      }, change());
      expect(before, {one: null, two: sfax.id});
      expect((await read(one)).event, djerba);
      expect((await read(one)).note, 'n');
      expect((await read(two)).event, djerba);
      expect((await read(income)).event, isNull);
      await store.events.put(before, change());
      expect((await read(one)).event, isNull);
      expect((await read(two)).event, sfax);
    });

    test('is done to a reconciled one too', () async {
      final djerba = await event();
      final id = await pay(-1, _euros(-2000));
      await db.customStatement(
        'UPDATE "transaction" SET status = \'reconciled\' WHERE id = ?',
        [id],
      );
      await store.events.put({id: djerba.id}, change());
      final row = await read(id);
      expect((row.event, row.status), (djerba, EntryStatus.reconciled));
    });
  });

  group('the expenses of its dates that are in none', () {
    Future<Set<String>> leftOut(InEvent of) async => {
      for (final one
          in await store.events.watchLeftOut(of.id, today: today).first)
        one.id!,
    };

    test('are those of no event, and no bill', () async {
      final djerba = await event(trip(last: 2));
      final sfax = await event(trip(name: 'Sfax'));
      final free = await pay(-3, _euros(-2000));
      final later = await pay(2, _euros(-2000));
      await pay(-4, _euros(-2000));
      await pay(3, _euros(-2000));
      await pay(-1, _euros(2000));
      await pay(-1, _euros(-100), event: djerba);
      final inOther = await pay(-1, _euros(-100), event: sfax);
      final bill = await pay(-1, _euros(-7000), payee: 'Énergie');
      expect(await leftOut(djerba), {free, later, bill});
      // It settles a date by itself.
      await store.series.create(
        (
          kind: SeriesKind.bill,
          name: null,
          categoryId: null,
          isAutopay: true,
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
          first: on(-1),
          recurrence: Monthly(day: on(-1).day),
          price: _euros(7000),
          accountId: paris,
          toAccountId: null,
          payee: 'Énergie',
          isAmountVariable: false,
          careful: null,
          isChargeUnknown: false,
          trial: null,
        ),
        change(),
      );
      expect(await leftOut(djerba), {free, later});
      await store.events.delete(sfax.id, change());
      expect(await leftOut(djerba), {free, later, inOther});
      expect(await leftOut(sfax), isEmpty);
    });
  });

  group('what it cost', () {
    setUp(() async {
      await rate(-3, '3.3');
      await rate(-1, '3.4');
    });

    test('is in its currency, of what is there and of what comes', () async {
      final djerba = await event(trip(planned: _euros(90000)));
      await pay(-3, _dinars(-330000), event: djerba, category: categories[0]);
      await pay(-1, _dinars(-340000), event: djerba, category: categories[1]);
      await pay(0, _euros(-5000), event: djerba, category: categories[0]);
      await pay(4, _euros(-3000), event: djerba);
      await pay(0, _euros(-99900));
      final found = await spent(djerba);
      expect(found.expenses, 4);
      expect(found.cost.spent, _euros(25000));
      expect(found.cost.coming, _euros(3000));
      expect(found.cost.left, _euros(62000));
      expect(found.cost.byCategory, {
        categories[0]: _euros(15000),
        categories[1]: _euros(10000),
      });
      expect(found.cost.paid, [_dinars(670000), _euros(5000)]);
      expect(found.cost.withoutRate, isEmpty);
    });

    test('without what came back of it', () async {
      final djerba = await event();
      final hotel = await pay(-3, _euros(-10000), event: djerba);
      final back = await pay(-1, _euros(4000));
      await store.repayments.link(hotel, back, change());
      final found = await spent(djerba);
      expect((found.cost.spent, found.expenses), (_euros(6000), 1));
    });

    test('says what no rate is known for, and asks for the rate', () async {
      final djerba = await event();
      await pay(-3, _euros(-1000), event: djerba);
      final early = await pay(-60, _dinars(-5000), event: djerba);
      final found = await spent(djerba);
      expect(found.cost.withoutRate, {early});
      expect(found.cost.spent, _euros(1000));
    });

    test('follows a rate that comes later', () async {
      final djerba = await event();
      await pay(-5, _dinars(-330000), event: djerba);
      final seen = <Money>[];
      final listening = store.events
          .watchSpent(today)
          .listen((all) => seen.add(all.single.cost.spent));
      await pumpEventQueue();
      await rate(-5, '3.3');
      await pumpEventQueue();
      await listening.cancel();
      expect((seen.first, seen.last), (_euros(0), _euros(10000)));
    });
  });

  group('out of what is usual', () {
    test('no limit counts it once the user said so of them', () async {
      final key = (
        categoryId: categories[0],
        currency: _eur,
        span: LimitSpan.period,
      );
      await store.budgets.save(
        key,
        amount: _euros(50000),
        // The first of December.
        from: on(-21),
        change: change(),
      );
      final djerba = await event();
      await pay(-1, _euros(-9000), category: categories[0], event: djerba);
      await pay(-1, _euros(-1000), category: categories[0]);
      Future<Money> counted({required bool isWithout}) async =>
          (await store.budgets
                  .watch(
                    on: today,
                    today: today,
                    isWithoutOccasional: isWithout,
                  )
                  .first)
              .lines
              .single
              .state
              .spent;
      expect(await counted(isWithout: false), _euros(10000));
      expect(await counted(isWithout: true), _euros(1000));
      await store.events.save(
        trip(isOutOfUsual: false),
        change(),
        id: djerba.id,
      );
      expect(await counted(isWithout: true), _euros(10000));
      await store.events.save(trip(), change(), id: djerba.id);
      await store.events.delete(djerba.id, change());
      expect(await counted(isWithout: true), _euros(10000));
    });

    test('a usual week is made of the weeks before a long trip', () async {
      // Sixteen weeks of 100,00, and nine in a trip, of 900,00 each.
      final trip9 = await event(trip(first: -62, last: 0));
      for (var week = 0; week < 25; week++) {
        final isAway = week < 9;
        for (var day = 1; day <= 4; day++) {
          await pay(
            -(week * 7 + day),
            _euros(isAway ? -22500 : -2500),
            event: isAway ? trip9 : null,
            // A fee is no purchase made elsewhere.
            fees: [if (isAway) Fee(accountId: paris, amount: _euros(100))],
          );
        }
      }
      Future<Week> week() async =>
          (await store.foresight.on(today))
              .singleWhere((one) => one.safe.balance.currency == _eur)
              .horizon
              .week;
      final usual = await week() as UsualWeek;
      expect((usual.typical, usual.weeks), (_euros(10000), 8));
      await store.events.delete(trip9.id, change());
      expect((await week() as UsualWeek).typical, _euros(90400));
    });
  });

  group('weeks away are not weeks in which little was bought', () {
    /// Null when too little is known.
    Future<(Money, int)?> typical() async {
      final week = (await store.foresight.on(today))
          .singleWhere((one) => one.safe.balance.currency == _eur)
          .horizon
          .week;
      return week is UsualWeek ? (week.typical, week.weeks) : null;
    }

    // Sixteen weeks of 100,00, and six on a trip.
    Future<InEvent> sixWeeksAway(
      Future<void> Function(int, InEvent) buy,
    ) async {
      final away = await event(trip(first: -41, last: 0));
      for (var week = 0; week < 22; week++) {
        for (var day = 1; day <= 4; day++) {
          final at = -(week * 7 + day);
          if (week < 6) {
            await buy(at, away);
          } else {
            await pay(at, _euros(-2500));
          }
        }
      }
      return away;
    }

    test('when they were paid from an account in dinars', () async {
      final away = await sixWeeksAway(
        (at, away) => pay(at, _dinars(-40000), event: away),
      );
      expect(await typical(), (_euros(10000), 8));
      await store.events.delete(away.id, change());
      // Nothing says that the user was away.
      expect(await typical(), isNull);
    });

    test('when they were paid from savings', () async {
      final savings = await store.accounts.save(
        Account(
          name: 'Livret',
          type: .savings,
          country: 'FR',
          opening: _euros(10000000),
          openingDay: Day(2026, 1, 1),
          isOnBudget: false,
        ),
        change(),
      );
      await sixWeeksAway(
        (at, away) => store.entries.save([
          Payment(
            accountId: savings,
            day: on(at),
            amount: _euros(-4000),
            splits: [Split(amount: _euros(-4000))],
            event: away,
          ),
        ], change()),
      );
      expect(await typical(), (_euros(10000), 8));
    });
  });

  test('a search finds it by its name, and those of one event', () async {
    final djerba = await event(trip(name: 'Été à Djerba'));
    final id = await pay(-1, _euros(-2000), event: djerba);
    final named = await pay(-1, _euros(-100), payee: 'Djerba Phone');
    await pay(-1, _euros(-300));
    Future<Set<String>> found(EntryFilter filter) async => {
      for (final one
          in (await store.entries.watchFound(filter, limit: 50).first).entries)
        one.id!,
    };
    expect(await found(const EntryFilter(text: 'djerba')), {id, named});
    expect(await found(const EntryFilter(text: 'ete')), {id});
    expect(await found(EntryFilter(eventId: djerba.id)), {id});
    await store.events.delete(djerba.id, change());
    expect(await found(const EntryFilter(text: 'djerba')), {named});
    expect(await found(EntryFilter(eventId: djerba.id)), isEmpty);
  });

  test('an expense of an event is offered as no side of a transfer', () async {
    final djerba = await event();
    final out = await pay(-1, _euros(-20000));
    final inTunis = await account('Livret', _eur);
    await store.entries.save([
      Payment(
        accountId: inTunis,
        day: on(-1),
        amount: _euros(20000),
        splits: [Split(amount: _euros(20000))],
      ),
    ], change());
    expect(await store.transfers.watchProposed().first, hasLength(1));
    await store.events.put({out: djerba.id}, change());
    expect(await store.transfers.watchProposed().first, isEmpty);
  });

  // The event is deleted, its expense turns out to be one side of a transfer,
  // and the event is brought back.
  test('a transfer is in no event, nor is what came in', () async {
    final djerba = await event();
    final savings = await account('Livret', _eur);
    final out = await pay(-1, _euros(-20000), event: djerba);
    final came = (await store.entries.save([
      Payment(
        accountId: savings,
        day: on(-1),
        amount: _euros(20000),
        splits: [Split(amount: _euros(20000))],
      ),
    ], change())).single;
    await store.events.delete(djerba.id, change());
    final two = (await store.transfers.watchProposed().first).single;
    expect(await store.transfers.join(two, change()), isTrue);
    await store.events.bringBack(djerba.id, change());
    final named = await store.entries
        .watchFound(const EntryFilter(text: 'djerba'), limit: 9)
        .first;
    expect(named.entries, isEmpty);

    Transfer transfer(String from, String to) => Transfer(
      id: out,
      fromId: from,
      toId: to,
      day: on(-1),
      sent: _euros(20000),
      received: _euros(20000),
      fees: [Fee(accountId: paris, amount: _euros(150))],
    );
    await store.entries.save([transfer(paris, savings)], change());
    const december = Month(2026, 12);
    final month = await store.months
        .watch(first: december, last: december, until: today)
        .first;
    final euros = month.results[(december, 'EUR')]!;
    expect(euros.all.moneyOut, _euros(150));
    expect(euros.occasional, _euros(0));
    final found = await store.entries
        .watchFound(EntryFilter(eventId: djerba.id), limit: 9)
        .first;
    expect(found.entries, isEmpty);

    await store.entries.save([transfer(savings, paris)], change());
    await store.transfers.part(came, change());
    expect((await read(out)).amount, _euros(20000));
    expect((await read(out)).event, isNull);
    final row = await db
        .customSelect(
          'SELECT event_id FROM "transaction" WHERE id = ?',
          variables: [Variable(out)],
        )
        .getSingle();
    expect(row.data['event_id'], isNull);
  });

  group('a stay abroad', () {
    Future<Stay?> stay() => store.events.watchStay(today).first;
    Future<void> usually() async {
      for (var day = 20; day < 45; day++) {
        await pay(-day, _euros(-1000));
      }
    }

    Future<List<String>> abroad() async => [
      for (final day in [6, 5, 4, 2, 1]) await pay(-day, _dinars(-10000)),
    ];

    test('is noticed, until an event holds it', () async {
      await usually();
      expect(await stay(), isNull);
      await abroad();
      final found = (await stay())!;
      expect((found.currency, found.usual), ('TND', 'EUR'));
      expect((found.first, found.last), (on(-6), on(-1)));
      await event(trip(first: -6, last: 3));
      expect(await stay(), isNull);
    });

    test('is made of no bill', () async {
      await usually();
      final ids = await abroad();
      await store.series.create(
        (
          kind: SeriesKind.bill,
          name: 'Loyer',
          categoryId: null,
          isAutopay: true,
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
          first: on(-1),
          recurrence: Monthly(day: on(-1).day),
          price: _dinars(10000),
          accountId: tunis,
          toAccountId: null,
          payee: 'Dar El Marsa',
          isAmountVariable: false,
          careful: null,
          isChargeUnknown: false,
          trial: null,
        ),
        change(),
      );
      final series = (await store.series.all(today)).single;
      await store.series.link(series.series.id, on(-1), ids.last, change());
      expect(await stay(), isNull);
    });
  });
}
