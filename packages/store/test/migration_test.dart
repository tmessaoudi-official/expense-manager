import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';
import 'migration_harness.dart';

/// A next version that does not exist, to prove that the harness can fail.
final class _Next extends StoreDatabase {
  new(super.e, this._step);

  final Future<void> Function(StoreDatabase db, Migrator migrator) _step;

  @override
  int get schemaVersion => super.schemaVersion + 1;

  @override
  Map<int, Future<void> Function(Migrator)> get steps => {
    super.schemaVersion: (migrator) => _step(this, migrator),
  };
}

final class _TwoSteps extends StoreDatabase {
  new(super.e);

  @override
  int get schemaVersion => 3;

  @override
  Map<int, Future<void> Function(Migrator)> get steps => {
    1: (migrator) => customStatement('DELETE FROM setting'),
    2: (migrator) => throw StateError('killed'),
  };
}

void main() {
  // `NativeDatabase` warns when a test opens two of the same class.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final schemas = exportedSchemas();
  String samples(int version) =>
      File('test/ledgers/v$version.sql').readAsStringSync();

  test('every version up to the current one is exported', () {
    expect(
      schemas.keys.toList()..sort(),
      List.generate(StoreDatabase.newestVersion, (i) => i + 1),
    );
  });

  for (final version in schemas.keys) {
    test('version $version opens with its rows intact', () async {
      expect(
        await migrationProblems(
          creation: creation(schemas[version]!),
          version: version,
          samples: samples(version),
          migrate: StoreDatabase.new,
        ),
        isEmpty,
      );
    });
  }

  group('the harness notices', () {
    const newest = StoreDatabase.newestVersion;
    Future<List<String>> after(
      Future<void> Function(StoreDatabase db, Migrator migrator) step,
    ) => migrationProblems(
      creation: creation(schemas[newest]!),
      version: newest,
      samples: samples(newest),
      migrate: (executor) => _Next(executor, step),
    );

    test('nothing, when a step changes nothing', () async {
      expect(await after((db, migrator) async {}), isEmpty);
    });

    test('a column that changed its name', () async {
      expect(
        await after(
          (db, migrator) => db.customStatement(
            'ALTER TABLE household RENAME COLUMN name TO title',
          ),
        ),
        isNotEmpty,
      );
    });

    test('a column nobody declared', () async {
      expect(
        await after(
          (db, migrator) => db.customStatement(
            'ALTER TABLE household ADD COLUMN colour TEXT',
          ),
        ),
        isNotEmpty,
      );
    });

    test('a row that disappeared', () async {
      expect(
        await after(
          (db, migrator) => db.customStatement('DELETE FROM setting'),
        ),
        [contains('setting lost or changed')],
      );
    });

    test('a value that changed', () async {
      expect(
        await after(
          (db, migrator) =>
              db.customStatement('UPDATE member SET created_at = 0'),
        ),
        [contains('member lost or changed')],
      );
    });

    test('a table the samples forgot', () async {
      final problems = await migrationProblems(
        creation: creation(schemas[newest]!),
        version: newest,
        samples: '',
        migrate: StoreDatabase.new,
      );
      expect(problems, contains(contains('leave setting empty')));
    });
  });

  test(
    'killed in the middle, a migration starts again from the whole',
    () async {
      final db = raw.sqlite3.openInMemory();
      addTearDown(db.close);
      creation(schemas[1]!).forEach(db.execute);
      db
        ..execute(samples(1))
        ..userVersion = 1;
      final before = readRows(db);

      Future<void> step(StoreDatabase store, {required bool fails}) async {
        await store.customStatement('DELETE FROM setting');
        if (fails) throw StateError('killed');
      }

      final killed = _Next(
        NativeDatabase.opened(db, closeUnderlyingOnClose: false),
        (store, _) => step(store, fails: true),
      );
      await expectLater(
        killed.customSelect('SELECT 1').get(),
        throwsA(isA<StateError>()),
      );
      await killed.close();
      expect(db.userVersion, 1);
      expect(readRows(db), before);

      final whole = _Next(
        NativeDatabase.opened(db, closeUnderlyingOnClose: false),
        (store, _) => step(store, fails: false),
      );
      await whole.customSelect('SELECT 1').get();
      await whole.close();
      expect(db.userVersion, 2);
      expect(readRows(db)['setting'], isEmpty);
    },
  );

  test('each finished step counts, even when the next one is killed', () async {
    final db = raw.sqlite3.openInMemory();
    addTearDown(db.close);
    creation(schemas[1]!).forEach(db.execute);
    db
      ..execute(samples(1))
      ..userVersion = 1;
    final killed = _TwoSteps(
      NativeDatabase.opened(db, closeUnderlyingOnClose: false),
    );
    await expectLater(
      killed.customSelect('SELECT 1').get(),
      throwsA(isA<StateError>()),
    );
    await killed.close();
    expect(db.userVersion, 2);
    expect(readRows(db)['setting'], isEmpty);
  });

  test('a migration that breaks a link is refused', () async {
    final db = raw.sqlite3.openInMemory();
    creation(schemas[1]!).forEach(db.execute);
    db
      ..execute(samples(1))
      ..userVersion = 1;
    final broken = _Next(
      NativeDatabase.opened(db),
      (store, _) => store.customStatement('DELETE FROM household'),
    );
    addTearDown(broken.close);
    await expectLater(
      broken.customSelect('SELECT 1').get(),
      throwsA(isA<StateError>()),
    );
  });

  test('the ledger folder is made when it is missing', () async {
    final folder = Directory('${newFolder().path}/files/ledger');
    expect(await open(folder, FakeVault()), isA<StoreOpened>());
    expect(folder.existsSync(), isTrue);
  });
}
