import 'package:drift/native.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
Money _euros(int minor) => Money(minor, _eur);

/// What is ahead, as the ledger tells it (`FOR-001`, `FOR-002`). Today is
/// Tuesday 22 December 2026.
void main() {
  late StoreDatabase db;
  late Store store;
  late String bank;
  var minute = 0;
  Change change() => changeAt(++minute);
  Day on(int days) => today.addDays(days);

  Future<String> account(
    Money opening, {
    String name = 'Banque',
    AccountType type = .current,
    bool isOnBudget = true,
  }) => store.accounts.save(
    Account(
      name: name,
      type: type,
      country: 'FR',
      opening: opening,
      openingDay: Day(2026, 1, 1),
      isOnBudget: isOnBudget,
    ),
    change(),
  );

  Future<String> pay(
    int days,
    Money amount, {
    String? from,
    String? payee,
    bool isOccasional = false,
    InEvent? event,
  }) async => (await store.entries.save([
    Payment(
      accountId: from ?? bank,
      day: on(days),
      amount: amount,
      splits: [Split(amount: amount)],
      payee: payee,
      isOccasional: isOccasional,
      event: event,
    ),
  ], change())).single;

  Future<String> plan(
    int days,
    Money price, {
    SeriesKind kind = .bill,
    String? payee = 'Énergie',
    String? from,
    String? to,
    bool isCountedOn = true,
  }) async => (await store.series.create(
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
      first: on(days),
      recurrence: Yearly(month: on(days).month, day: on(days).day),
      price: price,
      accountId: from ?? bank,
      toAccountId: to,
      payee: to == null ? payee : null,
      isAmountVariable: false,
      careful: null,
      isChargeUnknown: false,
      trial: null,
    ),
    change(),
  )).id;

  Future<PocketAhead> pocket([Currency? currency]) async =>
      (await store.foresight.on(today)).singleWhere(
        (one) => one.safe.balance.currency.code == (currency ?? _eur).code,
      );

  setUp(() async {
    db = StoreDatabase(NativeDatabase.memory());
    store = Store(db);
    addTearDown(store.close);
    minute = 0;
    await store.identity.createOwner(owner, change());
    bank = await account(_euros(100000));
  });

  test('no account, no pocket', () async {
    await store.accounts.archive(bank, change());
    expect(await store.foresight.on(today), isEmpty);
  });

  test('bills until the next income are taken off, by hand', () async {
    final bill = await plan(4, _euros(60000));
    await plan(12, _euros(5000), payee: 'Eau');
    await plan(10, _euros(200000), kind: .income, payee: 'Employeur');
    final PocketAhead(:safe, :horizon) = await pocket();
    // 1000 - 600. The other one is after the income.
    expect(safe.safe, _euros(40000));
    expect((safe.days, safe.perDay), (10, _euros(4000)));
    expect(safe.taken.single.date?.price, _euros(60000));
    expect(safe.taken.single.seriesId, bill);
    expect(horizon.week, isA<Learning>());
    expect(horizon.lowPoint.day, on(4));
    expect(horizon.lowPoint.expected, _euros(40000));
    expect(horizon.days.last.expected, _euros(235000));
  });

  test('an income nobody counts on is told, and changes nothing', () async {
    await plan(
      10,
      _euros(200000),
      kind: .income,
      payee: 'Employeur',
      isCountedOn: false,
    );
    final PocketAhead(:safe, :horizon) = await pocket();
    expect((safe.income, safe.days), (null, 30));
    expect(horizon.days.last.expected, _euros(100000));
    expect(horizon.flows.single.kind, FlowKind.otherIncome);
  });

  test('what was paid is not taken off again', () async {
    final id = await plan(2, _euros(60000));
    await store.series.pay(id, on(2), on: today, change: change());
    final PocketAhead(:safe) = await pocket();
    expect((safe.balance, safe.safe), (_euros(40000), _euros(40000)));
    // It was planned: it is not a purchase of today.
    expect(safe.leftToday, safe.perDay);
  });

  test('a purchase of today is off the money of today', () async {
    await pay(0, _euros(-1000));
    await pay(0, _euros(-500), isOccasional: true);
    final PocketAhead(:safe) = await pocket();
    // 1000 for 30 days, and 15 are gone.
    expect(safe.perDay, _euros(3333));
    expect(safe.leftToday, _euros(1833));
  });

  test('what is put aside is not counted', () async {
    final said = <Money>[];
    final watched = store.foresight
        .watch(today)
        .listen((all) => said.add(all.single.safe.safe));
    addTearDown(watched.cancel);
    await pumpEventQueue();
    await store.foresight.keepAside(_euros(30000), change());
    await pumpEventQueue();
    expect(said, [_euros(100000), _euros(70000)]);
    expect((await pocket()).safe.buffer, _euros(30000));
    await expectLater(
      store.foresight.keepAside(Money(1, Currency.of('USD')), change()),
      throwsStateError,
    );
    expect(
      () => store.foresight.keepAside(_euros(-1), change()),
      throwsArgumentError,
    );
  });

  group('the savings', () {
    late String savings;
    setUp(() async {
      savings = await account(
        _euros(500000),
        name: 'Épargne',
        type: .savings,
        isOnBudget: false,
      );
    });

    test('are not in the pocket, and what goes there leaves', () async {
      await plan(3, _euros(20000), kind: .transfer, to: savings);
      final PocketAhead(:safe, :horizon) = await pocket();
      expect(safe.balance, _euros(100000));
      expect(safe.safe, _euros(80000));
      expect(horizon.lowPoint.expected, _euros(80000));
    });

    test('are spent without touching a usual week', () async {
      await pay(0, _euros(-7000), from: savings);
      final PocketAhead(:safe) = await pocket();
      expect(safe.leftToday, safe.perDay);
    });
  });

  test('a series of a closed account is not waited for', () async {
    final other = await account(_euros(0), name: 'Autre');
    await plan(3, _euros(20000), from: other);
    expect((await pocket()).safe.safe, _euros(80000));
    await store.accounts.archive(other, change());
    expect((await pocket()).safe.safe, _euros(100000));
  });

  group('what the user dated in the days to come', () {
    test('is not in the balance, and is expected', () async {
      final id = await pay(5, _euros(-30000), payee: 'Voyage');
      await pay(8, _euros(150000), payee: 'Vente');
      final PocketAhead(:safe, :horizon) = await pocket();
      expect(safe.balance, _euros(100000));
      expect((safe.safe, safe.days), (_euros(70000), 8));
      expect(safe.taken.single.entryId, id);
      expect(horizon.days.last.expected, _euros(220000));
    });

    test('inside the pocket changes nothing', () async {
      final cash = await account(_euros(0), name: 'Espèces', type: .cash);
      await store.entries.save([
        Transfer(
          fromId: bank,
          toId: cash,
          day: on(5),
          sent: _euros(30000),
          received: _euros(30000),
        ),
      ], change());
      expect((await pocket()).safe.safe, _euros(100000));
    });

    for (final (counted, safe, taken) in [
      ('both', 96800, [-2500, -700]),
      ('the card', 7500, [-2500]),
      ('the other one', 99300, [-700]),
    ]) {
      test('and two accounts pay takes from each its part: $counted', () async {
        Future<String> one(String name, int held, {required bool isIn}) =>
            account(_euros(held), name: name, isOnBudget: isIn);
        final card = await one('Carte', 0, isIn: counted != 'the other one');
        final other = await one('Autre', 0, isIn: counted != 'the card');
        await store.accounts.archive(bank, change());
        await store.entries.save([
          for (final (id, held) in [
            (card, counted == 'both' ? 50000 : 10000),
            (other, counted == 'both' ? 50000 : 100000),
          ])
            Payment(
              accountId: id,
              day: today,
              amount: _euros(held),
              splits: [Split(amount: _euros(held))],
            ),
          Payment(
            accountId: card,
            day: on(1),
            amount: _euros(-3200),
            splits: [Split(amount: _euros(-3200))],
            payee: 'Midi',
            cover: (accountId: other, amount: _euros(700)),
          ),
        ], change());
        final PocketAhead(safe: found, :horizon) = await pocket();
        expect(found.safe.minor, safe);
        expect([
          for (final one in found.taken) -one.amount!.minor,
        ], unorderedEquals(taken));
        expect(horizon.days.last.expected.minor, safe);
      });
    }

    test('that left and has not arrived comes back in its day', () async {
      final other = await account(_euros(0), name: 'Autre banque');
      await store.entries.save([
        Transfer(
          fromId: bank,
          toId: other,
          day: today,
          arrivalDay: on(2),
          sent: _euros(80000),
          received: _euros(80000),
        ),
      ], change());
      final PocketAhead(safe: found, :horizon) = await pocket();
      expect(found.safe, _euros(20000));
      expect(found.moves.single.amount, _euros(80000));
      expect(horizon.days[1].expected, _euros(20000));
      expect(horizon.days[2].expected, _euros(100000));
    });

    test('that has yet to leave is missed until it arrives', () async {
      final other = await account(_euros(0), name: 'Autre banque');
      await store.entries.save([
        Transfer(
          fromId: bank,
          toId: other,
          day: on(1),
          arrivalDay: on(3),
          sent: _euros(80000),
          received: _euros(80000),
        ),
      ], change());
      await plan(2, _euros(90000));
      final PocketAhead(safe: found, :horizon) = await pocket();
      expect(
        [for (final one in horizon.days.take(4)) one.expected.minor],
        [100000, 20000, -70000, 10000],
      );
      // Once it arrived, nothing changed.
      expect(found.safe, _euros(10000));
      expect(found.moves, isEmpty);
    });

    test('that arrived before it leaves is in the balance twice', () async {
      final other = await account(_euros(0), name: 'Autre banque');
      await store.entries.save([
        Transfer(
          fromId: bank,
          toId: other,
          day: on(1),
          arrivalDay: today,
          sent: _euros(80000),
          received: _euros(80000),
        ),
      ], change());
      final PocketAhead(safe: found, :horizon) = await pocket();
      expect(found.balance, _euros(180000));
      expect(found.safe, _euros(100000));
      expect(horizon.days[1].expected, _euros(100000));
    });

    test('that settles a bill is counted once', () async {
      final bill = await plan(5, _euros(30000));
      final id = await pay(5, _euros(-31000), payee: 'Énergie');
      await store.series.link(bill, on(5), id, change());
      expect((await pocket()).safe.safe, _euros(69000));
    });
  });

  group('two currencies', () {
    setUp(() async {
      await account(Money(200000, _tnd), name: 'Dinars');
    });

    test('are two pockets, the one that goes short first', () async {
      await plan(
        3,
        Money(250000, _tnd),
        from: (await store.accounts.watch().first).last.id,
      );
      final all = await store.foresight.on(today);
      expect(
        [for (final one in all) one.safe.balance.currency.code],
        ['TND', 'EUR'],
      );
      expect(all.first.safe.state, SafeState.short);
      expect(all.first.horizon.state, HorizonState.shortfall);
      expect(all.last.safe.state, SafeState.calm);
    });

    test('a price in the other one takes the rate of the day', () async {
      await plan(3, Money(33000, _tnd));
      expect((await pocket()).safe.withoutRate, hasLength(1));
      expect((await pocket()).safe.safe, _euros(100000));
      await store.rates.keep([
        DatedRate(
          day: Day(2026, 12, 21),
          rate: FxRate(
            base: _eur,
            quote: _tnd,
            value: Decimal.parse('3.3'),
            day: Day(2026, 12, 21),
            provider: .bct,
          ),
        ),
      ], change());
      final PocketAhead(:safe) = await pocket();
      expect(safe.withoutRate, isEmpty);
      expect(safe.safe, _euros(99000));
      expect(safe.taken.single.isEstimate, isTrue);
    });
  });

  group('the usual week', () {
    /// Three purchases in each of the eight weeks that are over.
    Future<void> weeks({int count = 8}) async {
      for (var week = 1; week <= count; week++) {
        for (var i = 0; i < 3; i++) {
          await pay(-1 - 7 * week + i, _euros(-1000 * week));
        }
      }
    }

    test('is known after enough of them', () async {
      await weeks();
      final week = (await pocket()).horizon.week as UsualWeek;
      expect((week.weeks, week.purchases), (8, 24));
      // 30, 60, ... 240 in a week.
      expect(
        (week.low, week.typical, week.high),
        (_euros(6000), _euros(13500), _euros(21000)),
      );
    });

    test('says how far it is until then', () async {
      await weeks(count: 3);
      final week = (await pocket()).horizon.week;
      expect(week, isA<Learning>());
      expect((week.weeks, week.purchases), (3, 9));
    });

    test('holds no bill, and nothing occasional', () async {
      await weeks();
      final bill = await plan(-10, _euros(60000));
      final id = await pay(-10, _euros(-60000), payee: 'Énergie');
      await store.series.link(bill, on(-10), id, change());
      await pay(-9, _euros(-90000), isOccasional: true);
      final week = (await pocket()).horizon.week as UsualWeek;
      expect(week.purchases, 24);
      expect(week.high, _euros(21000));
      expect(week.occasional, _euros(90000));
    });

    group('holds payments of a bill that was written down late:', () {
      late String bill;

      Future<bool> isTwice([Day? on]) =>
          store.foresight.watchIsTwice(bill, on ?? today).first;

      Future<void> late({
        String payee = 'Énergie',
        String? from,
        bool isOccasional = false,
        int ago = 10,
      }) async {
        await weeks();
        await pay(
          -ago,
          _euros(-6000),
          payee: payee,
          from: from,
          isOccasional: isOccasional,
        );
        bill = await plan(20, _euros(6000));
      }

      test('it says so, for as long as the week holds them', () async {
        await late(ago: 57);
        expect((await pocket()).horizon.week, isA<UsualWeek>());
        expect(await isTwice(), isTrue);
      });

      test('it says so of a week that took the place of one away', () async {
        final trip = await store.events.save((
          name: 'Djerba',
          kind: .trip,
          first: on(-43),
          last: today,
          currency: _eur,
          planned: null,
          isOutOfUsual: true,
          isProposed: true,
        ), change());
        final away = (await store.events.all()).single.inEntry;
        expect(away.id, trip);
        for (var week = 1; week <= 14; week++) {
          for (var i = 0; i < 3; i++) {
            final day = -1 - 7 * week + i;
            await pay(day, _euros(-1000), event: week <= 6 ? away : null);
          }
        }
        // Ten weeks ago.
        await pay(-70, _euros(-6000), payee: 'Énergie');
        bill = await plan(20, _euros(6000));
        expect((await pocket()).horizon.week, isA<UsualWeek>());
        expect(await isTwice(), isTrue);
      });

      test('it does not once they have left it', () async {
        await late(ago: 58);
        expect((await pocket()).horizon.week, isA<UsualWeek>());
        expect(await isTwice(), isFalse);
      });

      test('it does not of another payee', () async {
        await late(payee: 'Marché');
        expect(await isTwice(), isFalse);
      });

      test('it does not of one that was occasional', () async {
        await late(isOccasional: true);
        expect(await isTwice(), isFalse);
      });

      test('it does not of the week that runs', () async {
        await late(ago: 0);
        expect(await isTwice(), isFalse);
      });

      test('it does not of a payment that settled a date', () async {
        await weeks();
        final id = await pay(-10, _euros(-6000), payee: 'Énergie');
        bill = await plan(-10, _euros(6000));
        await store.series.link(bill, on(-10), id, change());
        expect(await isTwice(), isFalse);
      });

      test('it does not of money that is not to be spent', () async {
        final apart = await account(
          _euros(90000),
          name: 'Travaux',
          isOnBudget: false,
        );
        await late(from: apart);
        expect(await isTwice(), isFalse);
      });

      test('it does not of a bill that nobody waits for', () async {
        await late();
        await store.series.end(bill, today, change());
        expect(await isTwice(), isFalse);
      });

      test('it does not of what was bought there since', () async {
        await weeks();
        bill = await plan(20, _euros(6000));
        final then = on(10);
        await store.entries.save([
          Payment(
            accountId: bank,
            day: on(1),
            amount: _euros(-900),
            splits: [Split(amount: _euros(-900))],
            payee: 'Énergie',
          ),
        ], change());
        expect(await isTwice(then), isFalse);
      });

      test('it does not of what was all paid back', () async {
        await weeks();
        final id = await pay(-10, _euros(-6000), payee: 'Énergie');
        bill = await plan(20, _euros(6000));
        expect(await isTwice(), isTrue);
        final back = await pay(-9, _euros(6000));
        await store.repayments.link(id, back, change());
        expect(await isTwice(), isFalse);
      });

      test('it does not while too little is known', () async {
        await pay(-10, _euros(-6000), payee: 'Énergie');
        bill = await plan(20, _euros(6000));
        expect((await pocket()).horizon.week, isA<Learning>());
        expect(await isTwice(), isFalse);
      });
    });

    test('holds what is occasional once the user says so', () async {
      await weeks();
      await pay(-9, _euros(-90000), isOccasional: true);
      final seen = <UsualWeek>[];
      final listening = store.foresight
          .watch(today)
          .listen((all) => seen.add(all.single.horizon.week as UsualWeek));
      addTearDown(listening.cancel);
      while (seen.isEmpty) {
        await pumpEventQueue();
      }
      expect((seen.last.purchases, seen.last.high), (24, _euros(21000)));
      await store.settings.write(
        .usualOccasionalOut,
        'no',
        now: DateTime.utc(2026),
      );
      while (seen.length < 2) {
        await pumpEventQueue();
      }
      // The week of 2 000 that held it is now the most expensive one.
      expect((seen.last.purchases, seen.last.high), (25, _euros(24000)));
      expect(seen.last.occasional, _euros(0));
    });

    test('of today, an occasional purchase is spent all the same', () async {
      await weeks();
      await pay(0, _euros(-5000), isOccasional: true);
      final safe = (await pocket()).safe;
      expect(safe.perDay - safe.leftToday, _euros(5000));
    });
  });

  test('years of entries do not slow it down', () async {
    final id = await pay(-400, _euros(-100), payee: 'Payee');
    final row = await db
        .customSelect('SELECT * FROM "transaction" LIMIT 1')
        .getSingle();
    final part = await db
        .customSelect('SELECT * FROM transaction_split LIMIT 1')
        .getSingle();
    String copy(Map<String, Object?> data, Map<String, String> changed) =>
        [for (final column in data.keys) changed[column] ?? 't.$column']
            .join(', ');
    const numbers =
        'WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n '
        'WHERE i < 50000)';
    final entries = copy(row.data, {
      'id': "printf('%036d', i)",
      'date': "date('2022-01-01', '+' || (i % 1800) || ' days')",
    });
    final parts = copy(part.data, {
      'id': "printf('%036d', i + 60000)",
      'transaction_id': "printf('%036d', i)",
    });
    await db.customStatement(
      '$numbers INSERT INTO "transaction" (${row.data.keys.join(', ')}) '
      'SELECT $entries FROM n, "transaction" t WHERE t.id = ?',
      [id],
    );
    await db.customStatement(
      '$numbers INSERT INTO transaction_split (${part.data.keys.join(', ')}) '
      'SELECT $parts FROM n, transaction_split t WHERE t.transaction_id = ?',
      [id],
    );
    for (var i = 0; i < 40; i++) {
      await plan(i % 28, _euros(100), payee: 'Payee $i');
    }
    await pocket();
    final watch = Stopwatch()..start();
    expect((await pocket()).horizon.week, isA<UsualWeek>());
    expect(watch.elapsedMilliseconds, lessThan(600));
    printOnFailure('${watch.elapsedMilliseconds} ms');
  });
}
