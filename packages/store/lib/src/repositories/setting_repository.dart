import 'package:store/src/database.dart';

/// Everything that is kept as a preference.
enum SettingKey {
  language('language', travels: true),

  /// Whether the accounts are also shown in the common currency.
  accountsCombined('accounts.combined', travels: true),

  /// Whether the results of the months are first shown without the occasional
  /// expenses (`LED-013`).
  occasionalOut('reports.without_occasional', travels: true),

  /// The same for the budgets.
  budgetsOccasionalOut('budgets.without_occasional', travels: true),
  lastAccount('entry.account', travels: true),
  lastCurrency('entry.currency', travels: true),

  /// An entry half typed.
  draft('entry.draft', travels: false),

  /// The day of the last look at the ledger, and how much it found.
  healthDay('health.checked_on', travels: false),
  healthCount('health.breaches', travels: false),

  /// The last backup that was saved, or restored: the instant its rows were
  /// read, and its size in bytes.
  backupAt('backup.made_at', travels: false),
  backupSize('backup.size', travels: false),

  /// One whose end was not seen yet: the instant it began.
  backupBegun('backup.begun_at', travels: false),

  /// How old the last one may be before the user hears of it.
  backupReminder('backup.reminder', travels: true),

  /// How often this ledger goes to the Google Drive of the user. Without it,
  /// never.
  driveFrequency('drive.frequency', travels: false),

  /// The instant the rows of the last one that is there were read.
  driveSentAt('drive.sent_at', travels: false),

  /// Since when a new one is waited for, whatever changed: the user switched it
  /// on, or gave another passphrase or account. Gone once one has arrived.
  driveAwaitedSince('drive.awaited_since', travels: false),

  /// Why the last try did not succeed, when the user can do something about it.
  driveTrouble('drive.trouble', travels: false),

  /// The instant a run began that has not ended.
  driveRun('drive.running_since', travels: false),

  /// When another ledger took the place of the one that was here.
  restoredAt('backup.restored_at', travels: false);

  new(this.key, {required this.travels});

  final String key;

  /// Whether it goes into a backup (06-architecture.md §9). What only holds for
  /// this phone, or would tell of another ledger, stays.
  final bool travels;

  static final Map<String, SettingKey> _byKey = {
    for (final one in values) one.key: one,
  };

  /// Null for one that another version kept.
  static SettingKey? of(String key) => _byKey[key];
}

/// Preferences of this phone, as text under a key.
final class SettingRepository {
  const new(this._db);

  final StoreDatabase _db;

  Future<String?> read(SettingKey key) async {
    final query = _db.select(_db.settingTable)
      ..where((row) => row.key.equals(key.key));
    return (await query.getSingleOrNull())?.value;
  }

  /// All preferences, again after each change.
  Stream<Map<SettingKey, String>> watchAll() => _db
      .select(_db.settingTable)
      .watch()
      .map(
        (rows) => {for (final row in rows) ?SettingKey.of(row.key): row.value},
      );

  Future<void> forget(SettingKey key) => (_db.delete(
    _db.settingTable,
  )..where((row) => row.key.equals(key.key))).go();

  Future<void> write(SettingKey key, String value, {required DateTime now}) =>
      _db
          .into(_db.settingTable)
          .insertOnConflictUpdate(
            SettingRow(key: key.key, value: value, updatedAt: now),
          );
}
