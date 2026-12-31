import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

/// What comes back, as the screens group it (`OBL-006`).
void main() {
  final today = testDay;

  Future<List<ComingWeek>> weeks(
    int count, {
    int weekStart = DateTime.monday,
  }) async {
    final store = memoryStore();
    addTearDown(store.close);
    await fillSeries(store);
    return weeksOf(
      await store.series.watch(today).first,
      today: today,
      weeks: count,
      weekStart: weekStart,
    );
  }

  List<String> told(ComingWeek week) => [
    for (final (:of, :date) in week.rows)
      '${of.facts.name ?? of.payee ?? of.facts.kind.name} ${date.day}',
  ];

  test('what is due is told by week, from Monday on', () async {
    final all = await weeks(2);
    expect(all.map((week) => week.start), [
      null,
      Day(2026, 12, 21),
      Day(2026, 12, 28),
      Day(2027, 1, 4),
    ]);
    expect(all.map(told), [
      ['Mobile Nord 2026-12-12'],
      ['Énergie du Port 2026-12-23', 'Réseau Carthage 2026-12-26'],
      ['Atelier Moreau 2026-12-31', 'Loyer 2027-01-03'],
      ['transfer 2027-01-05', 'Nuage 2027-01-07', 'Ciné+ 2027-01-10'],
    ]);
  });

  test('or from another day, when the user counts weeks from it', () async {
    final all = await weeks(2, weekStart: DateTime.sunday);
    expect(all.map((week) => week.start), [
      null,
      Day(2026, 12, 20),
      Day(2026, 12, 27),
      Day(2027, 1, 3),
    ]);
    expect(all.map(told), [
      ['Mobile Nord 2026-12-12'],
      ['Énergie du Port 2026-12-23', 'Réseau Carthage 2026-12-26'],
      ['Atelier Moreau 2026-12-31'],
      ['Loyer 2027-01-03', 'transfer 2027-01-05', 'Nuage 2027-01-07'],
    ]);
  });

  test('a week has a total for each currency, and none for what moves '
      'between two accounts', () async {
    final all = await weeks(2);
    final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
    expect(all[1].toPay, [Money(8500, eur), Money(45000, tnd)]);
    expect(all[1].toGet, isEmpty);
    expect(all[2].toPay, [Money(75000, eur)]);
    expect(all[2].toGet, [Money(231400, eur)]);
    expect(all[3].toPay, [Money(299 + 1599, eur)]);
  });

  group('soon', () {
    Future<List<Coming>> soon(
      List<String> names, {
      Future<void> Function(Store store)? before,
    }) async {
      final store = memoryStore();
      addTearDown(store.close);
      await fillSeries(store);
      await before?.call(store);
      return dueSoon(
        await store.series.watch(today).first,
        today: today,
        from: {
          for (final held in await store.accounts.watchBalances(today).first)
            if (names.contains(held.account.name)) held.account.id!,
        },
      );
    }

    List<String> said(List<Coming> rows) => [
      for (final (:of, :date) in rows)
        '${of.facts.name ?? of.payee} ${date.day}',
    ];

    test('what is due is told apart by who pays', () async {
      final here = await soon(['Compte courant']);
      expect(said(here), ['Énergie du Port 2026-12-23']);
      expect(totalsOf(here), [Money(8500, Currency.of('EUR'))]);
      expect(said(await soon(['Compte à Tunis'])), [
        'Réseau Carthage 2026-12-26',
      ]);
      expect(await soon(['Livret']), isEmpty);
    });

    test('an amount to check has its own list', () async {
      final store = memoryStore();
      addTearDown(store.close);
      await fillToCheck(store);
      final all = await store.series.watch(today).first;
      final bank = (await store.accounts.watch().first).single.id!;
      expect(all.expand((of) => of.toCheck), hasLength(3));
      expect(dueSoon(all, today: today, from: {bank}), isEmpty);
    });

    test('it goes from today to six days later, bills only', () async {
      Future<void> add(
        Store store,
        String payee,
        Day day, [
        bool gets = false,
      ]) async {
        final account = (await store.accounts.watch().first).firstWhere(
          (one) => one.name == 'Compte courant',
        );
        await store.series.create(
          (
            kind: gets ? SeriesKind.income : SeriesKind.bill,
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
            first: day,
            recurrence: const Once(),
            price: Money(1000, Currency.of(payee == 'Loin' ? 'USD' : 'EUR')),
            accountId: account.id!,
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

      final rows = await soon(
        ['Compte courant'],
        before: (store) async {
          await add(store, 'Hier', today.addDays(-1));
          await add(store, 'Loin', today.addDays(6));
          await add(store, 'Trop loin', today.addDays(7));
          await add(store, 'Prime', today, true);
          await add(store, 'Ici', today);
        },
      );
      expect(said(rows), [
        'Ici 2026-12-22',
        'Énergie du Port 2026-12-23',
        'Loin 2026-12-28',
      ]);
      expect(totalsOf(rows), [
        Money(9500, Currency.of('EUR')),
        Money(1000, Currency.of('USD')),
      ]);
    });
  });

  group('the subscriptions', () {
    test(
      'the largest first in each currency, and what they add up to',
      () async {
        final store = memoryStore();
        addTearDown(store.close);
        await fillSeries(store);
        final all = subscriptionsOf(await store.series.watch(today).first);
        expect(all.map((of) => of.payee), [
          'Ciné+',
          'Nuage',
          'Dessins en ligne',
        ]);
        final (eur, usd) = (Currency.of('EUR'), Currency.of('USD'));
        expect(costOf(all), [
          (count: 2, month: Money(1898, eur), year: Money(22776, eur)),
          (count: 1, month: Money(1200, usd), year: Money(14400, usd)),
        ]);
        // One that is over costs nothing more.
        await store.series.end(all.first.id, Day(2026, 12, 10), testChange());
        expect(
          subscriptionsOf(await store.series.watch(today).first)
              .map((of) => of.payee),
          ['Nuage', 'Dessins en ligne'],
        );
      },
    );

    test('are ordered by a year, however often they are paid', () async {
      final store = memoryStore();
      addTearDown(store.close);
      await fillSeries(store);
      final of = (await store.series.watch(today).first).firstWhere(
        (of) => of.payee == 'Nuage',
      );
      Future<List<String?>> become(int minor, Recurrence recurrence) async {
        await store.series.change(
          of.id,
          of.facts,
          testChange(),
          agreed: (
            first: Day(2027, 1, 7),
            recurrence: recurrence,
            price: Money(minor, Currency.of('EUR')),
            accountId: of.terms.accountId,
            toAccountId: null,
            payee: 'Nuage',
            isAmountVariable: false,
            careful: null,
            isChargeUnknown: false,
            trial: null,
          ),
        );
        return [
          for (final one in subscriptionsOf(
            await store.series.watch(today).first,
          ))
            if (one.payee != 'Dessins en ligne') one.payee,
        ];
      }

      expect(await become(10000, const Yearly(month: 1, day: 7)), [
        'Ciné+',
        'Nuage',
      ]);
      expect(await become(500, Weekly(weekdays: const [4])), [
        'Nuage',
        'Ciné+',
      ]);
      // It does not come back.
      expect(await become(99900, const Once()), ['Ciné+']);
    });
  });

  test('no more weeks than were asked for', () async {
    expect((await weeks(0)).map((week) => week.start), [
      null,
      Day(2026, 12, 21),
    ]);
  });

  test('each choice of the form is found again in what it made', () {
    for (final schedule in Schedule.values) {
      expect(scheduleOf(recurrenceOf(schedule, Day(2026, 12, 31))), schedule);
    }
    expect(
      recurrenceOf(Schedule.quarter, Day(2026, 12, 31), isLastDay: true),
      const Monthly(day: lastDayOfMonth, every: 3),
    );
    expect(
      recurrenceOf(Schedule.twoWeeks, Day(2026, 12, 31)),
      Weekly(weekdays: const [DateTime.thursday], every: 2),
    );
    expect(
      recurrenceOf(Schedule.year, Day(2026, 12, 31)),
      const Yearly(month: 12, day: 31),
    );
    expect(scheduleOf(const Monthly(day: 3, every: 4)), isNull);
  });
}
