import 'dart:io';
import 'dart:typed_data';

import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/src/opening/key_vault.dart';
import 'package:store/src/opening/replaced.dart';
import 'package:store/src/store.dart';

/// The names of everything the ledger puts in its folder.
abstract final class LedgerFiles {
  static const database = 'ledger.db';

  /// There from the first start until the empty ledger is whole. A ledger
  /// without tables is a first start that was killed when this is beside it,
  /// and lost data when it is not.
  static const firstRun = 'first_run';

  /// There from the moment the user had everything erased until nothing is
  /// left.
  static const erasing = 'erasing';

  /// There from the moment a ledger was deleted for the user who asked for it
  /// until a new one opens. It says so at the next start too, and nothing is
  /// ever deleted because of it.
  static const erased = 'erased';
}

/// Who opens. The background task never creates, migrates or repairs: it leaves
/// that to the app and tries again another day.
enum Opener { app, background }

/// How an opening ended (docs/spec/06-architecture.md §5.2, "Start-up states").
sealed class StoreOpening {
  const new();
}

final class StoreOpened extends StoreOpening {
  const new(this.store, {required this.isFirstRun});

  final Store store;
  final bool isFirstRun;
}

/// The recovery screen: try again, restore a backup, or start over.
final class StoreNeedsRecovery extends StoreOpening {
  const new(this.reason);

  final RecoveryReason reason;
}

enum RecoveryReason {
  /// There is a database and no key for it.
  keyAbsent,

  /// There is a database, and the phone cannot read its key.
  keyUnreadable,

  /// The key and the database do not fit, or the database is damaged.
  doesNotOpen,

  /// The database is missing, and other files of a ledger are there.
  halfRestored,

  /// First run, and the phone did not keep the key it was given.
  keyNotKept,
}

/// The database was written by a newer version of the app. Only an update of
/// the app helps, so starting over is not offered.
final class StoreIsNewer extends StoreOpening {
  const new();
}

/// Nothing to do now and nothing to show: the phone is still locked, or this is
/// the background task and the app has work to do first.
final class StoreNotReady extends StoreOpening {
  const new();
}

/// Opens the ledger in [folder], or says why not. A new key is made in one case
/// only: no file of the ledger exists.
///
/// One opening at a time: two first runs side by side would each make a key,
/// and the ledger would keep the one that the phone forgot.
Future<StoreOpening> openStore({
  required Directory folder,
  required KeyVault vault,
  required Uint8List Function() newKey,
  Opener opener = Opener.app,
}) {
  final opening = _previous.then(
    (_) => _openStore(folder, vault, newKey, opener),
  );
  _previous = opening.then((_) {}, onError: (_) {});
  return opening;
}

Future<void> _previous = Future.value();

Future<StoreOpening> _openStore(
  Directory folder,
  KeyVault vault,
  Uint8List Function() newKey,
  Opener opener,
) async {
  final reading = await vault.read();
  if (reading is KeyLocked) return const StoreNotReady();

  if (isErasing(folder)) {
    if (opener == Opener.background) return const StoreNotReady();
    await _erase(folder);
  }
  final file = File('${folder.path}/${LedgerFiles.database}');
  final firstRun = File('${folder.path}/${LedgerFiles.firstRun}');
  Uint8List key;
  if (!file.existsSync()) {
    if (opener == Opener.background) return const StoreNotReady();
    if (_ledgerFiles(folder).isNotEmpty) {
      return const StoreNeedsRecovery(RecoveryReason.halfRestored);
    }
    key = newKey();
    // Key first, database second. Killed in between, the next start finds a key
    // without a database, which is a first run again.
    if (!await _keeps(vault, key)) {
      return const StoreNeedsRecovery(RecoveryReason.keyNotKept);
    }
    await firstRun.create(recursive: true);
  } else {
    switch (reading) {
      case KeyFound(key: final found) when found.length == keyLength:
        key = found;
      case KeyAbsent():
        return const StoreNeedsRecovery(RecoveryReason.keyAbsent);
      case KeyFound() || KeyUnreadable() || KeyLocked():
        return const StoreNeedsRecovery(RecoveryReason.keyUnreadable);
    }
  }
  final isFirstRun = opener == Opener.app && firstRun.existsSync();
  final opening = await _open(file, key, opener, isFirstRun: isFirstRun);
  if (isFirstRun && opening is StoreOpened) {
    if (isErased(folder)) {
      await File('${folder.path}/${LedgerFiles.erased}').delete();
    }
    await firstRun.delete();
  }
  if (opener == Opener.app && opening is StoreOpened) {
    await ReplacedLedgers.forgetFormer(folder);
  }
  return opening;
}

