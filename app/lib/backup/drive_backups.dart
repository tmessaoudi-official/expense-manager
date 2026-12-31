import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';
import 'dart:typed_data';

import 'package:drive_access/drive_access.dart';
import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/backup_header.dart';
import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/backup/passphrase_mark.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/drive_client.dart';
import 'package:expense_manager/platform/network.dart';
import 'package:expense_manager/platform/secure_key_vault.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' show BaseClient;
import 'package:store/store.dart';

/// How often the ledger goes to Drive, when something changed.
enum DriveFrequency {
  day(1),
  week(7),
  month(30),
  never(null);

  new(this.days);

  final int? days;

  static DriveFrequency? of(String? name) => values.asNameMap()[name];
}

/// Why backups do not go to Drive, when the user can do something about it.
enum DriveTrouble {
  /// They have to connect again.
  connect,

  /// There is no room left there.
  full,

  /// Drive said no, or what it holds is not what was sent.
  refused,

  /// The phone lost the key: the passphrase is asked for again.
  key;

  static DriveTrouble? of(String? name) => values.asNameMap()[name];
}

/// How one run ended.
enum DriveRun {
  sent,

  /// Not switched on, too early, or nothing changed.
  notDue,

  /// There is nothing in the ledger.
  empty,

  /// Another one is at work.
  busy,

  /// The ledger does not hold together (`ENG-014` rule 4).
  blocked,

  /// Drive was not reached, or the ledger was replaced meanwhile. Later.
  later,

  /// The services of Google are not there. The phone may have them tomorrow.
  noServices,

  /// See [DriveTrouble], which was noted.
  trouble,
}

/// The phone did not keep what has to outlive the app.
final class DriveNotKept implements Exception {
  const new();

  @override
  String toString() => 'Not kept by the phone'; // not shown: a log
}

/// Null where the app has no way to Drive: on an iPhone, for now. Nothing of it
/// is shown there.
final driveAccessProvider = Provider<DriveAccess?>(
  (ref) => Platform.isAndroid ? const PhoneDriveAccess() : null,
);

final driveBackupsProvider = Provider<DriveBackups?>(
  (ref) => switch (ref.watch(driveAccessProvider)) {
    final access? => DriveBackups(
      access: access,
      secrets: ref.watch(secretsProvider),
      network: ref.watch(networkProvider),
      change: ref.watch(changeProvider),
    ),
    null => null,
  },
);

/// The Google account that is connected on this phone. Read again once it is
/// another, and with each ledger that opens: erasing takes it away.
final driveAccountProvider = FutureProvider<String?>((ref) async {
  ref.watch(_ledgerProvider);
  return await ref.watch(driveBackupsProvider)?.account();
}, retry: (_, _) => null);

/// Whether a passphrase was given on this phone, and is still held as a key.
final driveKeyProvider = FutureProvider<bool>((ref) async {
  ref.watch(_ledgerProvider);
  return await ref.watch(driveBackupsProvider)?.hasKey() ?? false;
}, retry: (_, _) => null);

final _ledgerProvider = Provider<Object?>(
  (ref) => ref.watch(openingProvider.select((opening) => opening.value)),
);

/// What of it belongs to this ledger.
typedef DriveSettings = ({
  DriveFrequency? frequency,
  DateTime? sentAt,
  DateTime? awaitedSince,
  DriveTrouble? trouble,
});

final driveSettingsProvider = Provider<DriveSettings>(
  (ref) => _read(ref.watch(settingsProvider).value ?? const {}),
);

DriveSettings _read(Map<SettingKey, String> settings) => (
  frequency: DriveFrequency.of(settings[SettingKey.driveFrequency]),
  sentAt: DateTime.tryParse(settings[SettingKey.driveSentAt] ?? ''),
  awaitedSince: DateTime.tryParse(settings[SettingKey.driveAwaitedSince] ?? ''),
  trouble: DriveTrouble.of(settings[SettingKey.driveTrouble]),
);

/// What the user has to know without looking for it.
enum DriveNotice {
  /// The account is connected, and this ledger is not sent: it was put back, or
  /// is a new one.
  off,
  connect,
  full,
  refused,
  key,

  /// One should have gone, and nothing arrived for too long.
  late,
}

/// How many days later than chosen a backup may be before it is told.
const _grace = 3;

