import 'dart:io';

import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

/// A ledger with one account of 3000,00 €, on Tuesday 22 December 2026.
final class _Ledger {
  const new(this.store, this.bank);

  final Store store;
  final String bank;

  /// Written on its day: what is written weeks later is no news.
  Future<String> pay(
    Day day,
    int minor,
    String payee, {
    String? category,
    bool isExpectedBack = false,
  }) async => (await store.entries.save([
    Payment(
      accountId: bank,
      day: day,
      amount: Money(-minor, _eur),
      splits: [Split(amount: Money(-minor, _eur), categoryId: category)],
      payee: payee,
      isExpectedBack: isExpectedBack,
    ),
  ], testChange(on: day))).single;

  Future<String> comes(
    Day first,
    int minor, {
    String? payee,
    SeriesKind kind = SeriesKind.subscription,
    Recurrence? recurrence,
    String? toAccountId,
    int? noticeDays,
    Day? plannedEndOn,
    Trial? trial,
  }) => comesBack(
    store,
    accountId: bank,
    price: Money(minor, _eur),
    first: first,
    payee: payee,
    kind: kind,
    recurrence: recurrence,
    toAccountId: toAccountId,
    noticeDays: noticeDays,
    plannedEndOn: plannedEndOn,
    trial: trial,
  );

  Future<String> account(
    String name,
    AccountType type, {
    Currency? currency,
    Day? openingDay,
  }) => store.accounts.save(
    Account(
      name: name,
      type: type,
      country: 'FR',
      opening: Money(5000, currency ?? _eur),
      isOnBudget: type != .savings,
      openingDay: openingDay ?? testDay.addDays(-5),
    ),
    testChange(),
  );
}

/// What it takes for one item of the spec to say something: `fill` writes just
/// that, or the same with one thing less.
typedef _Case = ({
  Future<void> Function(_Ledger ledger, {required bool isEnough}) fill,

  /// The last day it is too early to say, when that is what is missing, and the
  /// first one it is said.
  Day? early,
  Day? ripe,
});

_Case _case(
  Future<void> Function(_Ledger ledger, {required bool isEnough}) fill, {
  Day? early,
  Day? ripe,
}) => (fill: fill, early: early, ripe: ripe);

