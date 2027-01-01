import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show QueryExecutor, QueryInterceptor;
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:store/src/opening/functions.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

final now = DateTime.utc(2026, 12, 22, 9, 30);
final today = Day(2026, 12, 22);

int _identifiers = 0;

/// The [minute]th minute after [now]. Identifiers grow in the order they are
/// asked for, as real ones do.
Change changeAt(int minute, {Day? on}) => Change(
  at: now.add(Duration(minutes: minute)),
  today: on ?? today,
  newId: () {
    final number = (++_identifiers).toRadixString(16).padLeft(12, '0');
    return '0198c0de-0000-7000-9000-$number';
  },
);

/// A ledger in memory, with what the real one has beside its tables.
QueryExecutor memory() => NativeDatabase.memory(setup: installFunctions);

/// Keeps the questions put to the database.
final class Recorder extends QueryInterceptor {
  final List<(String, List<Object?>)> selects = [];

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    selects.add((statement, args));
    return super.runSelect(executor, statement, args);
  }
}

/// Stands in for the phone's key storage. What a real Keystore or Keychain does
/// is VER-001 and VER-014, not this.
final class FakeVault implements KeyVault {
  new([this.reading = const KeyAbsent()]);

  KeyReading reading;
  bool forgets = false;
  final List<Uint8List> written = [];

  @override
  Future<KeyReading> read() async => reading;

  @override
  Future<void> write(Uint8List key) async {
    written.add(key);
    if (!forgets) reading = KeyFound(key);
  }
}

Uint8List keyOf(int seed) =>
    Uint8List.fromList(List.generate(keyLength, (i) => (seed * 31 + i) % 256));

Directory newFolder() {
  final folder = Directory.systemTemp.createTempSync('ledger');
  addTearDown(() => folder.deleteSync(recursive: true));
  return folder;
}

Future<StoreOpening> open(
  Directory folder,
  FakeVault vault, {
  int newKeySeed = 1,
  Opener opener = Opener.app,
}) async {
  final opening = await openStore(
    folder: folder,
    vault: vault,
    newKey: () => keyOf(newKeySeed),
    opener: opener,
  );
  if (opening is StoreOpened) addTearDown(opening.store.close);
  return opening;
}

/// Opens the file as SQLite's own tools would, with a key when one is given.
Database openRaw(Directory folder, [Uint8List? key]) {
  final db = sqlite3.open('${folder.path}/${LedgerFiles.database}');
  addTearDown(db.close);
  if (key != null) {
    final hex = key.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    db
      ..execute("PRAGMA cipher = 'chacha20'")
      ..execute("PRAGMA key = \"x'$hex'\"");
  }
  return db;
}

/// The files of [folder] that hold [text] in the clear.
List<String> filesHolding(Directory folder, String text) => [
  for (final file in folder.listSync(recursive: true).whereType<File>())
    if (latin1.decode(file.readAsBytesSync()).contains(text))
      file.uri.pathSegments.last,
];

final owner = Person(
  id: '0198c0de-0000-7000-8000-000000000002',
  householdId: '0198c0de-0000-7000-8000-000000000001',
  name: 'PRUDENCE',
  locale: 'fr-TN',
  homeCurrency: Currency.of('TND'),
  reportingCurrency: Currency.of('EUR'),
  digits: DigitsStyle.arabicIndic,
  weekStart: 1,
  country: 'TN',
);
