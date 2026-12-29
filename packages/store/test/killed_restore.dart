import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/store.dart';

import 'ledger.dart';

/// Restores in a process of its own, which is killed at the statement of that
/// number: `restoring_test.dart` looks at what is left.
Future<void> main(List<String> arguments) async {
  final [folder, rows, number] = arguments;
  final db = StoreDatabase(
    openEncrypted(
      File('$folder/${LedgerFiles.database}'),
      keyOf(1),
      newestVersion: StoreDatabase.newestVersion,
      mayMigrate: false,
      mayCreate: false,
    ).interceptWith(_Killer(int.parse(number))),
  );
  await db.customSelect('SELECT 1').get();
  _Killer.isArmed = true;
  await BackupRepository(db).restore(
    rowsOf(File(rows).readAsStringSync()),
    madeAt: now,
    size: 1,
    change: changeAt(9),
  );
  _Killer.isArmed = false;
  await db.close();
  stdout.write('whole');
}

/// Rows as one text, and back.
String textOf(LedgerRows rows) => jsonEncode({
  'version': rows.version,
  'tables': {
    for (final MapEntry(:key, :value) in rows.tables.entries)
      key: utf8.decode(value),
  },
});

LedgerRows rowsOf(String text) {
  final all = jsonDecode(text) as Map<String, Object?>;
  return (
    version: all['version']! as int,
    tables: {
      for (final MapEntry(:key, :value)
          in (all['tables']! as Map<String, Object?>).entries)
        key: utf8.encode(value! as String),
    },
  );
}

final class _Killer extends EveryStatement {
  new(this.number);

  final int number;
  static bool isArmed = false;
  int _count = 0;

  @override
  void next() {
    if (isArmed && ++_count == number) {
      Process.killPid(pid, ProcessSignal.sigkill);
      // Nothing of this process runs after it.
      sleep(const Duration(seconds: 30));
    }
  }
}

/// Sees everything that is about to be asked of the database.
abstract class EveryStatement extends QueryInterceptor {
  void next();

  @override
  Future<void> commitTransaction(TransactionExecutor inner) {
    next();
    return super.commitTransaction(inner);
  }

  @override
  Future<void> runBatched(QueryExecutor executor, BatchedStatements batch) {
    next();
    return super.runBatched(executor, batch);
  }

  @override
  Future<void> runCustom(QueryExecutor executor, String sql, List<Object?> a) {
    next();
    return super.runCustom(executor, sql, a);
  }

  @override
  Future<int> runInsert(QueryExecutor executor, String sql, List<Object?> a) {
    next();
    return super.runInsert(executor, sql, a);
  }

  @override
  Future<int> runDelete(QueryExecutor executor, String sql, List<Object?> a) {
    next();
    return super.runDelete(executor, sql, a);
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String sql,
    List<Object?> a,
  ) {
    next();
    return super.runSelect(executor, sql, a);
  }
}