final Map<String, _Case> _cases = {
  'INS-001': _case((ledger, {required isEnough}) async {
    if (isEnough) await ledger.comes(Day(2027, 1, 5), 1000, kind: .bill);
  }),
  'INS-002': _case((ledger, {required isEnough}) async {
    final all = isEnough ? 300001 : 300000;
    await ledger.comes(Day(2027, 1, 15), all, kind: .bill);
  }),
  // A quarter of December is over on the 8th.
  'INS-003': _case(
    (ledger, {required isEnough}) async {
      final groceries = (await ledger.store.categories.all())
          .firstWhere((one) => one.nameKey == 'food.groceries')
          .id!;
      await ledger.store.budgets.save(
        (categoryId: groceries, currency: _eur, span: .period),
        amount: Money(10000, _eur),
        from: Day(2026, 12, 1),
        change: testChange(),
      );
      await ledger.pay(Day(2026, 12, 2), 6000, 'Marché', category: groceries);
    },
    early: Day(2026, 12, 7),
    ripe: Day(2026, 12, 8),
  ),
  // It costs less: one that costs more is proposed with something to do.
  'INS-004': _case((ledger, {required isEnough}) async {
    if (isEnough) await ledger.pay(Day(2026, 11, 10), 1799, 'Ciné+');
    await ledger.pay(Day(2026, 12, 10), 1599, 'Ciné+');
    await ledger.comes(Day(2026, isEnough ? 11 : 12, 10), 1799, payee: 'Ciné+');
  }),
  'INS-005': _case((ledger, {required isEnough}) async {
    final usd = Currency.of('USD');
    await comesBack(
      ledger.store,
      accountId: ledger.bank,
      price: Money(1000, usd),
      first: Day(2026, isEnough ? 11 : 12, 5),
      payee: 'Serveur',
    );
    for (final (month, minor) in [if (isEnough) (11, 920), (12, 990)]) {
      final day = Day(2026, month, 5);
      await ledger.store.entries.save([
        Payment(
          accountId: ledger.bank,
          day: day,
          amount: Money(-minor, _eur),
          splits: [Split(amount: Money(-minor, _eur))],
          payee: 'Serveur',
          foreign: ForeignAmount(
            original: Money(-1000, usd),
            status: FxStatus.realised,
          ),
        ),
      ], testChange(on: day));
    }
  }),
  'INS-006': _case((ledger, {required isEnough}) async {
    final tunis = await ledger.account('Tunis', .current, currency: _tnd);
    final day = testDay.addDays(-1);
    if (isEnough) {
      await ledger.store.rates.keep([
        DatedRate(
          day: day,
          rate: FxRate(
            base: _eur,
            quote: _tnd,
            value: Decimal.parse('3.4'),
            day: day,
            provider: .bct,
          ),
        ),
      ], testChange());
    }
    await ledger.store.entries.save([
      Transfer(
        fromId: ledger.bank,
        toId: tunis,
        day: day,
        sent: Money(10000, _eur),
        received: Money(330000, _tnd),
      ),
    ], testChange(on: day));
  }),
  'INS-007': _case((ledger, {required isEnough}) async {
    for (var week = isEnough ? 6 : 5; week > 0; week--) {
      await ledger.pay(testDay.addDays(-7 * week), 2000 + week, 'Épicerie');
    }
    await ledger.pay(testDay, 20000, 'Épicerie');
  }),
  // Said once, as what is proposed of it.
  'INS-008': _twice,
  'SUG-006': _twice,
  'INS-009': _case((ledger, {required isEnough}) async {
    await ledger.comes(Day(2027, 1, 5), 1000, payee: 'Musique');
    if (isEnough) await ledger.comes(Day(2027, 1, 6), 1000, payee: 'Films');
  }),
  'INS-010': _case((ledger, {required isEnough}) async {
    final day = testDay.addDays(isEnough ? soonDays - 1 : soonDays);
    await ledger.comes(day, 1000, kind: .bill);
  }),
  'INS-011': _case((ledger, {required isEnough}) async {
    for (var i = isEnough ? 11 : 10; i > 0; i--) {
      await ledger.pay(testDay.addDays(-i), 1000 + 37 * i, 'Marché $i');
    }
  }),
  'INS-011 cash': _case((ledger, {required isEnough}) async {
    final since = testDay.addDays(isEnough ? -30 : -29);
    await ledger.account('Tirelire', .cash, openingDay: since);
  }),
  'SUG-001': _case(
    (ledger, {required isEnough}) => ledger.comes(
      Day(2026, 11, 25),
      999,
      trial: isEnough
          ? (endsOn: testDay.addDays(2), price: Money(0, _eur))
          : null,
    ),
  ),
  'SUG-002': _case(
    (ledger, {required isEnough}) => ledger.comes(
      Day(2027, 1, 7),
      2990,
      noticeDays: 10,
      plannedEndOn: isEnough ? Day(2026, 12, 28) : null,
    ),
  ),
  'INS-017': _case((ledger, {required isEnough}) async {
    for (var day = 20; day < 40; day++) {
      await ledger.pay(testDay.addDays(-day), 1200 + day, 'Primeur $day');
    }
    final tunis = await ledger.account('Tunis', .current, currency: _tnd);
    for (final (age, minor) in [
      (4, 8500),
      (3, 12000),
      (2, 43700),
      (1, 9000),
      if (isEnough) (0, 15000),
    ]) {
      final day = testDay.addDays(-age);
      await ledger.store.entries.save([
        Payment(
          accountId: tunis,
          day: day,
          amount: Money(-minor, _tnd),
          splits: [Split(amount: Money(-minor, _tnd))],
          payee: 'Café $age',
        ),
      ], testChange(on: day));
    }
  }),
  'SUG-003': _case((ledger, {required isEnough}) async {
    if (isEnough) await ledger.pay(Day(2026, 11, 10), 1599, 'Ciné+');
    await ledger.pay(Day(2026, 12, 10), 1799, 'Ciné+');
    await ledger.comes(Day(2026, isEnough ? 11 : 12, 10), 1599, payee: 'Ciné+');
  }),
  'SUG-004': _case((ledger, {required isEnough}) async {
    final id = await ledger.comes(Day(2026, 9, 5), 1349, payee: 'Films');
    for (final month in [if (isEnough) 10, 11]) {
      await ledger.store.ratings.tellUse(
        id,
        Month(2026, month),
        const Use.level(UseLevel.never),
        testChange(),
      );
    }
  }),
  'SUG-005': _case((ledger, {required isEnough}) async {
    final savings = await ledger.account('Livret', .savings);
    await ledger.comes(Day(2027, 1, 15), 310000, payee: 'Loyer', kind: .bill);
    await ledger.comes(Day(2027, 1, 16), 90000, payee: 'Bureau', kind: .income);
    await ledger.comes(
      Day(2027, 1, isEnough ? 14 : 17),
      15000,
      kind: .transfer,
      toAccountId: savings,
    );
  }),
  'SUG-007': _case(
    (ledger, {required isEnough}) => ledger.pay(
      testDay.addDays(isEnough ? -30 : -29),
      8400,
      'Concert',
      isExpectedBack: true,
    ),
  ),
  'SUG-008': _case((ledger, {required isEnough}) async {
    await ledger.account('Livret', .savings);
    await ledger.comes(
      Day(2027, 4, 15),
      48000,
      kind: .bill,
      recurrence: isEnough
          ? const Yearly(month: 4, day: 15)
          : const Monthly(day: 15),
    );
  }),
  'SUG-014': _case((ledger, {required isEnough}) async {
    await ledger.store.series.create(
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
        first: Day(2026, isEnough ? 10 : 11, 21),
        recurrence: const Monthly(day: 21),
        price: Money(240000, _eur),
        accountId: ledger.bank,
        toAccountId: null,
        payee: 'Bureau',
        isAmountVariable: true,
        careful: null,
        isChargeUnknown: false,
        trial: null,
      ),
      testChange(on: Day(2026, 10, 1)),
    );
    for (final (month, minor) in [
      if (isEnough) (10, 230500),
      (11, 229000),
      (12, 231000),
    ]) {
      await ledger.pay(Day(2026, month, 21), -minor, 'Bureau');
    }
  }),
};

