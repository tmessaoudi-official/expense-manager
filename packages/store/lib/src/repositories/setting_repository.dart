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

  /// On until it is switched off.
  usualOccasionalOut('usual.without_occasional', travels: true),

  /// Whether no amount is shown until the user asks (`TRU-004`).
  amountsHidden('screen.amounts_hidden', travels: true),

  /// Whether the transactions are seen as a calendar (`FOR-008`).
  transactionsCalendar('transactions.calendar', travels: true),
  lastAccount('entry.account', travels: true),
  lastCurrency('entry.currency', travels: true),

  /// What was said of the categories until then teaches nothing (`RUL-004`), in
  /// milliseconds since 1970.
  learnsSince('categories.learn_since', travels: true),

  /// The day from which what came from another app teaches the categories: how
  /// the user lived before it is not how they live now (`ENG-043` rule 13).
  importedSince('categories.imported_since', travels: true),

  /// What the user said of the file of another app, until it is brought in. By
  /// the identifiers of that file, so that it can be picked again.
  movingAnswers('moving.answers', travels: false),

  /// What was pointed out and put away, and the kinds that are not wanted
  /// (`GRD-010`).
  insightsPutAway('insights.put_away', travels: true),
  insightsOff('insights.off', travels: true),

  /// Whether Hijri dates stand beside the others, on until it is switched off,
  /// and the starts of months that the user moved, as `HijriCalendar` writes
  /// them (`SET-006`).
  hijriDates('dates.hijri', travels: true),
  hijriStarts('dates.hijri_starts', travels: true),
  hijriLetters('dates.hijri_letters', travels: true),

  /// Whether the photo of a receipt is kept once its expense is saved, on until
  /// it is switched off (`DCN-026`).
  receiptPhotos('capture.keep_receipt_photo', travels: true),

  /// Whose threshold zakat follows, what a fall below it does when it is not
  /// what ships, and the day the year starts as the user knows it (`ZAK-001`).
  zakatCountry('zakat.country', travels: true),
  zakatRule('zakat.rule', travels: true),
  zakatStart('zakat.start', travels: true),

  /// Whether the user wants no more of the first steps (`SET-001`).
  firstStepsPutAway('start.steps_put_away', travels: true),

  /// The month in which the user wants to hear no more of the accounts to
  /// check, as `2027-01`, and whether their card is wanted at all (`LED-022`).
  checkPutOff('accounts.check_put_off', travels: true),
  checkCardOff('accounts.check_card_off', travels: true),

  /// When reminders fire (`ENG-012`), in minutes since midnight, the hours when
  /// none does, as `1320-480`, and the kinds that are not wanted.
  reminderMinute('reminders.minute', travels: true),
  reminderQuiet('reminders.quiet', travels: true),
  remindersOff('reminders.off', travels: true),

  /// Whether they say how much.
  reminderAmounts('reminders.amounts', travels: true),

  /// The user was told why the phone asks for them, once.
  remindersAsked('reminders.asked', travels: false),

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
  restoredAt('backup.restored_at', travels: false),

  /// The lock of the app (`TRU-001`). It belongs to the phone: a restore leaves
  /// it as it is. What the PIN is known by. Without it, there is no lock.
  lockPin('lock.pin', travels: false, isOfPhone: true),

  /// How many wrong PINs in a row, and the uptime of the phone when the wait
  /// after the last one began, in milliseconds.
  lockFailures('lock.failures', travels: false, isOfPhone: true),
  lockWaitsSince('lock.waits_since', travels: false, isOfPhone: true),

  /// Whether a finger or a face opens the app too.
  lockBiometrics('lock.biometrics', travels: false, isOfPhone: true),

  /// How long the app may be left before it locks.
  lockTimeout('lock.timeout_seconds', travels: false, isOfPhone: true),

  /// What the passphrase of the last backup is known by, lock or no lock.
  lockPassphrase('lock.passphrase', travels: false, isOfPhone: true);

  new(this.key, {required this.travels, this.isOfPhone = false});

  final String key;

  /// Whether it goes into a backup (06-architecture.md §9). What only holds for
  /// this phone, or would tell of another ledger, stays.
  final bool travels;

  /// Whether it stays when another ledger takes the place of this one.
  final bool isOfPhone;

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

  /// Whether occasional expenses are out of what is usual (`ENG-016` rule 8).
  Future<bool> leavesOccasionalOutOfUsual() async =>
      await read(.usualOccasionalOut) != 'no';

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

  /// Writes what [become] makes of the value that is there, so that two changes
  /// one after the other both hold. Null forgets it.
  Future<void> change(
    SettingKey key,
    String? Function(String? value) become, {
    required DateTime now,
  }) => _db.transaction(
    () async => await writeAll({key: become(await read(key))}, now: now),
  );

  /// All of [values] or none of them. Null forgets one.
  Future<void> writeAll(
    Map<SettingKey, String?> values, {
    required DateTime now,
  }) => _db.transaction(() async {
    for (final MapEntry(:key, :value) in values.entries) {
      await (value == null ? forget(key) : write(key, value, now: now));
    }
  });
}