/// Whether something the user wrote after [sentAt] has waited for as long.
Future<bool> _hasWaited(
  BackupRepository backup,
  DateTime sentAt, {
  required DateTime now,
}) => backup.changedSince(
  sentAt,
  now: now.subtract(const Duration(days: _grace)),
);

// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final driveNoticeProvider = FutureProvider.autoDispose<DriveNotice?>((
  ref,
) async {
  ref.watch(todayProvider);
  final (:frequency, :sentAt, :awaitedSince, :trouble) = ref.watch(
    driveSettingsProvider,
  );
  final now = ref.watch(clockProvider)();
  // Not known yet is not "nothing chosen".
  if (!ref.watch(settingsProvider).hasValue) return null;
  if (await ref.watch(driveAccountProvider.future) == null) {
    // The phone lost it.
    return frequency?.days == null ? null : DriveNotice.connect;
  }
  final backup = ref.watch(storeProvider).backup;
  final began = await backup.beganAt();
  if (began == null) return null;
  if (frequency == null) return DriveNotice.off;
  final days = frequency.days;
  if (days == null) return null;
  if (trouble != null) {
    return switch (trouble) {
      DriveTrouble.connect => DriveNotice.connect,
      DriveTrouble.full => DriveNotice.full,
      DriveTrouble.refused => DriveNotice.refused,
      DriveTrouble.key => DriveNotice.key,
    };
  }
  // Before there was something in the ledger, nothing was waited for.
  final last = switch (awaitedSince ?? sentAt) {
    final at? when at.isAfter(began) => at,
    _ => began,
  };
  final isLate =
      dayOf(now).daysSince(dayOf(last.toLocal())) >= days + _grace &&
      (awaitedSince != null ||
          sentAt == null ||
          await _hasWaited(backup, sentAt, now: now));
  return isLate ? DriveNotice.late : null;
}, retry: (_, _) => null);

/// The backups that go to the Google Drive of the user, sealed on the phone
/// before they leave it (docs/spec/06-architecture.md §9). Until the user has
/// connected an account and chosen how often, for this very ledger, nothing is
/// sent.
final class DriveBackups {
  new({
    required this._access,
    required this._secrets,
    required this._network,
    required this._change,
    this._cost = usualCost,
    this._patience = DriveClient.patience,
  });

  /// The app itself deletes what is beyond, of this install only.
  static const kept = 10;

  /// A folder the user sees in their Drive.
  static const folderName = 'Expense Manager'; // not shown: the name of the app

  /// A run that began before that was cut: the longest one takes less.
  static const _longest = Duration(minutes: 10);

  final DriveAccess _access;
  final Secrets _secrets;
  final BaseClient _network;
  final Change Function() _change;

  /// What the key costs. A test makes it cheap.
  final KeyCost _cost;

  /// How long the services of Google are waited for when no page is shown.
  final Duration _patience;

  Future<String?> account() => _secrets.read(.driveAccount);

  /// Whether a passphrase was given on this phone, and is still held as a key.
  Future<bool> hasKey() async => await _key() != null;

  Future<SharedKey?> _key() async =>
      SharedKey.read(await _secrets.read(.driveKey));

  /// Lets the user choose an account on the page of Google. Nothing is sent.
  /// Throws [DriveRefused], or [DriveNotKept].
  Future<void> connect(Store store) async {
    // The user may stay on that page for as long as they like.
    final address = await _with(
      () => _tokenOf(_access.connect),
      (drive) => drive.account(),
    );
    // Throws when the app was erased meanwhile: nothing is kept of it then.
    await store.settings.read(.driveTrouble);
    final former = await account();
    await _install();
    if (!await _secrets.write(.driveAccount, address)) {
      throw const DriveNotKept();
    }
    await store.together(() async {
      final settings = store.settings;
      if (DriveTrouble.of(await settings.read(.driveTrouble)) == .connect) {
        await settings.forget(.driveTrouble);
      }
      // What lies on the Drive of another account is of no use to this one.
      if (former != null && former != address) {
        await settings.forget(.driveSentAt);
        await settings.forget(.driveRun);
        if (_isOn(await settings.read(.driveFrequency))) {
          await _await(settings);
        }
      }
    });
  }

