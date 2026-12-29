import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/isolate.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:store/src/opening/functions.dart';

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

/// SQLite refused something. Its own message is left out: it repeats the
/// statement and its values, which are the user's data or the key itself.
final class StoreFailure implements Exception {
  const new(this.code);

  /// The extended result code, as https://sqlite.org/rescode.html lists them.
  final int code;

  /// Another opener was writing for longer than the wait.
  bool get isBusy => code & 0xff == 5;

  @override
  String toString() => 'The database answered with code $code';
}

/// The one way to open the file, for the app and for its background task
/// (docs/spec/06-architecture.md §5.1 and §5.4). A file without tables is
/// refused unless it [mayCreate] them: its content was lost.
QueryExecutor openEncrypted(
  File file,
  Uint8List key, {
  required int newestVersion,
  required bool mayMigrate,
  required bool mayCreate,
}) => NativeDatabase.createInBackground(
  file,
  setup: (db) {
    _unlock(db, key);
    final version = db.userVersion;
    if (version > newestVersion || (version < newestVersion && !mayMigrate)) {
      throw OtherVersion(version);
    }
    if (version == 0 && !mayCreate) throw const FileDoesNotOpen();
    // Only now, because it writes to the file.
    db
      ..execute('PRAGMA journal_mode = WAL')
      // What was written stays written when the battery is pulled out: a wrong
      // PIN counts whatever comes next.
      ..execute('PRAGMA synchronous = FULL')
      // Sorting a large list would otherwise write a readable temporary file.
      ..execute('PRAGMA temp_store = MEMORY');
    installFunctions(db);
  },
).interceptWith(CleanErrors());

void _unlock(Database db, Uint8List key) {
  if (key.length != keyLength) throw ArgumentError('A key has 32 bytes');
  // Plain SQLite ignores a pragma it does not know and returns no row, so
  // without this check it would write a readable file and say nothing.
  if (db.select('PRAGMA cipher').isEmpty) throw const CipherMissing();
  final hex = [for (final byte in key) byte.toRadixString(16).padLeft(2, '0')]
      .join();
  db
    // First of all: the other opener may hold the file for a moment.
    ..execute('PRAGMA busy_timeout = 5000')
    // Named, so that a new default of the package cannot lock users out.
    ..execute("PRAGMA cipher = 'chacha20'")
    ..execute("PRAGMA key = \"x'$hex'\"")
    // With the wrong key, this first read fails.
    ..select('SELECT count(*) FROM sqlite_schema');
}

/// The file is damaged, or the key is not its own.
const Set<int> _damage = {SqlError.SQLITE_NOTADB, SqlError.SQLITE_CORRUPT};

/// `SQLITE_IOERR_SHORT_READ`: the file ends too early.
const _cutShort = 522;

/// Every error that leaves the database passes here.
final class CleanErrors extends QueryInterceptor {
  Future<T> _clean<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (error, trace) {
      // An error during the opening crosses to the other isolate and back.
      var cause = error;
      while (cause is DriftRemoteException) {
        cause = cause.remoteCause;
      }
      Error.throwWithStackTrace(switch (cause) {
        SqliteException(:final resultCode, :final extendedResultCode)
            when _damage.contains(resultCode) ||
                extendedResultCode == _cutShort =>
          const FileDoesNotOpen(),
        SqliteException(:final extendedResultCode) => StoreFailure(
          extendedResultCode,
        ),
        _ => cause,
      }, trace);
    }
  }

  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      _clean(() => super.ensureOpen(executor, user));

  @override
  Future<void> commitTransaction(TransactionExecutor inner) =>
      _clean(() => super.commitTransaction(inner));

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) => _clean(() => super.runBatched(executor, statements));

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _clean(() => super.runCustom(executor, statement, args));

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _clean(() => super.runInsert(executor, statement, args));

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _clean(() => super.runUpdate(executor, statement, args));

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _clean(() => super.runDelete(executor, statement, args));

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _clean(() => super.runSelect(executor, statement, args));
}
