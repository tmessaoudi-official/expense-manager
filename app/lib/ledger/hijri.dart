import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// The Hijri calendar with the months that the user moved (`SET-006`).
final hijriCalendarProvider = Provider<HijriCalendar>(
  (ref) => HijriCalendar.parse(
    ref.watch(settingsProvider).value?[SettingKey.hijriStarts] ?? '',
  ),
);

/// Whether these dates stand beside the others. None does before the choice of
/// the user is read.
final showsHijriProvider = Provider<bool>(
  (ref) => switch (ref.watch(settingsProvider).value) {
    final settings? => settings[SettingKey.hijriDates] != 'no',
    null => false,
  },
);

Future<void> showHijri(WidgetRef ref, {required bool isOn}) => ref
    .read(storeProvider)
    .settings
    .write(
      SettingKey.hijriDates,
      isOn ? 'yes' : 'no',
      now: ref.read(clockProvider)().toUtc(),
    );

/// Moves the start of [month] by [days] from the calculated one. A move that
/// has become impossible meanwhile changes nothing.
Future<void> moveHijri(WidgetRef ref, HijriMonth month, int days) =>
    ref.read(storeProvider).settings.change(SettingKey.hijriStarts, (value) {
      final before = HijriCalendar.parse(value ?? '');
      final text = (before.moving(month, days) ?? before).asText;
      return text.isEmpty ? null : text;
    }, now: ref.read(clockProvider)().toUtc());
