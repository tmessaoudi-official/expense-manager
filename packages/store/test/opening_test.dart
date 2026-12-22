import 'dart:io';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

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

  Future<void> firstRun() async {
    final opened = await open(folder, vault) as StoreOpened;
    await opened.store.identity.createOwner(owner, now: now);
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

    for (final name in [
      LedgerFiles.restoreMarker,
      LedgerFiles.incoming,
      LedgerFiles.replaced,
      '$database-wal',
    ]) {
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
      file(LedgerFiles.replaced).writeAsStringSync('x');
      vault.reading = const KeyUnreadable();
      await deleteLedger(folder);
      expect(folder.listSync(), isEmpty);
      final opening = await open(folder, vault, newKeySeed: 2) as StoreOpened;
      expect(opening.isFirstRun, isTrue);
      expect(vault.written.last, keyOf(2));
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
          app.store.settings.write('app.$i', '$i', now: now),
          task.store.settings.write('task.$i', '$i', now: now),
        ],
      ]);
      expect(await app.store.settings.read('task.19'), '19');
      expect(await task.store.settings.read('app.19'), '19');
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

  test('every connection is set up the same way', () async {
    final db = StoreDatabase(
      openEncrypted(
        file(database),
        keyOf(1),
        newestVersion: StoreDatabase.newestVersion,
        mayMigrate: true,
      ),
    );
    addTearDown(db.close);
    Future<Object?> pragma(String name) async =>
        (await db.customSelect('PRAGMA $name').getSingle()).data.values.first;
    expect(await pragma('cipher'), 'chacha20');
    expect(await pragma('journal_mode'), 'wal');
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
        await opened.store.identity.createOwner(owner, now: now);
        final names = folder.listSync().map((e) => e.uri.pathSegments.last);
        expect(names, contains('$database-wal'));
        expect(filesHolding(folder, owner.name), isEmpty);
        expect(filesHolding(folder, 'SQLite format 3'), isEmpty);
      },
    );
  });
}
