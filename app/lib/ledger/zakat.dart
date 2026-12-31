import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// Zakat on money (`ZAK-001`). Its sums mix currencies, as estimates: only the
/// page about it may read this (`DCN-031`, `test/guards_test.dart`).
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final zakatProvider = StreamProvider.autoDispose<ZakatBook>(
  (ref) => ref.watch(storeProvider).zakat.watch(ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// The day a lunar year is complete, or was and waits for its record. Null when
/// none goes on.
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final zakatEndProvider = Provider.autoDispose<Day?>((ref) {
  final zakat = ref.watch(zakatProvider).value?.zakat;
  return zakat?.waiting.firstOrNull?.dueOn ?? zakat?.endsOn;
});
