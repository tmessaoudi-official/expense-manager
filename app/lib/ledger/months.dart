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

/// The days of a month for the calendar (`ENG-037`).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final monthDaysProvider = StreamProvider.autoDispose.family<MonthDays, Month>(
  (ref, month) => ref
      .watch(storeProvider)
      .months
      .watchDays(month, today: ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// Whether the transactions are seen as a calendar. Null until it is read: one
/// would show for a moment in the place of the other.
final seesCalendarProvider = Provider<bool?>(
  (ref) => switch (ref.watch(settingsProvider)) {
    AsyncValue(value: final settings?) =>
      settings[SettingKey.transactionsCalendar] == 'yes',
    AsyncValue(hasError: true) => false,
    _ => null,
  },
);

Future<void> seeCalendar(WidgetRef ref, {required bool isOn}) => ref
    .read(storeProvider)
    .settings
    .write(
      SettingKey.transactionsCalendar,
      isOn ? 'yes' : 'no',
      now: ref.read(clockProvider)().toUtc(),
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
