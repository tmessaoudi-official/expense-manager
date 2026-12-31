import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/ledger/health.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';
import 'package:workmanager/workmanager.dart';

/// The name the system knows the task by. An iPhone reads it in `Info.plist`
/// and `AppDelegate.swift` as well.
const dailyTaskName = 'io.github.tmessaoudiofficial.expenseManager.daily';

/// What an Android phone asks for once it is in another time zone. See
/// `TimeZoneReceiver.kt`.
const reminderTaskName =
    'io.github.tmessaoudiofficial.expenseManager.reminders';

/// Asks the system for one run a day, at a time it picks
/// (docs/spec/06-architecture.md §8). The app is right without it.
Future<void> askForDailyTask([Workmanager? workmanager]) async {
  final system = workmanager ?? Workmanager();
  await system.initialize(_inBackground);
  await system.registerPeriodicTask(
    dailyTaskName,
    dailyTaskName,
    frequency: const Duration(days: 1),
    // The app has just done today's work itself.
    initialDelay: const Duration(days: 1),
    constraints: Constraints(networkType: NetworkType.connected),
    // Kept as it is on Android. An iPhone counts the day again from here: the
    // app has just done its work, and cannot ask what waits.
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

/// Where the system enters, in an engine of its own.
@pragma('vm:entry-point')
void _inBackground() => Workmanager().executeTask((name, _) async {
  final phone = ProviderContainer(
    overrides: [openerProvider.overrideWithValue(Opener.background)],
  );
  await (name == reminderTaskName
      ? runReminderTask(phone)
      : runDailyTask(phone));
  // "No" would mean "again soon". What was missed waits for the next start of
  // the app, or for tomorrow (`ENG-013` rule 2).
  return true;
});

/// An iPhone gives the whole task thirty seconds, then stops the app.
const _patience = Duration(seconds: 20);

/// Opens the ledger, does what is due, closes it. Does nothing when the app has
/// to open it first. Disposes of [phone].
Future<void> runDailyTask(
  ProviderContainer phone, {
  Duration within = _patience,
}) => _withLedger(phone, (store) async {
  // First what needs nobody: it is short, and the system may stop the rest.
  await phone.read(reminderKeeperProvider.notifier).settle();
  await phone.read(dailyLookProvider.future).onError<StoreFailure>((_, _) {
    // Each step stands alone. The app looks again when it opens.
  });
  await phone.read(rateRefresherProvider).refresh(within: within);
  await phone.read(driveBackupsProvider)?.sendWhenDue(store);
});

/// Sets the reminders again, and nothing else. Disposes of [phone].
Future<void> runReminderTask(ProviderContainer phone) => _withLedger(
  phone,
  (_) => phone.read(reminderKeeperProvider.notifier).settle(),
);

Future<void> _withLedger(
  ProviderContainer phone,
  Future<void> Function(Store) work,
) async {
  try {
    final opening = await phone.read(openingProvider.future);
    if (opening is! StoreOpened) return;
    await work(opening.store);
    await opening.store.close();
  } on Object catch (_, trace) {
    // The system writes the words of a failure in its log, and those of a
    // database repeat what it holds.
    Error.throwWithStackTrace(const DailyTaskFailed(), trace);
  } finally {
    phone.dispose();
  }
}

final class DailyTaskFailed implements Exception {
  const new();

  @override
  String toString() => 'The daily task failed.'; // not shown: a log
}
