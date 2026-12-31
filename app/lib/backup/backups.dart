import 'dart:typed_data';

import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/backup_header.dart';
import 'package:expense_manager/backup/passphrase_mark.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/backup_files.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// The last backup that was saved, or that this ledger came from.
typedef LastBackup = ({DateTime at, int bytes});

final lastBackupProvider = Provider<LastBackup?>((ref) {
  final settings = ref.watch(settingsProvider).value ?? const {};
  final at = DateTime.tryParse(settings[SettingKey.backupAt] ?? '');
  if (at == null) return null;
  return (
    at: at,
    bytes: int.tryParse(settings[SettingKey.backupSize] ?? '') ?? 0,
  );
});

/// Whether the passphrase of that backup opens a lock whose PIN is forgotten:
/// it was chosen since the ledger knows how to tell it again.
final passphraseHelpsProvider = Provider<bool>(
  (ref) =>
      ref.watch(lastBackupProvider) != null &&
      (ref.watch(settingsProvider).value ?? const {}).containsKey(
        SettingKey.lockPassphrase,
      ),
);

/// When a backup began whose end was never seen: the app was closed while the
/// dialog of the phone was up. Its file may be empty.
final unfinishedBackupProvider = Provider<DateTime?>(
  (ref) => DateTime.tryParse(
    ref.watch(settingsProvider).value?[SettingKey.backupBegun] ?? '',
  ),
);

/// How old the last backup is before the user hears of it (`TRU-002`
/// acceptance 5).
enum BackupReminder {
  week(Duration(days: 7)),
  month(Duration(days: 30)),
  quarter(Duration(days: 91)),
  never(null);

  new(this.delay);

  final Duration? delay;
}

final backupReminderProvider = Provider<BackupReminder>((ref) {
  final chosen = ref.watch(settingsProvider).value?[SettingKey.backupReminder];
  return BackupReminder.values.asNameMap()[chosen] ?? BackupReminder.month;
});

/// Whether the last backup is too old and something was written since, or there
/// has been something for as long and no backup at all.
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final backupDueProvider = FutureProvider.autoDispose<bool>((ref) async {
  ref.watch(todayProvider);
  final last = ref.watch(lastBackupProvider);
  final delay = ref.watch(backupReminderProvider).delay;
  if (delay == null) return false;
  final now = ref.watch(clockProvider)();
  final backup = ref.watch(storeProvider).backup;
  final since = last?.at ?? await backup.beganAt();
  if (since == null || since.add(delay).isAfter(now)) return false;
  return last == null || await backup.changedSince(last.at, now: now);
}, retry: (_, _) => null);

/// The ledger does not hold together: what is wrong would come back with it
/// (`ENG-014` rule 4).
final class BackupBlocked implements Exception {
  const new();

  @override
  String toString() => 'Backup blocked'; // not shown: a log
}

/// The file of a backup before it has a place, when its rows were read, and
/// what its passphrase is known by.
typedef SealedBackup = ({Uint8List file, DateTime madeAt, String mark});

/// A backup that was opened and tried out: nothing of it is in the ledger yet.
typedef OpenedBackup = ({Backup backup, int bytes, int entries, String mark});

