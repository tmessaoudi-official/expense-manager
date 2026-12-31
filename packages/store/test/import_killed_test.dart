import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'killed_import.dart';
import 'killed_restore.dart' show EveryStatement, textOf;
import 'ledger.dart';

/// The app is killed during an import: the whole import is there, or none of
/// it (`NFR-004` acceptance 1). On real, sealed files.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory folder;
  late FakeVault vault;
  late String before;

  Future<Store> opened(Directory folder) async =>
      (await open(folder, vault) as StoreOpened).store;

  Future<String> held(Store store) async =>
      textOf((await store.backup.read(changeAt(6))).rows!);

  Future<int> entries(Store store) async =>
      (await store.entries.readAll()).length;

  setUp(() async {
    folder = newFolder();
    vault = FakeVault();
    final store = await opened(folder);
    await fillForImport(store);
    before = await held(store);
    await store.close();
  });

  Directory copied() {
    final copy = newFolder();
    for (final file in folder.listSync().whereType<File>()) {
      file.copySync('${copy.path}/${file.uri.pathSegments.last}');
    }
    return copy;
  }

  /// Imports in [at], with [act] before each statement.
  Future<void> watched(Directory at, void Function() act) async {
    final witness = _BeforeEach(act);
    final db = openLedger(at, witness);
    await db.customSelect('SELECT 1').get();
    witness.isWatching = true;
    await importLines(Store(db));
    witness.isWatching = false;
    await db.close();
  }

  test('before any statement, all of it or nothing is there', () async {
    // The files as they are at that moment: all that a kill leaves.
    final left = <Directory>[];
    await watched(folder, () => left.add(copied()));
    expect(left, hasLength(greaterThan(40)));
    for (final (index, at) in left.indexed) {
      final store = await opened(at);
      expect(await held(store), before, reason: 'before statement $index');
      expect(await store.health.check(), isEmpty);
      await store.close();
    }
    final store = await opened(folder);
    expect(await entries(store), 20);
    expect(await store.health.check(), isEmpty);
    await store.close();
  });

  // The same for real, in a process of its own.
  for (final isKilled in [true, false]) {
    test(isKilled ? 'killed at its last step' : 'not killed', () async {
      var number = 0;
      if (isKilled) await watched(copied(), () => number++);
      final done = await Process.run(Platform.resolvedExecutable, [
        'run',
        'test/killed_import.dart',
        folder.path,
        '$number',
      ]);
      expect('${done.stdout}'.contains('whole'), !isKilled);
      final store = await opened(folder);
      expect(await entries(store), isKilled ? 3 : 20);
      if (isKilled) {
        expect(await held(store), before, reason: '${done.stderr}');
      }
      expect(await store.health.check(), isEmpty);
      await store.close();
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}

/// Does something before each statement of an import.
final class _BeforeEach extends EveryStatement {
  new(this._act);

  final void Function() _act;
  bool isWatching = false;

  @override
  void next() {
    if (isWatching) _act();
  }
}
