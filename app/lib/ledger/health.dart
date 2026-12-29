import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Something in the ledger that does not hold together, with the entries it is
/// in. An entry that is gone is left out.
typedef Finding = ({Invariant broken, List<Entry> entries, String? accountId});

typedef Findings = ({int count, List<Finding> first});

/// More than anybody goes through one by one.
const _shown = 100;

/// What is wrong now (`TRU-007`). It reads the whole ledger: for its own page.
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final healthProvider = StreamProvider.autoDispose<Findings>((ref) {
  final store = ref.watch(storeProvider);
  return store.health.watch().asyncMap((all) async {
    final first = <Finding>[];
    for (final breach in all.take(_shown)) {
      // Both sides of a transfer are one entry.
      final entries = <String, Entry>{};
      for (final id in breach.entries) {
        final entry = await store.entries.read(id);
        if (entry != null) entries[entry.id!] = entry;
      }
      first.add((
        broken: breach.broken,
        entries: [...entries.values],
        accountId: breach.accountId,
      ));
    }
    return (count: all.length, first: first);
  });
}, retry: (_, _) => null);

/// How much is wrong, once the look of the day found something.
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final breachesProvider = StreamProvider.autoDispose<int>(
  (ref) =>
      ref.watch(storeProvider).health.watchFound().map((all) => all.length),
  retry: (_, _) => null,
);

/// The look of the day (`ENG-014` rule 1), again when the day changes. It
/// never stands in the way: what it cannot do today waits for tomorrow.
final dailyLookProvider = FutureProvider<void>((ref) async {
  ref.watch(todayProvider);
  final store = ref.watch(storeProvider);
  final change = ref.watch(changeProvider)();
  await store.backup.settleDate(change);
  await store.health.checkOnceADay(change);
}, retry: (_, _) => null);
