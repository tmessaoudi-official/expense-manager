import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

typedef MonthRange = ({Month first, Month last});

/// The results of some months (`ENG-029`), until today.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final monthsProvider = StreamProvider.autoDispose.family<Months, MonthRange>(
  (ref, range) => ref
      .watch(storeProvider)
      .months
      .watch(
        first: range.first,
        last: range.last,
        until: ref.watch(todayProvider),
      ),
  retry: (_, _) => null,
);

/// Whether the results of the months are first shown without the occasional
/// expenses. Off until it is asked for (`LED-013`).
final leavesOccasionalOutProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider).value?[SettingKey.occasionalOut] == 'yes',
);

Future<void> leaveOccasionalOut(WidgetRef ref, {required bool isOn}) => ref
    .read(storeProvider)
    .settings
    .write(
      SettingKey.occasionalOut,
      isOn ? 'yes' : 'no',
      now: ref.read(clockProvider)().toUtc(),
    );
