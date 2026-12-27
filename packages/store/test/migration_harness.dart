import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:store/src/database.dart';

/// The exported schemas, by version.
Map<int, Map<String, Object?>> exportedSchemas() => {
  for (final file in Directory('drift_schemas').listSync().whereType<File>())
    if (RegExp(r'_v(\d+)\.json$').firstMatch(file.path) case final match?)
      int.parse(match[1]!):
          jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
};

/// The statements that create the tables of an exported schema.
List<String> creation(Map<String, Object?> schema) => [
  for (final entity in schema['fixed_sql']! as List)
    for (final statement in (entity as Map)['sql'] as List)
      (statement as Map)['sql'] as String,
];

/// Shipped with the app and brought up to date at every opening: their rows may
/// change on purpose (`refreshReferenceRows`), so only their shape is compared.
const _refreshed = {'currency', 'currency_format'};

/// Columns that a later version dropped. What became of their values has a test
/// of its own.
const _dropped = {'transaction.reimbursed_transaction_id'};

typedef Rows = Map<String, List<Map<String, Object?>>>;

Rows readRows(raw.Database db) => {
  for (final table in db.select(
    "SELECT name FROM sqlite_schema WHERE type = 'table' ORDER BY name",
  ))
    table['name'] as String: [
      for (final row in db.select('SELECT * FROM "${table['name']}"')) {...row},
    ],
};

/// Builds a database of an old version with [samples] in it, lets [migrate]
/// open it, and lists what is wrong afterwards: a shape that is not the
/// current one, or a value that was there before and is not any more.
Future<List<String>> migrationProblems({
  required List<String> creation,
  required int version,
  required String samples,
  required StoreDatabase Function(QueryExecutor) migrate,
}) async {
  final db = raw.sqlite3.openInMemory();
  creation.forEach(db.execute);
  db
    ..execute(samples)
    ..userVersion = version;
  final before = readRows(db);
  final problems = [
    for (final MapEntry(key: table, value: rows) in before.entries)
      if (rows.isEmpty)
        'the samples of version $version leave $table empty'
      else
        // A step that empties the column would go unseen.
        for (final column in rows.first.keys)
          if (rows.every((row) => row[column] == null))
            'the samples of version $version leave $table.$column empty',
  ];

  final store = migrate(NativeDatabase.opened(db));
  try {
    await store.customSelect('SELECT 1').get();
    await store.validateDatabaseSchema(
      options: const ValidationOptions(validateDropped: true),
    );
    for (final table in db.select('PRAGMA table_list')) {
      final name = table['name'] as String;
      if (table['strict'] == 0 && !name.startsWith('sqlite_')) {
        problems.add('$name is not strict');
      }
    }
    final after = readRows(db);
    for (final MapEntry(key: table, value: rows) in before.entries) {
      if (_refreshed.contains(table)) continue;
      for (final row in rows) {
        final kept = (after[table] ?? []).any(
          (now) => row.entries.every(
            (cell) => now.containsKey(cell.key)
                ? now[cell.key] == cell.value
                : _dropped.contains('$table.${cell.key}'),
          ),
        );
        if (!kept) problems.add('$table lost or changed $row');
      }
      if ((after[table]?.length ?? 0) > rows.length) {
        problems.add('$table has rows that nobody wrote');
      }
    }
  } on SchemaMismatch catch (error) {
    problems.add('$error');
  } finally {
    await store.close();
  }
  return problems;
}
