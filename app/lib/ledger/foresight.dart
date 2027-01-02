import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// What is ahead of each pocket, the one that needs a look first (`FOR-001`,
/// `FOR-002`).
final aheadProvider = StreamProvider<List<PocketAhead>>(
  (ref) => ref.watch(storeProvider).foresight.watch(ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// Whether what a bill costs is in the usual week too, for a series by its
/// identifier (`OBL-001`).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final isTwiceProvider = StreamProvider.autoDispose.family<bool, String>(
  (ref, id) => ref
      .watch(storeProvider)
      .foresight
      .watchIsTwice(id, ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// What the year may end with in each currency (`FOR-007`).
final yearProvider = StreamProvider<List<YearAhead>>(
  (ref) => ref.watch(storeProvider).year.watch(ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// Whether occasional expenses are out of what is usual. On until it is
/// switched off (`LED-013`).
final usualLeavesOccasionalOutProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider).value?[SettingKey.usualOccasionalOut] != 'no',
);

Future<void> leaveOccasionalOutOfUsual(WidgetRef ref, {required bool isOn}) =>
    ref
        .read(storeProvider)
        .settings
        .write(
          SettingKey.usualOccasionalOut,
          isOn ? 'yes' : 'no',
          now: ref.read(clockProvider)().toUtc(),
        );

/// An entry that is dated in the days to come, as it is now.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final datedProvider = FutureProvider.autoDispose.family<Entry?, String>((
  ref,
  id,
) {
  // A change of the ledger says that it may be another one.
  ref.watch(aheadProvider);
  return ref.watch(storeProvider).entries.read(id);
}, retry: (_, _) => null);
