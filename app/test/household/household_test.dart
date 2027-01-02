@Timeout(Duration(minutes: 5))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:store/testing.dart';

import 'every_day.dart';
import 'household.dart';

/// 400 days of an invented person, through the real store and the real
/// engines (docs/spec/06-architecture.md §10.2). `HOUSEHOLDS` says how many
/// more seeds are played, from `HOUSEHOLD_SEED` on.
void main() {
  final first = int.parse(Platform.environment['HOUSEHOLD_SEED'] ?? '1');
  final more = int.parse(Platform.environment['HOUSEHOLDS'] ?? '1');
  for (var seed = first; seed < first + more; seed++) {
    test('a year between Lille and Tunis, seed $seed', () async {
      final store = memoryStore();
      addTearDown(store.close);
      final household = Household(store, seed: seed);
      await household.moveIn();
      final everyDay = EveryDay(household);
      for (var day = 0; day < Household.days; day++) {
        await household.begin();
        await household.live();
        await everyDay.look();
        household.sleep();
      }
      if (Platform.environment['HOUSEHOLD_TELLS'] != null) {
        // Whoever runs it reads it.
        // ignore: avoid_print
        print(
          'seed $seed: ${household.written.length} entries, '
          '${household.phone.rang.length} reminders '
          '${{for (final one in household.phone.rang) one.kind}}, '
          'proposed ${[for (final one in everyDay.proposed) one.name]}, '
          'said ${[for (final one in everyDay.said) one.name]}, '
          '${household.balances()}',
        );
      }
      // The story is one that says something. A limit that will not last is
      // sure in the first year only: a careful person never has one.
      expect(
        {for (final one in household.phone.rang) one.kind},
        containsAll([
          'due', 'trialEnds', 'lastDay', 'missed', if (seed == 1) 'pace', //
        ]),
      );
      // How much depends on the seed: four are sure in the first year only.
      final least = seed == 1 ? 4 : 1;
      expect(everyDay.proposed.length, greaterThanOrEqualTo(least));
      expect(everyDay.said.length, greaterThanOrEqualTo(least));
    });
  }
}
