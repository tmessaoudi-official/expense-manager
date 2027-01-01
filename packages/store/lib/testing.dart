/// A ledger in memory, for the tests of the app. Nothing of it is encrypted.
library;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/src/opening/functions.dart';
import 'package:store/src/repositories/reminder_repository.dart';
import 'package:store/src/store.dart';

export 'src/moving/money_manager_sample.dart';

final _databases = Expando<StoreDatabase>();

Store memoryStore() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = StoreDatabase(
    DatabaseConnection(
      NativeDatabase.memory(setup: installFunctions)
          .interceptWith(CleanErrors()),
      // Widget tests fail on a timer left behind.
      closeStreamsSynchronously: true,
    ),
  );
  final store = Store(db);
  _databases[store] = db;
  return store;
}

/// A ledger that answers with an error when it is closed.
Store storeThatStaysOpen() =>
    Store(StoreDatabase(NativeDatabase.memory().interceptWith(_StaysOpen())));

final class _StaysOpen extends QueryInterceptor {
  @override
  Future<void> close(QueryExecutor inner) async {
    await inner.close();
    throw StateError('busy');
  }
}

/// Writes in the rows of a [memoryStore], past everything that keeps a ledger
/// whole.
Future<void> breakLedger(Store store, String sql) async {
  final db = _databases[store]!;
  await db.customUpdate(sql, updates: db.allTables.toSet());
}

/// The reminders of a [memoryStore] in a place whose hours are those of
/// [clock], and not those of this machine.
ReminderRepository remindersAt(Store store, WallClock clock) =>
    ReminderRepository(_databases[store]!, clock: clock);
