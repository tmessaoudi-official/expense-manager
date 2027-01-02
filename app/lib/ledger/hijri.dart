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

/// Which dates the user wants to read.
enum DatesShown {
  both('yes'),
  usual('no'),

  /// Alone above the days of a list only. Where a day is picked or paid the
  /// usual date stays: the bank and the bills know no other.
  hijri('only');

  new(this.kept);

  final String kept;
}

/// The usual ones alone before the choice of the user is read.
final datesShownProvider = Provider<DatesShown>((ref) {
  final settings = ref.watch(settingsProvider).value;
  if (settings == null) return .usual;
  final kept = settings[SettingKey.hijriDates];
  return DatesShown.values.firstWhere(
    (one) => one.kept == kept,
    orElse: () => .both,
  );
});

Future<void> showDates(WidgetRef ref, DatesShown shown) => ref
    .read(storeProvider)
    .settings
    .write(
      SettingKey.hijriDates,
      shown.kept,
      now: ref.read(clockProvider)().toUtc(),
    );

/// Whether the months of the Hijri calendar are written in Arabic.
final isHijriArabicProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider).value?[SettingKey.hijriLetters] == 'arabic',
);

Future<void> writeHijriInArabic(WidgetRef ref, {required bool isOn}) => ref
    .read(storeProvider)
    .settings
    .write(
      SettingKey.hijriLetters,
      isOn ? 'arabic' : 'latin',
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
