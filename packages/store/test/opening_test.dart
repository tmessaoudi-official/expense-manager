import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:engines/engines.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/store.dart';
import 'package:test/fake.dart';
import 'package:test/test.dart';

import 'ledger.dart';
import 'migration_harness.dart';

/// FND-003 and the start-up states of docs/spec/06-architecture.md §5.2.
void main() {
  late Directory folder;
  late FakeVault vault;
  setUp(() {
    folder = newFolder();
    vault = FakeVault();
  });

  File file(String name) => File('${folder.path}/$name');
  const database = LedgerFiles.database;
  List<String> names() => [
    for (final one in folder.listSync()) one.uri.pathSegments.last,
  ];

  Future<void> firstRun() async {
    final opened = await open(folder, vault) as StoreOpened;
    await opened.store.identity.createOwner(owner, changeAt(0));
    await opened.store.close();
  }

  Matcher recovery(RecoveryReason reason) => isA<StoreNeedsRecovery>().having(
    (opening) => opening.reason,
    'reason',
    reason,
  );

  group('state 1, no key and no file', () {
    test('makes one key and an empty ledger', () async {
      final opening = await open(folder, vault) as StoreOpened;
      expect(opening.isFirstRun, isTrue);
      expect(vault.written, [keyOf(1)]);
      expect(file(database).existsSync(), isTrue);
      expect(await opening.store.identity.watchOwner().first, isNull);
    });

    test('creates nothing when the phone does not keep the key', () async {
      vault.forgets = true;
      expect(await open(folder, vault), recovery(RecoveryReason.keyNotKept));
      expect(folder.listSync(), isEmpty);
    });
  });

  test(
    'the real file cuts labels into words, for the app and beside it',
    () async {
      await firstRun();
      for (final opener in Opener.values) {
        final opening =
            await open(folder, vault, opener: opener) as StoreOpened;
        final store = opening.store;
        final bank = await store.accounts.save(
          Account(
            name: 'Courant',
            type: AccountType.current,
            country: 'FR',
            opening: Money(0, Currency.of('EUR')),
            openingDay: today,
          ),
          changeAt(1),
        );
        final seen = await store.imports.judge(bank, [
          StatementLine(
            line: 1,
            day: today,
            amount: Money(-1000, Currency.of('EUR')),
            label: 'CB BOULANGERIE DU PORT',
          ),
        ]);
        await store.imports.save(
          StatementImport(
            accountId: bank,
            fileName: 'releve.csv',
            sha256: opener.name,
            lines: [(seen: seen.single, choice: const CreateEntry())],
          ),
          changeAt(2),
        );
        expect(await store.imports.watch().first, isNotEmpty);
        await store.close();
      }
    },
  );

  group('state 2, key and file', () {
    test('opens it with everything in it', () async {
      await firstRun();
      final opening = await open(folder, vault, newKeySeed: 2) as StoreOpened;
      expect(opening.isFirstRun, isFalse);
      expect(vault.written, hasLength(1));
      final person = await opening.store.identity.watchOwner().first;
      expect(person!.name, owner.name);
      expect(person.homeCurrency.code, 'TND');
      expect(person.digits, owner.digits);
    });

    test('another key goes to recovery and changes nothing', () async {
      await firstRun();
      final before = file(database).readAsBytesSync();
      vault.reading = KeyFound(keyOf(9));
      expect(await open(folder, vault), recovery(RecoveryReason.doesNotOpen));
      expect(file(database).readAsBytesSync(), before);
      expect(vault.written, hasLength(1));
    });

    test('a file that is not encrypted is refused', () async {
      openRaw(folder)
        ..execute('CREATE TABLE t (a TEXT) STRICT')
        ..close();
      vault.reading = KeyFound(keyOf(1));
      expect(await open(folder, vault), recovery(RecoveryReason.doesNotOpen));
    });

    test('a file of the first version is brought up to date', () async {
      final old = openRaw(folder, keyOf(1));
      creation(exportedSchemas()[1]!).forEach(old.execute);
      old
        ..execute(File('test/ledgers/v1.sql').readAsStringSync())
        ..userVersion = 1
        ..close();
      vault.reading = KeyFound(keyOf(1));
      expect(
        await open(folder, vault, opener: Opener.background),
        isA<StoreNotReady>(),
      );
      final opening = await open(folder, vault) as StoreOpened;
      final held = await opening.store.accounts.watchBalances(today).first;
      expect(held.single.account.name, 'Courant');
      expect(held.single.count, isNull);
      await opening.store.close();
      final now = openRaw(folder, keyOf(1));
      expect(now.userVersion, StoreDatabase.newestVersion);
      expect(now.select('SELECT * FROM cash_count'), isEmpty);
      expect(
        await open(folder, vault, opener: Opener.background),
        isA<StoreOpened>(),
      );
    });

    test('a file of a newer app is left alone', () async {
      await firstRun();
      openRaw(folder, keyOf(1))
        ..execute('PRAGMA user_version = 999')
        ..close();
      expect(await open(folder, vault), isA<StoreIsNewer>());
    });
  });

  group('state 3, key without a file', () {
    test('is a first run with a new key', () async {
      vault.reading = KeyFound(keyOf(7));
      final opening = await open(folder, vault) as StoreOpened;
      expect(opening.isFirstRun, isTrue);
      expect(vault.written, [keyOf(1)]);
    });

    test('creates nothing when the phone keeps the old key', () async {
      vault
        ..reading = KeyFound(keyOf(7))
        ..forgets = true;
      expect(await open(folder, vault), recovery(RecoveryReason.keyNotKept));
      expect(folder.listSync(), isEmpty);
    });

    for (final name in ['ledger.replaced.1.db', '$database-wal']) {
      test('is not one while $name is there', () async {
        file(name).writeAsStringSync('x');
        vault.reading = KeyFound(keyOf(7));
        expect(
          await open(folder, vault),
          recovery(RecoveryReason.halfRestored),
        );
        expect(vault.written, isEmpty);
      });
    }
  });

  group('state 4, a file without a usable key', () {
    for (final (name, reading, reason) in [
      ('absent', const KeyAbsent(), RecoveryReason.keyAbsent),
      ('unreadable', const KeyUnreadable(), RecoveryReason.keyUnreadable),
      ('cut short', KeyFound(Uint8List(5)), RecoveryReason.keyUnreadable),
    ]) {
      test('key $name: no new key, and the file stays', () async {
        await firstRun();
        final before = file(database).readAsBytesSync();
        vault
          ..reading = reading
          ..written.clear();
        for (final opener in Opener.values) {
          expect(await open(folder, vault, opener: opener), recovery(reason));
        }
        expect(vault.written, isEmpty);
        expect(file(database).readAsBytesSync(), before);
      });
    }

    test('starting over deletes the ledger and makes a new key', () async {
      await firstRun();
      file('ledger.replaced.1.db').writeAsStringSync('x');
      vault.reading = const KeyUnreadable();
      await deleteLedger(folder);
      expect(names(), [LedgerFiles.erased]);
      expect(isErased(folder), isTrue);
      final opening = await open(folder, vault, newKeySeed: 2) as StoreOpened;
      expect(opening.isFirstRun, isTrue);
      expect(vault.written.last, keyOf(2));
      expect(isErased(folder), isFalse);
    });
  });

  group('erasing everything', () {
    Future<void> filled() async {
      await firstRun();
      for (final name in ['$database-wal', '$database-shm']) {
        file(name).writeAsStringSync('x');
      }
      file('ledger.replaced.1.db').writeAsStringSync('x');
      // What a later feature may keep here, whatever its name.
      Directory('${folder.path}/photos').createSync();
      file('photos/1').writeAsStringSync('x');
    }

    test('ends as on the first day, with a new key', () async {
      await filled();
      await beginErasing(folder);
      final opening = await open(folder, vault, newKeySeed: 2) as StoreOpened;
      expect(opening.isFirstRun, isTrue);
      expect(await opening.store.identity.watchOwner().first, isNull);
      expect(vault.written.last, keyOf(2));
      expect(isErasing(folder), isFalse);
      expect(isErased(folder), isFalse);
      for (final name in ['ledger.replaced.1.db', 'photos', 'photos/1']) {
        expect(
          FileSystemEntity.typeSync('${folder.path}/$name'),
          FileSystemEntityType.notFound,
          reason: name,
        );
      }
    });

    test('starting over takes all of it too', () async {
      await filled();
      final seen = await _deleted(folder, () => deleteLedger(folder));
      expect(names(), [LedgerFiles.erased]);
      // A database without its log would open, as it once was. What is left of
      // the ledger goes last: until then the next start still asks.
      expect(seen.first, database);
      expect(seen[1], 'photos');
      expect(seen, hasLength(5));
    });

    test('starting over asks again after a kill, wherever it was', () async {
      final order = [
        database, '$database-wal', '$database-shm', //
        'ledger.replaced.1.db',
      ];
      for (var gone = 1; gone < order.length; gone++) {
        await filled();
        for (final name in order.take(gone)) {
          file(name).deleteSync();
        }
        final opening = await open(folder, vault) as StoreNeedsRecovery;
        expect(opening.reason, RecoveryReason.halfRestored);
        await deleteLedger(folder);
      }
    });

    test('goes on after a kill, wherever it was', () async {
      // As they are deleted: the database, then the others in any order.
      final order = [
        database, '$database-wal', '$database-shm', //
        'ledger.replaced.1.db',
      ];
      for (var gone = 0; gone <= order.length; gone++) {
        await filled();
        await beginErasing(folder);
        for (final name in order.take(gone)) {
          file(name).deleteSync();
        }
        final opening = await open(folder, vault) as StoreOpened;
        expect(opening.isFirstRun, isTrue, reason: '$gone gone');
        await opening.store.close();
        await deleteLedger(folder);
      }
    });

    test(
      'says so until a new ledger opens, however often it is tried',
      () async {
        await filled();
        await beginErasing(folder);
        vault.forgets = true;
        for (final _ in [1, 2]) {
          final opening =
              await open(folder, vault, newKeySeed: 2) as StoreNeedsRecovery;
          expect(opening.reason, RecoveryReason.keyNotKept);
          expect(names(), [LedgerFiles.erased]);
        }
        vault.forgets = false;
        await (await open(folder, vault) as StoreOpened).store.close();
        expect(isErased(folder), isFalse);
      },
    );

    test(
      'has begun when its mark can neither be kept nor taken back',
      () async {
        await filled();
        for (final (canGo, end) in [
          (true, throwsA(isA<FileSystemException>())),
          (false, completes),
        ]) {
          await IOOverrides.runZoned(
            () => expectLater(beginErasing(folder), end),
            createFile: (path) => _BrokenMark(path, canGo: canGo),
          );
        }
      },
    );

    test('takes the database before its log', () async {
      await filled();
      await beginErasing(folder);
      final seen = await _deleted(folder, () => open(folder, vault));
      expect(seen.first, database);
      expect(seen, contains('photos'));
    });

    test('has not ended while anything is left', () async {
      await filled();
      await beginErasing(folder);
      final photos = Directory('${folder.path}/photos');
      Process.runSync('chmod', ['555', photos.path]);
      try {
        await expectLater(
          open(folder, vault),
          throwsA(isA<FileSystemException>()),
        );
      } finally {
        Process.runSync('chmod', ['755', photos.path]);
      }
      expect(file('photos/1').existsSync(), isTrue);
      expect(isErasing(folder), isTrue);
      final opening = await open(folder, vault, newKeySeed: 2) as StoreOpened;
      expect(opening.isFirstRun, isTrue);
      expect(photos.existsSync(), isFalse);
      expect(isErasing(folder), isFalse);
    });

    test('is not for the background task', () async {
      await filled();
      await beginErasing(folder);
      expect(
        await open(folder, vault, opener: Opener.background),
        isA<StoreNotReady>(),
      );
      expect(file(database).existsSync(), isTrue);
      expect(isErasing(folder), isTrue);
    });
  });

  test('state 5, a phone still locked: nothing happens', () async {
    await firstRun();
    vault
      ..reading = const KeyLocked()
      ..written.clear();
    expect(
      await open(folder, vault, opener: Opener.background),
      isA<StoreNotReady>(),
    );
    expect(vault.written, isEmpty);
  });

  group('the background task', () {
    test('never creates a ledger', () async {
      expect(
        await open(folder, vault, opener: Opener.background),
        isA<StoreNotReady>(),
      );
      expect(vault.written, isEmpty);
      expect(folder.listSync(), isEmpty);
    });

    test('writes beside the open app', () async {
      final app = await open(folder, vault) as StoreOpened;
      final task =
          await open(folder, vault, opener: Opener.background) as StoreOpened;
      await Future.wait([
        for (var i = 0; i < 20; i++) ...[
          app.store.settings.write(SettingKey.lastAccount, '$i', now: now),
          task.store.settings.write(SettingKey.lastCurrency, '$i', now: now),
        ],
      ]);
      expect(await app.store.settings.read(SettingKey.lastCurrency), '19');
      expect(await task.store.settings.read(SettingKey.lastAccount), '19');
    });

    test('leaves an older ledger to the app', () async {
      await firstRun();
      openRaw(folder, keyOf(1))
        ..execute('PRAGMA user_version = 0')
        ..close();
      expect(
        await open(folder, vault, opener: Opener.background),
        isA<StoreNotReady>(),
      );
    });
  });

  group('a ledger that lost its content', () {
    for (final (name, length) in [('empty', 0), ('1 byte', 1), ('10', 10)]) {
      test('$name goes to recovery and stays as it is', () async {
        await firstRun();
        final bytes = file(database).readAsBytesSync().sublist(0, length);
        file(database).writeAsBytesSync(bytes);
        for (final _ in [1, 2]) {
          expect(
            await open(folder, vault),
            recovery(RecoveryReason.doesNotOpen),
          );
        }
        expect(file(database).readAsBytesSync(), bytes);
      });
    }

    test('without its pending writes goes to recovery', () async {
      final opened = await open(folder, vault) as StoreOpened;
      await opened.store.identity.createOwner(owner, changeAt(0));
      final alone = newFolder();
      file(database).copySync('${alone.path}/$database');
      expect(await open(alone, vault), recovery(RecoveryReason.doesNotOpen));
    });

    test('damaged in the middle goes to recovery', () async {
      await firstRun();
      final bytes = file(database).readAsBytesSync();
      var refused = 0;
      for (var page = 0; page < bytes.length ~/ 4096; page++) {
        final broken = Uint8List.fromList(bytes);
        broken[page * 4096 + 300] ^= 1;
        file(database).writeAsBytesSync(broken);
        // Never an exception, whichever page it is.
        final opening = await open(folder, vault);
        if (opening is StoreOpened) {
          await opening.store.close();
        } else {
          expect(opening, recovery(RecoveryReason.doesNotOpen));
          refused++;
        }
      }
      expect(refused, greaterThan(5));
    });

    test('but a first run that was killed goes on', () async {
      file(LedgerFiles.firstRun).createSync();
      file(database).createSync();
      vault.reading = KeyFound(keyOf(1));
      final opening = await open(folder, vault) as StoreOpened;
      expect(opening.isFirstRun, isTrue);
      expect(file(LedgerFiles.firstRun).existsSync(), isFalse);
    });

    test('and the background task writes nothing in it', () async {
      file(LedgerFiles.firstRun).createSync();
      file(database).createSync();
      vault.reading = KeyFound(keyOf(1));
      expect(
        await open(folder, vault, opener: Opener.background),
        isA<StoreNotReady>(),
      );
      expect(file(database).lengthSync(), 0);
    });
  });

  group('two openers at once', () {
    test('make one key on the first run', () async {
      final openings = await Future.wait([
        for (final seed in [1, 2, 3]) open(folder, vault, newKeySeed: seed),
      ]);
      expect(openings, everyElement(isA<StoreOpened>()));
      expect(vault.written, [keyOf(1)]);
    });

    test('wait for each other', () async {
      await firstRun();
      Future<void> openOften() async {
        for (var i = 0; i < 40; i++) {
          final db = StoreDatabase(
            openEncrypted(
              file(database),
              keyOf(1),
              newestVersion: StoreDatabase.newestVersion,
              mayMigrate: true,
              mayCreate: false,
            ),
          );
          await db.customSelect('SELECT 1').get();
          await db.close();
        }
      }

      await expectLater(
        Future.wait([openOften(), openOften(), openOften()]),
        completes,
      );
    });
  });

  test('an error holds no value of the user and no key', () async {
    final opened = await open(folder, vault) as StoreOpened;
    await opened.store.identity.createOwner(owner, changeAt(0));
    await expectLater(
      opened.store.identity.createOwner(owner, changeAt(0)),
      throwsA(
        isA<StoreFailure>()
            .having((error) => error.code, 'code', 1555)
            .having((error) => '$error', 'text', isNot(contains(owner.name))),
      ),
    );
    await opened.store.close();
    file(database).writeAsBytesSync(List.filled(10, 7));
    final db = openEncrypted(
      file(database),
      keyOf(1),
      newestVersion: 1,
      mayMigrate: true,
      mayCreate: false,
    );
    await expectLater(
      StoreDatabase(db).customSelect('SELECT 1').get(),
      throwsA(isA<FileDoesNotOpen>()),
    );
  });

  group('no value of the user is in the error of', () {
    const secret = 'Amina, 1 250 EUR';
    // It is not JSON, and the message of SQLite repeats it.
    const refused = 'SELECT json(?)';
    late StoreDatabase db;
    setUp(() async {
      db = StoreDatabase(
        openEncrypted(
          file(database),
          keyOf(1),
          newestVersion: StoreDatabase.newestVersion,
          mayMigrate: true,
          mayCreate: true,
        ),
      );
      addTearDown(db.close);
      await db.customSelect('SELECT 1').get();
    });

    for (final (name, run) in <(String, Future<void> Function(QueryExecutor))>[
      ('a select', (db) => db.runSelect(refused, [secret])),
      ('an insert', (db) => db.runInsert(refused, [secret])),
      ('an update', (db) => db.runUpdate(refused, [secret])),
      ('a delete', (db) => db.runDelete(refused, [secret])),
      ('another statement', (db) => db.runCustom(refused, [secret])),
      (
        'a batch',
        (db) => db.runBatched(
          BatchedStatements(
            [refused],
            [
              ArgumentsForBatchedStatement(0, [secret]),
            ],
          ),
        ),
      ),
    ]) {
      test(name, () async {
        await expectLater(
          run(db.executor),
          throwsA(
            isA<StoreFailure>()
                .having((error) => error.code, 'code', 1)
                .having((error) => '$error', 'text', isNot(contains(secret))),
          ),
        );
      });
    }

    test('the end of a transaction', () async {
      await expectLater(
        db.transaction(() async {
          await db.customStatement('PRAGMA defer_foreign_keys = ON');
          await db.customStatement(
            'INSERT INTO payee (id, household_id, display_name, created_at, '
            "updated_at) VALUES ('${owner.id}', '${owner.householdId}', ?, 0, "
            '0)',
            [secret],
          );
        }),
        throwsA(isA<StoreFailure>().having((error) => error.code, 'code', 787)),
      );
    });
  });

  test('every connection is set up the same way', () async {
    final db = StoreDatabase(
      openEncrypted(
        file(database),
        keyOf(1),
        newestVersion: StoreDatabase.newestVersion,
        mayMigrate: true,
        mayCreate: true,
      ),
    );
    addTearDown(db.close);
    Future<Object?> pragma(String name) async =>
        (await db.customSelect('PRAGMA $name').getSingle()).data.values.first;
    expect(await pragma('cipher'), 'chacha20');
    expect(await pragma('journal_mode'), 'wal');
    expect(await pragma('synchronous'), 2, reason: 'FULL');
    expect(await pragma('foreign_keys'), 1);
    expect(await pragma('busy_timeout'), 5000);
    // 2 is "in memory": no temporary file in the clear.
    expect(await pragma('temp_store'), 2);
  });

  group('on the disk', () {
    test('a plain SQLite tool cannot open the file', () async {
      await firstRun();
      expect(
        () => openRaw(folder).select('SELECT * FROM member'),
        throwsA(isA<SqliteException>()),
      );
      expect(
        openRaw(folder, keyOf(1)).select('SELECT display_name FROM member'),
        [
          {'display_name': owner.name},
        ],
      );
    });

    test(
      'no file holds a readable name, the pending writes included',
      () async {
        final opened = await open(folder, vault) as StoreOpened;
        await opened.store.identity.createOwner(owner, changeAt(0));
        final names = folder.listSync().map((e) => e.uri.pathSegments.last);
        expect(names, contains('$database-wal'));
        expect(filesHolding(folder, owner.name), isEmpty);
        expect(filesHolding(folder, 'SQLite format 3'), isEmpty);
      },
    );
  });
}

/// The names of what [act] deletes in [folder], in the order it does.
Future<List<String>> _deleted(
  Directory folder,
  Future<void> Function() act,
) async {
  final seen = <String>[];
  final watch = folder.watch(events: FileSystemEvent.delete).listen((one) {
    seen.add(Uri.file(one.path).pathSegments.last);
  });
  await act();
  await Future<void>.delayed(const Duration(milliseconds: 50));
  await watch.cancel();
  return seen;
}

/// It is there, and the phone could not say that it is written.
final class _BrokenMark extends Fake implements File {
  new(this.path, {required this.canGo});

  @override
  final String path;
  final bool canGo;

  @override
  Future<File> writeAsString(
    String contents, {
    FileMode mode = FileMode.write,
    Encoding encoding = utf8,
    bool flush = false,
  }) => throw const FileSystemException('flush');

  @override
  bool existsSync() => true;

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) async =>
      canGo ? this : throw const FileSystemException('read only');
}
