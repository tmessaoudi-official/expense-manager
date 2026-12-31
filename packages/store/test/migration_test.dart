import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:engines/engines.dart' show Day;
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';
import 'migration_harness.dart';
import 'repaid_links.dart';

/// A next version that does not exist, to prove that the harness can fail.
final class _Next extends StoreDatabase {
  new(super.e, this._step);

  final Future<void> Function(StoreDatabase db, Migrator migrator) _step;

  @override
  int get schemaVersion => super.schemaVersion + 1;

  @override
  Map<int, Future<void> Function(Migrator)> get steps => {
    ...super.steps,
    super.schemaVersion: (migrator) => _step(this, migrator),
  };
}

final class _TwoSteps extends StoreDatabase {
  new(super.e);

  @override
  int get schemaVersion => super.schemaVersion + 2;

  @override
  Map<int, Future<void> Function(Migrator)> get steps => {
    ...super.steps,
    super.schemaVersion: (migrator) => customStatement('DELETE FROM setting'),
    super.schemaVersion + 1: (migrator) => throw StateError('killed'),
  };
}

void main() {
  // `NativeDatabase` warns when a test opens two of the same class.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const newest = StoreDatabase.newestVersion;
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

  test('version 5 knows what a category was, and what was guessed', () async {
    final db = raw.sqlite3.openInMemory();
    addTearDown(db.close);
    creation(schemas[4]!).forEach(db.execute);
    const part = '0198c0de-0000-7000-8000-000000000071';
    const id = '0198c0de-0000-7000-8000-000000000030';
    db
      ..execute(samples(4))
      ..execute(
        "UPDATE transaction_split SET category_source = 'words', "
        "category_id = '$id' WHERE id = '$part'",
      )
      ..userVersion = 4;
    final store = StoreDatabase(
      NativeDatabase.opened(db, closeUnderlyingOnClose: false),
    );
    addTearDown(store.close);
    await store.customSelect('SELECT 1').get();
    expect(
      [
        for (final row in db.select(
          'SELECT name_key, seed_key FROM category ORDER BY id',
        ))
          (row['name_key'], row['seed_key']),
      ],
      [
        ('food', 'food'),
        (null, null),
        ('other.uncategorised', 'other.uncategorised'),
      ],
    );
    expect(
      [
        for (final row in db.select(
          'SELECT proposed_category_id AS p FROM transaction_split ORDER BY id',
        ))
          row['p'],
      ],
      [null, id, null],
    );
  });

  test('version 6 lets each repayment name its purchase', () async {
    final db = raw.sqlite3.openInMemory();
    addTearDown(db.close);
    creation(schemas[5]!).forEach(db.execute);
    db.execute(samples(5));
    addLinksOfFive(db);
    db.userVersion = 5;
    final store = StoreDatabase(
      NativeDatabase.opened(db, closeUnderlyingOnClose: false),
    );
    addTearDown(store.close);
    await store.customSelect('SELECT 1').get();
    expect({
      for (final row in db.select(
        'SELECT id, repays_transaction_id AS repays FROM "transaction" '
        'WHERE amount_minor > 0 AND transfer_peer_id IS NULL',
      ))
        row['id']: row['repays'],
    }, linksOfSix);
  });

  test('version 6 takes a column that says which way the money went', () async {
    final db = raw.sqlite3.openInMemory();
    addTearDown(db.close);
    creation(schemas[5]!).forEach(db.execute);
    db.execute(samples(5));
    void change() => db.execute(
      "UPDATE import_profile SET sign_convention = 'direction_column'",
    );
    expect(change, throwsA(isA<raw.SqliteException>()));
    final batches = db.select('SELECT id, profile_id FROM import_batch').rows;
    db.userVersion = 5;
    final store = StoreDatabase(
      NativeDatabase.opened(db, closeUnderlyingOnClose: false),
    );
    addTearDown(store.close);
    await store.customSelect('SELECT 1').get();
    change();
    expect(db.select('SELECT id, profile_id FROM import_batch').rows, batches);
    // The links still lead to the table that was made again.
    expect(
      () => db.execute("UPDATE import_batch SET profile_id = 'nobody'"),
      throwsA(isA<raw.SqliteException>()),
    );
  });

  test('version 18 asks for no amount of the days before it', () async {
    final db = raw.sqlite3.openInMemory();
    addTearDown(db.close);
    creation(schemas[17]!).forEach(db.execute);
    db
      ..execute(samples(17))
      ..userVersion = 17;
    final store = StoreDatabase(
      NativeDatabase.opened(db, closeUnderlyingOnClose: false),
    );
    addTearDown(store.close);
    List<String?> asked() => [
      for (final row in db.select('SELECT asked_from FROM series ORDER BY id'))
        row['asked_from'] as String?,
    ];
    final ledger = Store(store);
    await ledger.series.askFrom(Day(2026, 12, 31));
    expect(asked(), isNotEmpty);
    expect(asked(), everyElement('2026-12-31'));
    // The first day it is told holds.
    await ledger.series.askFrom(Day(2027, 2, 1));
    expect(asked(), everyElement('2026-12-31'));
  });

  group('the harness notices', () {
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
        everyElement(contains('member lost or changed')),
      );
    });

    for (final (name, step) in [
      ('a deleted row that came back', 'UPDATE member SET deleted_at = NULL'),
      (
        'an optional value that was erased',
        'UPDATE rule_pack SET source_url = NULL',
      ),
      (
        'a table that takes a fraction',
        'ALTER TABLE setting RENAME TO old; '
            'CREATE TABLE setting ("key" TEXT NOT NULL, '
            '"value" TEXT NOT NULL, "updated_at" INTEGER NOT NULL, '
            'PRIMARY KEY ("key")); '
            'INSERT INTO setting SELECT * FROM old; DROP TABLE old',
      ),
      (
        'a table left behind',
        'CREATE TABLE old_member AS SELECT * FROM member',
      ),
      (
        'a trigger nobody declared',
        'CREATE TRIGGER t AFTER INSERT ON member BEGIN '
            'DELETE FROM setting; END',
      ),
      ('a row nobody wrote', "INSERT INTO setting VALUES ('a', 'b', 0)"),
    ]) {
      test(name, () async {
        expect(
          await after((db, migrator) async {
            // The trigger holds a semicolon of its own.
            final parts = step.contains('TRIGGER') ? [step] : step.split('; ');
            for (final part in parts) {
              await db.customStatement(part);
            }
          }),
          isNotEmpty,
        );
      });
    }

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
      creation(schemas[newest]!).forEach(db.execute);
      db
        ..execute(samples(newest))
        ..userVersion = newest;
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
      expect(db.userVersion, newest);
      expect(readRows(db), before);

      final whole = _Next(
        NativeDatabase.opened(db, closeUnderlyingOnClose: false),
        (store, _) => step(store, fails: false),
      );
      await whole.customSelect('SELECT 1').get();
      await whole.close();
      expect(db.userVersion, newest + 1);
      expect(readRows(db)['setting'], isEmpty);
    },
  );

  test('each finished step counts, even when the next one is killed', () async {
    final db = raw.sqlite3.openInMemory();
    addTearDown(db.close);
    creation(schemas[newest]!).forEach(db.execute);
    db
      ..execute(samples(newest))
      ..userVersion = newest;
    final killed = _TwoSteps(
      NativeDatabase.opened(db, closeUnderlyingOnClose: false),
    );
    await expectLater(
      killed.customSelect('SELECT 1').get(),
      throwsA(isA<StateError>()),
    );
    await killed.close();
    expect(db.userVersion, newest + 1);
    expect(readRows(db)['setting'], isEmpty);
  });

  test('a migration that breaks a link is refused', () async {
    final db = raw.sqlite3.openInMemory();
    addTearDown(db.close);
    creation(schemas[newest]!).forEach(db.execute);
    db
      ..execute(samples(newest))
      ..userVersion = newest;
    final before = readRows(db);
    // At every start, and nothing of it is saved.
    for (final _ in [1, 2]) {
      final broken = _Next(
        NativeDatabase.opened(db, closeUnderlyingOnClose: false),
        (store, _) => store.customStatement('DELETE FROM household'),
      );
      await expectLater(
        broken.customSelect('SELECT 1').get(),
        throwsA(
          isA<StateError>().having((e) => e.message, 'why', contains('link')),
        ),
      );
      await broken.close();
      expect(db.userVersion, newest);
      expect(readRows(db), before);
    }
  });

  test('two openers do each step once', () async {
    final file = File('${newFolder().path}/ledger.db');
    final db = raw.sqlite3.open(file.path);
    creation(schemas[newest]!).forEach(db.execute);
    db
      ..execute(samples(newest))
      ..userVersion = newest
      ..close();
    Future<String> upgraded() async {
      final store = _Next(
        NativeDatabase.createInBackground(
          file,
          setup: (db) => db.execute('PRAGMA busy_timeout = 5000'),
        ),
        (store, _) =>
            store.customStatement("UPDATE setting SET value = value || '+'"),
      );
      final row = await store.customSelect('SELECT value FROM setting').get();
      await store.close();
      return row.first.read<String>('value');
    }

    expect(await Future.wait([upgraded(), upgraded(), upgraded()]), [
      '1+',
      '1+',
      '1+',
    ]);
  });

  test('the ledger folder is made when it is missing', () async {
    final folder = Directory('${newFolder().path}/files/ledger');
    expect(await open(folder, FakeVault()), isA<StoreOpened>());
    expect(folder.existsSync(), isTrue);
  });
}