final _Case _twice = _case((ledger, {required isEnough}) async {
  await ledger.pay(testDay.addDays(-1), 1200, 'Parking');
  if (isEnough) await ledger.pay(testDay.addDays(-1), 1200, 'Parking');
});

/// The item of the spec that says it. A new kind does not compile until it has
/// one, and then a case.
String? _itemOf(Insight insight) => switch (insight) {
  LimitInsight() => 'INS-003',
  PriceInsight() => 'INS-004',
  RateInsight() => 'INS-005',
  ConversionsInsight() => 'INS-006',
  OddInsight(odd: UnusualAmount()) => 'INS-007',
  OddInsight(odd: SameAgain()) => 'INS-008',
  SubscriptionsInsight() => 'INS-009',
  UncategorisedInsight() => 'INS-011',
  UncountedInsight() => 'INS-011 cash',
  StayInsight() => 'INS-017',
  // `SAV-004`: the proof of a saving says it, and has its own tests.
  BackInsight() => null,
};

void main() {
  Future<Set<String>> said(Store store, Day today) async {
    final container = ProviderContainer(
      overrides: [
        storeProvider.overrideWithValue(store),
        todayProvider.overrideWithValue(today),
      ],
    );
    addTearDown(container.dispose);
    final insights = container.listen(everyInsightProvider, (_, _) {});
    final proposed = container.listen(proposedProvider, (_, _) {});
    final ahead = container.listen(aheadProvider, (_, _) {});
    final series = container.listen(seriesProvider, (_, _) {});
    bool isRead() => [
      insights.read(), proposed.read(), ahead.read(), series.read(), //
    ].every((one) => one.hasValue);
    for (var turn = 0; turn < 400 && !isRead(); turn++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final proposals = proposed.read().requireValue.shown;
    return {
      for (final one in insights.read().requireValue) ?_itemOf(one),
      for (final one in proposals) ...[
        one.kind.key,
        if (one.kind == .doubled) 'INS-008',
      ],
      for (final PocketAhead(:horizon) in ahead.read().requireValue) ...[
        if (horizon.flows.isNotEmpty) 'INS-001',
        if (horizon.state != .clear) 'INS-002',
      ],
      if (dueSoon(
        series.read().requireValue,
        today: today,
        from: {for (final one in await store.accounts.watch().first) one.id!},
      ).isNotEmpty)
        'INS-010',
    };
  }

  group('guard_min_data: says nothing below what it needs, and speaks from '
      'there', () {
    for (final MapEntry(key: item, value: (:fill, :early, :ripe))
        in _cases.entries) {
      test(item, () async {
        for (final isEnough in [false, true]) {
          final store = memoryStore();
          await fillOwner(store);
          final bank = await store.accounts.save(
            Account(
              name: 'Compte courant',
              type: .current,
              country: 'FR',
              opening: Money(300000, _eur),
              openingDay: Day(2026, 9, 1),
            ),
            testChange(on: Day(2026, 9, 1)),
          );
          await fill(_Ledger(store, bank), isEnough: isEnough || early != null);
          final all = await said(store, (isEnough ? ripe : early) ?? testDay);
          await store.close();
          expect(all.contains(item), isEnough, reason: '$isEnough: $all');
        }
      });
    }
  });

  test('guard_min_data: every item of the first version is held to it', () {
    final spec = File('../docs/spec/04-intelligence.md').readAsStringSync();
    final items = {
      for (final part in spec.split(RegExp('^### ', multiLine: true)))
        if (part.contains('- **Phase:** MVP-1\n'))
          ?RegExp(r'^(?:INS|SUG)-\d+').stringMatch(part),
    };
    expect(items, hasLength(greaterThan(18)));
    expect({for (final key in _cases.keys) key.split(' ').first}, items);
    expect(
      _cases.keys,
      containsAll([for (final kind in SuggestionKind.values) kind.key]),
    );
  });
}