/// From here on the ledger in [folder] is no more: the next opening by the app
/// deletes it before anything else, however often it is killed, and starts as
/// on the first day. For the user who asked for it, and closes it first.
/// When it throws, nothing began: a mark that can neither be kept safely nor
/// be taken back is a beginning.
Future<void> beginErasing(Directory folder) async {
  final mark = File('${folder.path}/${LedgerFiles.erasing}');
  try {
    await mark.writeAsString('', flush: true);
  } on FileSystemException {
    if (!mark.existsSync()) rethrow;
    try {
      await mark.delete();
    } on FileSystemException {
      return;
    }
    rethrow;
  }
}

bool isErasing(Directory folder) =>
    File('${folder.path}/${LedgerFiles.erasing}').existsSync();

/// Whether a ledger was deleted here, all of it or a part, and no other one
/// opened since.
bool isErased(Directory folder) =>
    File('${folder.path}/${LedgerFiles.erased}').existsSync();

Future<void> _erase(Directory folder) async {
  await deleteLedger(folder);
  await File('${folder.path}/${LedgerFiles.erasing}')
      .rename('${folder.path}/${LedgerFiles.erased}');
}

/// Deletes the ledger, for the user who confirmed "start over". The next
/// opening is a first run with a new key.
Future<void> deleteLedger(Directory folder) async {
  // The database first: without its log it would open, as it once was. The
  // other files of the ledger last: killed in between, the next start asks.
  int turnOf(FileSystemEntity one) => _isDatabase(one)
      ? 0
      : _isOfLedger(one)
      ? 2
      : 1;
  final all = _allOf(folder)..sort((a, b) => turnOf(a).compareTo(turnOf(b)));
  for (final (place, one) in all.indexed) {
    try {
      await one.delete(recursive: true);
    } on PathNotFoundException {
      // A ledger that is still closing takes its log away itself. A folder can
      // say the same of one thing in it, and still be there.
      if (FileSystemEntity.typeSync(one.path, followLinks: false) !=
          FileSystemEntityType.notFound) {
        rethrow;
      }
    }
    if (place > 0) continue;
    try {
      await File('${folder.path}/${LedgerFiles.erased}').create();
    } on FileSystemException {
      // Only a page would say less: a full phone still gets its room back.
    }
  }
}

/// All that is kept of the user beside the key, whatever put it there.
List<FileSystemEntity> _allOf(Directory folder) => folder.existsSync()
    ? [
        for (final one in folder.listSync(followLinks: false))
          if (!const {
            LedgerFiles.erasing,
            LedgerFiles.erased,
          }.contains(one.uri.pathSegments.last))
            one,
      ]
    : [];

List<File> _ledgerFiles(Directory folder) => folder.existsSync()
    ? [
        for (final file in folder.listSync().whereType<File>())
          if (_isOfLedger(file)) file,
      ]
    : [];

bool _isDatabase(FileSystemEntity one) =>
    one.uri.pathSegments.last == LedgerFiles.database;

bool _isOfLedger(FileSystemEntity one) =>
    one is File && one.uri.pathSegments.last.startsWith('ledger.');

Future<bool> _keeps(KeyVault vault, Uint8List key) async {
  await vault.write(key);
  final back = await vault.read();
  return back is KeyFound &&
      back.key.length == keyLength &&
      Iterable<int>.generate(keyLength).every((i) => back.key[i] == key[i]);
}

Future<StoreOpening> _open(
  File file,
  Uint8List key,
  Opener opener, {
  required bool isFirstRun,
}) async {
  final db = StoreDatabase(
    openEncrypted(
      file,
      key,
      newestVersion: StoreDatabase.newestVersion,
      mayMigrate: opener == Opener.app,
      mayCreate: isFirstRun,
    ),
  );
  try {
    // Opens the file, migrates it and refreshes the shipped tables.
    await db.customSelect('SELECT 1').get();
    return StoreOpened(Store(db), isFirstRun: isFirstRun);
  } on Object catch (error) {
    await db.close();
    switch (error) {
      case FileDoesNotOpen():
        return const StoreNeedsRecovery(RecoveryReason.doesNotOpen);
      case OtherVersion(:final found):
        return found > StoreDatabase.newestVersion
            ? const StoreIsNewer()
            : const StoreNotReady();
      default:
        rethrow;
    }
  }
}
