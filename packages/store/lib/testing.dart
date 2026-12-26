/// A ledger in memory, for the tests of the app. Nothing of it is encrypted.
library;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/functions.dart';
import 'package:store/src/store.dart';

Store memoryStore() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return Store(
    StoreDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: installFunctions),
        // Widget tests fail on a timer left behind.
        closeStreamsSynchronously: true,
      ),
    ),
  );
}
