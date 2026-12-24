import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';
import 'package:workmanager/workmanager.dart';

/// The name the system knows the task by. An iPhone reads it in `Info.plist`
/// and `AppDelegate.swift` as well.
const dailyTaskName = 'io.github.tmessaoudiofficial.expenseManager.daily';

/// Asks the system for one run a day, at a time it picks
/// (docs/spec/06-architecture.md §8). The app is right without it.
Future<void> askForDailyTask([Workmanager? workmanager]) async {
  final system = workmanager ?? Workmanager();
  await system.initialize(_inBackground);
  // An iPhone does not know "keep": what waits would start its day again.
  if (defaultTargetPlatform == TargetPlatform.iOS &&
      await system.isScheduledByUniqueName(dailyTaskName)) {
    return;
  }
  await system.registerPeriodicTask(
    dailyTaskName,
    dailyTaskName,
    frequency: const Duration(days: 1),
    // The app has just done today's work itself.
    initialDelay: const Duration(days: 1),
    constraints: Constraints(networkType: NetworkType.connected),
    // Kept as it is: asked again at each start, it would never come round.
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

/// Where the system enters, in an engine of its own.
@pragma('vm:entry-point')
void _inBackground() => Workmanager().executeTask((_, _) async {
  await runDailyTask(
    ProviderContainer(
      overrides: [openerProvider.overrideWithValue(Opener.background)],
    ),
  );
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
}) async {
  try {
    final opening = await phone.read(openingProvider.future);
    if (opening is! StoreOpened) return;
    await phone.read(rateRefresherProvider).refresh(within: within);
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