  /// What the backups of this install are known by.
  Future<String> _install() async {
    if (await _secrets.read(.driveInstall) case final known?) return known;
    // Drawn, and not the identifier of a row: that one tells when it was made.
    final chance = Random.secure();
    final made = [
      for (var i = 0; i < 16; i++)
        chance.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    if (!await _secrets.write(.driveInstall, made)) throw const DriveNotKept();
    return made;
  }

  /// Forgets the account and the key on this phone. What lies on Drive stays,
  /// and so does the permission at Google: another phone may need it.
  Future<void> disconnect(Store store) async {
    // First what would send again.
    await store.together(() async {
      for (final key in const [
        SettingKey.driveFrequency,
        SettingKey.driveSentAt,
        SettingKey.driveAwaitedSince,
        SettingKey.driveTrouble,
        // One under way stops before its bytes go.
        SettingKey.driveRun,
      ]) {
        await store.settings.forget(key);
      }
    });
    final isGone = await _secrets.forget(.driveAccount);
    if (!await _secrets.forget(.driveKey) || !isGone) {
      throw const DriveNotKept();
    }
  }

  /// Seals with this [passphrase] from now on, and sends at the next run
  /// whatever was sent before: the older ones do not open with it. Without a
  /// [frequency], the one that was chosen stays.
  Future<void> choosePassphrase(
    Store store,
    String passphrase, [
    DriveFrequency? frequency,
  ]) async {
    final made = await sharedKeyOf(passphrase, cost: _cost);
    final former = await _secrets.read(.driveKey);
    try {
      if (!await _secrets.write(.driveKey, made.write())) {
        throw const DriveNotKept();
      }
      // The one that will be used is the one the phone gives back.
      final key = await _key();
      if (key == null || !await opensWith(key, passphrase)) {
        throw const DriveNotKept();
      }
      await _choose(store, frequency, isAnotherKey: true);
      // The user hears that it was not done: then it was not.
    } catch (_) {
      await (former == null
          ? _secrets.forget(.driveKey)
          : _secrets.write(.driveKey, former));
      rethrow;
    }
  }

  Future<void> chooseFrequency(Store store, DriveFrequency frequency) =>
      _choose(store, frequency, isAnotherKey: false);

  Future<void> _choose(
    Store store,
    DriveFrequency? frequency, {
    required bool isAnotherKey,
  }) => store.together(() async {
    final settings = store.settings;
    final former = await settings.read(.driveFrequency);
    final chosen = frequency?.name ?? former;
    if (chosen != null) {
      await settings.write(.driveFrequency, chosen, now: _change().at);
    }
    if (isAnotherKey) await settings.forget(.driveTrouble);
    // One under way is not what the user wants any more.
    if (isAnotherKey || !_isOn(chosen)) await settings.forget(.driveRun);
    if (!_isOn(chosen)) {
      await settings.forget(.driveAwaitedSince);
    } else if (isAnotherKey || !_isOn(former)) {
      await settings.forget(.driveAwaitedSince);
      await _await(settings);
    }
  });

  static bool _isOn(String? frequency) =>
      DriveFrequency.of(frequency)?.days != null;

  /// The next run sends, whether something changed or not. It is waited for
  /// from now on, or already was [since].
  Future<void> _await(SettingRepository settings, {DateTime? since}) async {
    if (await settings.read(.driveAwaitedSince) != null) return;
    final now = _change().at;
    await settings.write(
      .driveAwaitedSince,
      (since ?? now).toUtc().toIso8601String(),
      now: now,
    );
  }

  /// Every backup of the app on this Drive, the newest first.
  Future<List<DriveFile>> list(Store store) async {
    final account = await _connected();
    final files = await _ask(account, (drive) => drive.list());
    final install = await _secrets.read(.driveInstall);
    if (!files.any((file) => file.install == install)) {
      await store.together(() async {
        final settings = store.settings;
        final sentAt = DateTime.tryParse(
          await settings.read(.driveSentAt) ?? '',
        );
        if (sentAt == null || !_isOn(await settings.read(.driveFrequency))) {
          return;
        }
        // They were deleted elsewhere. One that is late stays late.
        final isWaiting = await _hasWaited(
          store.backup,
          sentAt,
          now: _change().at,
        );
        await _await(settings, since: isWaiting ? sentAt : null);
      });
    }
    return files;
  }

  /// The bytes of [file]. Throws [DriveRefused].
  Future<Uint8List> download(DriveFile file, {Progress? onProgress}) async {
    final account = await _connected();
    return await _ask(
      account,
      (drive) => drive.download(
        file.id,
        onProgress: (bytes) => onProgress?.call(shareOf(bytes, file.bytes)),
      ),
    );
  }

  /// Puts [file] in the trash of Drive. False for the last one that is left,
  /// which stays.
  Future<bool> trash(DriveFile file) async {
    final account = await _connected();
    // As it is now, whatever the page showed.
    final files = await _ask(account, (drive) => drive.list());
    if (!files.any((one) => one.id != file.id)) return false;
    await _ask(account, (drive) => drive.trash(file.id));
    return true;
  }

  /// Sends the ledger when it is time, or at once when the user [asked].
  Future<DriveRun> send(Store store, {bool asked = false}) async {
    final account = await this.account();
    if (account == null) return .notDue;
    final change = _change();
    final claim = change.at.toUtc().toIso8601String();
    final refusal = await store.together(
      () => _claim(store, claim, change, asked: asked),
    );
    if (refusal != null) return refusal;
    try {
      return await _run(store, account, claim, change);
    } on DriveRefused catch (error) {
      if (error.problem == .noServices) return .noServices;
      final trouble = switch (error.problem) {
        .connect => DriveTrouble.connect,
        .full => DriveTrouble.full,
        .refused || .notABackup || .gone => DriveTrouble.refused,
        .later || .noServices => null,
      };
      if (trouble == null) return .later;
      await _note(store, trouble, claim);
      return .trouble;
    } finally {
      await store.together(() async {
        if (await store.settings.read(.driveRun) == claim) {
          await store.settings.forget(.driveRun);
        }
      });
    }
  }

  /// [send] when nobody looks: it never complains. What the user has to know is
  /// noted, see [driveNoticeProvider].
  Future<void> sendWhenDue(Store store) async {
    try {
      await send(store);
      // Whatever it is, the app goes on. The next run tries again.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {}
  }

  /// Takes the turn, or says why not.
  Future<DriveRun?> _claim(
    Store store,
    String claim,
    Change change, {
    required bool asked,
  }) async {
    final settings = store.settings;
    final frequency = DriveFrequency.of(await settings.read(.driveFrequency));
    if (frequency == null) return .notDue;
    if (DateTime.tryParse(await settings.read(.driveRun) ?? '') case final at?
        // One of a clock that was ahead is of no run.
        when !at.isAfter(change.at) && change.at.difference(at) < _longest) {
      return .busy;
    }
    if (!await store.backup.hasSomething()) return .empty;
    if (!asked && !await _isDue(store, frequency, change)) return .notDue;
    await settings.write(.driveRun, claim, now: change.at);
    return null;
  }

  static Future<bool> _isDue(
    Store store,
    DriveFrequency frequency,
    Change change,
  ) async {
    final days = frequency.days;
    if (days == null) return false;
    if (await store.settings.read(.driveAwaitedSince) != null) return true;
    final last = DateTime.tryParse(
      await store.settings.read(.driveSentAt) ?? '',
    );
    if (last == null || last.isAfter(change.at)) return true;
    return change.today.daysSince(dayOf(last.toLocal())) >= days &&
        await store.backup.changedSince(last, now: change.at);
  }

  Future<DriveRun> _run(
    Store store,
    String account,
    String claim,
    Change change,
  ) async {
    final key = await _key();
    if (key == null) {
      await _note(store, .key, claim);
      return .trouble;
    }
    final install = await _install();
    final rows = (await store.backup.read(change)).rows;
    if (rows == null) return .blocked;
    final sealed = await writeBackupWith(key, (rows: rows, madeAt: change.at));
    final folder = await _ask(account, (drive) => drive.folder(folderName));
    final phone = await _phone();
    // The user may have changed their mind while it was made, and while Drive
    // answered.
    Future<bool> isWanted() => _isWanted(store, account, key, claim);
    if (!await isWanted()) return .later;
    final sent = await _ask(
      account,
      (drive) => drive.send(
        sealed.file,
        folder: folder,
        name: backupNameAt(change.at.toLocal()),
        madeAt: change.at,
        phone: phone,
        install: install,
        isWanted: isWanted,
      ),
    );
    if (!await _isWhole(account, sent, sealed)) {
      await _ask(account, (drive) => drive.trash(sent.id));
      throw const DriveRefused(.refused);
    }
    final isNoted = await store.together(() async {
      final settings = store.settings;
      // Gone when another ledger, account or passphrase took the place of
      // these, or none did.
      if (await settings.read(.driveRun) != claim) return false;
      for (final (name, value) in [
        (SettingKey.driveSentAt, claim),
        (SettingKey.backupAt, claim),
        (SettingKey.backupSize, '${sealed.file.length}'),
        (SettingKey.lockPassphrase, PassphraseMark.of(key)),
      ]) {
        await settings.write(name, value, now: change.at);
      }
      await settings.forget(.driveTrouble);
      await settings.forget(.driveAwaitedSince);
      return true;
    });
    if (!isNoted) return .later;
    await _prune(account, install, sent.id);
    return .sent;
  }

  /// Not when there is another account, passphrase or ledger meanwhile, or
  /// none.
  Future<bool> _isWanted(
    Store store,
    String account,
    SharedKey key,
    String claim,
  ) async =>
      await this.account() == account &&
      listEquals((await _key())?.salt, key.salt) &&
      // Last: each choice of the user takes the claim away.
      await store.settings.read(.driveRun) == claim;

  /// What the phone calls itself is of use to the user only.
  Future<String> _phone() async {
    try {
      return await _access.phone();
    } on DriveAccessRefused {
      return '';
    }
  }

  /// Whether Drive holds just what was sent.
  Future<bool> _isWhole(
    String account,
    DriveFile sent,
    MarkedFile sealed,
  ) async {
    // It may need a moment to count them.
    final held = sent.sha256 == null
        ? await _ask(account, (drive) => drive.file(sent.id))
        : sent;
    if (held.bytes != sealed.file.length) return false;
    if (held.sha256 case final mark?) return mark == sealed.sha256;
    final back = await _ask(account, (drive) => drive.download(sent.id));
    return listEquals(back, sealed.file);
  }

  /// Puts the oldest ones of this install in the trash, now that a newer one is
  /// known to be whole.
  Future<void> _prune(String account, String install, String sentId) async {
    try {
      final files = await _ask(account, (drive) => drive.list());
      final mine = files.where((file) => file.install == install).toList();
      if (!mine.any((file) => file.id == sentId)) return;
      for (final file in mine.skip(kept)) {
        if (file.id == sentId) continue;
        await _ask(account, (drive) => drive.trash(file.id));
      }
    } on DriveRefused {
      // The next run does it.
    }
  }

  Future<void> _note(Store store, DriveTrouble trouble, String claim) =>
      store.together(() async {
        if (await store.settings.read(.driveRun) != claim) return;
        await store.settings.write(
          .driveTrouble,
          trouble.name,
          now: _change().at,
        );
      });

  Future<String> _connected() async =>
      await account() ?? (throw const DriveRefused(.connect));

  /// One question to Drive.
  Future<T> _ask<T>(
    String account,
    Future<T> Function(DriveClient drive) what,
  ) => _with(() => _tokenOf(() => _soon(_access.token(account))), what);

  /// A token that is refused is asked for anew, once.
  Future<T> _with<T>(
    Future<String> Function() token,
    Future<T> Function(DriveClient drive) what,
  ) async {
    final first = await token();
    try {
      return await what(DriveClient(_network, first));
    } on DriveRefused catch (error) {
      if (error.problem != .connect) rethrow;
      await _soon(_access.forget(first));
    }
    return await what(DriveClient(_network, await token()));
  }

  /// Without a page, the services of Google answer at once or are not there.
  Future<T> _soon<T>(Future<T> answer) => answer.timeout(
    _patience,
    onTimeout: () => throw const DriveRefused(.later),
  );

  static Future<String> _tokenOf(Future<String> Function() ask) async {
    try {
      return await ask();
    } on DriveAccessRefused catch (error) {
      throw _reasonOf(error);
    }
  }

  static DriveRefused _reasonOf(DriveAccessRefused error) =>
      DriveRefused(switch (error.problem) {
        .needsUser => .connect,
        .unavailable => .later,
        .noServices => .noServices,
      });
}
