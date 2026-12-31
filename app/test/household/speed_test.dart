@Timeout(Duration(minutes: 5))
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/backup_header.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import 'household.dart';

const _entries = 20000;

/// The life of the household over as many years as it takes to hold 20,000
/// entries (`NFR-001`). A phone is slower than this machine: what is asked of
/// it here is a part of what it may take there.
void main() {
  late Store store;
  late Household household;

  setUpAll(() async {
    store = memoryStore();
    household = Household(
      store,
      seed: 1,
      openedOn: Household.start.addDays(-100 * Household.days),
    );
    await household.moveIn();
    for (var day = 0; day < Household.days; day++) {
      await household.begin();
      await household.live();
      if (day < Household.days - 1) household.sleep();
    }
    final once = [
      for (final one in await store.entries.readAll())
        if (one.day <= household.today) one,
    ];
    for (var life = 1; life * once.length < _entries; life++) {
      Day before(Day day) => day.addDays(-life * Household.days);
      await store.entries.save([
        for (final one in once)
          switch (one) {
            Payment() => Payment(
              accountId: one.accountId,
              day: before(one.day),
              amount: one.amount,
              splits: [
                for (final part in one.splits)
                  Split(amount: part.amount, categoryId: part.categoryId),
              ],
              payee: one.payee,
            ),
            Transfer() => Transfer(
              fromId: one.fromId,
              toId: one.toId,
              day: before(one.day),
              sent: one.sent,
              received: one.received,
            ),
          },
      ], household.change);
    }
  });

  tearDownAll(() => store.close());

  /// The shortest of five: the others waited for something else.
  Future<int> least(Future<void> Function() work) async {
    final times = <int>[];
    for (var i = 0; i < 5; i++) {
      final watch = Stopwatch()..start();
      await work();
      times.add(watch.elapsedMilliseconds);
    }
    return times.reduce(min);
  }

  test('nfr_001: 20,000 entries are read fast enough', () async {
    final today = household.today;
    Future<Found> find(EntryFilter filter) =>
        store.entries.watchFound(filter, limit: 50).first;
    expect(
      (await find(const EntryFilter())).count,
      greaterThanOrEqualTo(_entries - 1000),
    );
    expect(
      (await find(const EntryFilter(text: 'epicerie'))).count,
      greaterThan(1000),
    );
    final month = Month.of(today);
    final key = SharedKey(Uint8List(32), Uint8List(16), usualCost);
    var size = 0;
    final times = {
      'search': (
        most: 250,
        took: await least(() => find(const EntryFilter(text: 'epicerie'))),
      ),
      'search for an amount': (
        most: 250,
        took: await least(
          () => find(EntryFilter(least: Decimal.fromInt(50), text: 'port')),
        ),
      ),
      'what can be spent and the days ahead': (
        most: 100,
        took: await least(() async {
          for (final one in await store.foresight.on(today)) {
            expect(one.safe.today, today);
            expect(one.horizon, isNotNull);
          }
        }),
      ),
      'balances': (
        most: 100,
        took: await least(() => store.accounts.balancesOn(today)),
      ),
      'the last entries': (
        most: 100,
        took: await least(() => store.entries.watchLatest(limit: 50).first),
      ),
      'the month': (
        most: 100,
        took: await least(
          () =>
              store.months.watch(first: month, last: month, until: today).first,
        ),
      ),
      'the look at the whole ledger': (
        most: 500,
        took: await least(() => store.health.check()),
      ),
      'all that is pointed out': (
        most: 1000,
        took: await least(() async {
          final container = ProviderContainer(
            overrides: [
              storeProvider.overrideWithValue(store),
              todayProvider.overrideWithValue(today),
              clockProvider.overrideWithValue(() => household.now),
            ],
          );
          final said = container.listen(everyInsightProvider, (_, _) {});
          final proposed = container.listen(proposedProvider, (_, _) {});
          while (!said.read().hasValue || !proposed.read().hasValue) {
            await Future<void>.delayed(Duration.zero);
          }
          container.dispose();
        }),
      ),
      'the reminders': (
        most: 400,
        took: await least(
          () => household.reminders.settle(
            household.phone.tells,
            household.change,
          ),
        ),
      ),
      // With the look and the reminders, all that a day asks of a closed app
      // (`NFR-006`): 10 seconds there.
      'a sealed backup': (
        most: 4000,
        took: await least(() async {
          final change = household.change;
          final rows = (await store.backup.read(change)).rows!;
          size = (await writeBackupWith(key, (
            rows: rows,
            madeAt: change.at,
          ))).file.length;
        }),
      ),
      'a new entry': (
        most: 100,
        took: await least(
          () => store.entries.save([
            Payment(
              accountId: household.bank,
              day: today,
              amount: Money(-1234, eur),
              splits: [Split(amount: Money(-1234, eur))],
              payee: 'Épicerie du port',
            ),
          ], household.change),
        ),
      ),
    };
    final words = [
      for (final MapEntry(:key, value: (:most, :took)) in times.entries)
        '$key: $took ms of $most',
      'the backup: ${size ~/ 1024} KiB',
    ].join('\n');
    // Whoever runs it reads it.
    // ignore: avoid_print
    print(words);
    expect(
      times.values.where((one) => one.took > one.most),
      isEmpty,
      reason: words,
    );
  });
}