final backupsProvider = Provider<Backups>(
  (ref) => Backups(
    files: ref.watch(backupFilesProvider),
    change: ref.watch(changeProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Saves the ledger in a file of the user, and puts one back.
final class Backups {
  new({
    required this._files,
    required this._change,
    required this._clock,
    this._cost = usualCost,
  });

  /// What the key of a new file costs. A test makes it cheap.
  final KeyCost _cost;
  final BackupFiles _files;
  final Change Function() _change;
  final DateTime Function() _clock;
  bool _isPicking = false;

  /// Seals what is in [store], for whoever knows the [passphrase].
  Future<SealedBackup> seal(
    Store store,
    String passphrase, {
    Progress? onProgress,
  }) async {
    final change = _change();
    final rows = (await store.backup.read(change)).rows;
    if (rows == null) throw const BackupBlocked();
    final (file, mark) = await (
      writeBackup(
        (rows: rows, madeAt: change.at),
        passphrase,
        cost: _cost,
        onProgress: onProgress,
      ),
      _markOf(passphrase),
    ).wait;
    return (file: file, madeAt: change.at, mark: mark);
  }

  /// With a salt of its own: it says nothing of the file.
  Future<String> _markOf(String passphrase) async =>
      PassphraseMark.of(await sharedKeyOf(passphrase, cost: _cost));

  /// Asks where to keep a [sealed] backup. False when the user closed the
  /// dialog.
  Future<bool> keep(Store store, SealedBackup sealed) async {
    final settings = store.settings;
    final now = _clock().toUtc();
    // Seen again only when the app is closed before the end.
    await settings.write(
      SettingKey.backupBegun,
      now.toIso8601String(),
      now: now,
    );
    var isKept = false;
    try {
      isKept = await _files.save(
        backupNameAt(sealed.madeAt.toLocal()),
        sealed.file,
      );
    } finally {
      await store.together(() async {
        await settings.forget(SettingKey.backupBegun);
        if (!isKept) return;
        for (final (key, value) in [
          (SettingKey.backupAt, sealed.madeAt.toIso8601String()),
          (SettingKey.backupSize, '${sealed.file.length}'),
          (SettingKey.lockPassphrase, sealed.mark),
        ]) {
          await settings.write(key, value, now: now);
        }
      });
    }
    return isKept;
  }

  /// The bytes of a file that the user picks. Null when they closed the dialog.
  Future<Uint8List?> pick() async {
    // A second tap, before the dialog covers the button: the phone has one
    // dialog, and what the first one brings must stay.
    if (_isPicking) return null;
    _isPicking = true;
    try {
      return await _files.pick();
    } finally {
      _isPicking = false;
    }
  }

  /// Opens a [file] and tries it out beside the ledger: what is wrong with it
  /// is known before anything is asked.
  Future<OpenedBackup> open(
    Uint8List file,
    String passphrase, {
    Progress? onProgress,
  }) async {
    final backup = await readBackup(file, passphrase, onProgress: onProgress);
    return (
      backup: backup,
      bytes: file.length,
      entries: await BackupRepository.rehearse(backup.rows),
      mark: await _markOf(passphrase),
    );
  }

  /// Puts an [opened] backup in the place of what is in [store].
  Future<void> restore(Store store, OpenedBackup opened) =>
      store.backup.restore(
        opened.backup.rows,
        madeAt: opened.backup.madeAt,
        size: opened.bytes,
        passphraseMark: opened.mark,
        change: _change(),
      );
}

/// The name of the file of a backup. With the time: two of one day do not take
/// each other's place. The same in each language, and in the order of the days
/// in a list.
String backupNameAt(DateTime now) {
  String two(int number) => '$number'.padLeft(2, '0');
  final day = '${now.year}-${two(now.month)}-${two(now.day)}';
  // not shown: the name of a file
  return 'expense-manager-$day-${two(now.hour)}${two(now.minute)}.backup';
}

/// What the first page says once a backup came back, until it was read.
sealed class RestoreNews {
  const new();
}

final class BackupCameBack extends RestoreNews {
  const new(this.entries);

  final int entries;
}

/// What did not open was erased, and the backup did not take its place.
final class BackupDidNotComeBack extends RestoreNews {
  const new();
}

/// The ledger was erased because the user asked for it. Said only when the new
/// one does not open: the first page shows it by itself.
final class LedgerStartedOver extends RestoreNews {
  const new();
}

/// It outlives the pages: they close when the ledger is opened again.
final restoreNewsProvider = NotifierProvider<RestoreNewsKept, RestoreNews?>(
  RestoreNewsKept.new,
);

final class RestoreNewsKept extends Notifier<RestoreNews?> {
  @override
  RestoreNews? build() => null;

  /// Said on the first page from now on.
  // A setter would hide that a page changes.
  // ignore: use_setters_to_change_properties
  void tell(RestoreNews news) => state = news;

  void wasRead() => state = null;
}
