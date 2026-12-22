import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

/// Bytes of a database key.
const keyLength = 32;

/// The SQLite that was installed cannot encrypt. The build is wrong, not the
/// data, and nothing may be written.
final class CipherMissing implements Exception {
  const new();

  @override
  String toString() => 'This SQLite cannot encrypt';
}

/// The key does not open the file, or the file is damaged. SQLite cannot tell
/// the two apart: with the wrong key a good file is only noise.
final class FileDoesNotOpen implements Exception {
  const new();

  @override
  String toString() => 'The database file does not open with its key';
}

/// The file was written by another version of the app than this opener accepts.
final class OtherVersion implements Exception {
  const new(this.found);

  final int found;

  @override
  String toString() => 'The database file has version $found';
}

/// The one way to open the file, for the app and for its background task
/// (docs/spec/06-architecture.md §5.1 and §5.4).
QueryExecutor openEncrypted(
  File file,
  Uint8List key, {
  required int newestVersion,
  required bool mayMigrate,
}) => NativeDatabase.createInBackground(
  file,
  setup: _setup(key, newestVersion, mayMigrate: mayMigrate),
);

void Function(Database) _setup(
  Uint8List key,
  int newestVersion, {
  required bool mayMigrate,
}) => (db) {
  _unlock(db, key);
  final version = db.userVersion;
  if (version > newestVersion || (version < newestVersion && !mayMigrate)) {
    throw OtherVersion(version);
  }
};

void _unlock(Database db, Uint8List key) {
  if (key.length != keyLength) throw ArgumentError('A key has 32 bytes');
  // Plain SQLite ignores a pragma it does not know and returns no row, so
  // without this check it would write a readable file and say nothing.
  if (db.select('PRAGMA cipher').isEmpty) throw const CipherMissing();
  final hex = [for (final byte in key) byte.toRadixString(16).padLeft(2, '0')]
      .join();
  db
    // Named, so that a new default of the package cannot lock users out.
    ..execute("PRAGMA cipher = 'chacha20'")
    ..execute("PRAGMA key = \"x'$hex'\"");
  try {
    db.select('SELECT count(*) FROM sqlite_schema');
  } on SqliteException catch (error) {
    if (error.resultCode == SqlError.SQLITE_NOTADB ||
        error.resultCode == SqlError.SQLITE_CORRUPT) {
      throw const FileDoesNotOpen();
    }
    rethrow;
  }
  db
    ..execute('PRAGMA busy_timeout = 5000')
    ..execute('PRAGMA journal_mode = WAL')
    // Sorting a large list would otherwise write a readable temporary file.
    ..execute('PRAGMA temp_store = MEMORY');
}
