import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// Every account in use, and where it is this month (`LED-022`).
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final checksProvider = StreamProvider.autoDispose<List<AccountToCheck>>(
  (ref) => ref.watch(storeProvider).checks.watch(ref.watch(todayProvider)),
  retry: (_, _) => null,
);

extension Checks on List<AccountToCheck> {
  List<AccountToCheck> that(CheckState state) => [
    for (final one in this)
      if (one.state == state) one,
  ];
}

/// Whether the user put the check of this month off.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final isCheckPutOffProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(settingsProvider).value?[SettingKey.checkPutOff] ==
      '${Month.of(ref.watch(todayProvider))}',
);

/// Those that the card of the first page names. None before its day, once the
/// month was put off, or while it is off or not known to be on.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final checksOnHomeProvider = Provider.autoDispose<List<AccountToCheck>>((ref) {
  final settings = ref.watch(settingsProvider);
  final read = ref.watch(checksProvider);
  final kept = settings.value;
  // What was read before an error is not true any more.
  if (read.hasError || settings.hasError || kept == null) return const [];
  if (kept.containsKey(SettingKey.checkCardOff) ||
      ref.watch(isCheckPutOffProvider) ||
      !isTimeToCheck(ref.watch(todayProvider))) {
    return const [];
  }
  return read.value?.that(.toCheck) ?? const [];
});
