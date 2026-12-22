/// Compares the exported tables with the ones docs/spec/02-data-model.md
/// describes: the same columns, kinds, empty values and lists of values, and
/// the sync columns of §1.2 on every table marked "Synced: yes" (`FND-003`,
/// acceptance 4). A table the code does not have yet is not a problem.
library;

import 'dart:convert';
import 'dart:io';

import 'check_store.dart' show readSchemas, schemas;

const spec = 'docs/spec/02-data-model.md';

/// One column: its kind, whether it may be empty, and its list of values.
typedef Column = ({String type, bool nullable, Set<String> values});

const Map<String, Column> _syncColumns = {
  'id': (type: 'TEXT', nullable: false, values: {}),
  'household_id': (type: 'TEXT', nullable: false, values: {}),
  'created_at': (type: 'INTEGER', nullable: false, values: {}),
  'updated_at': (type: 'INTEGER', nullable: false, values: {}),
  'deleted_at': (type: 'INTEGER', nullable: true, values: {}),
};

/// `CurrencyFormat` is the table `currency_format`.
String tableNameOf(String entity) => entity
    .replaceAllMapped(RegExp('(?<=.)[A-Z]'), (match) => '_${match[0]}')
    .toLowerCase();

Map<String, Map<String, Column>> describedTables(String markdown) {
  final tables = <String, Map<String, Column>>{};
  for (final section in markdown.split('### Entity: ').skip(1)) {
    final synced = RegExp(r'Synced:\s+yes(\s+\(without)?').firstMatch(section);
    final columns = <String, Column>{
      if (synced != null)
        for (final MapEntry(:key, :value) in _syncColumns.entries)
          if (key != 'household_id' || synced[1] == null) key: value,
    };
    final rows = RegExp(
      r'^\| `(\w+)` \| (TEXT|INTEGER)[^|]*\| (yes|no) \|(.*)\|$',
      multiLine: true,
    ).allMatches(section);
    for (final row in rows) {
      columns[row[1]!] = (
        type: row[2]!,
        nullable: row[3] == 'yes',
        values: _listedValues(row[4]!.trim()),
      );
    }
    tables[tableNameOf(section.split('\n').first.trim())] = columns;
  }
  return tables;
}

/// The values of notes that open with a list: "`owner`, `member`, `viewer`."
Set<String> _listedValues(String notes) {
  final list = RegExp('^`[a-z_]+`(?:(?:,| or) `[a-z_]+`)+').stringMatch(notes);
  return list == null
      ? {}
      : {for (final match in RegExp('`([a-z_]+)`').allMatches(list)) match[1]!};
}

Map<String, Map<String, Column>> exportedTables(String schema) {
  final fixed =
      (jsonDecode(schema) as Map<String, Object?>)['fixed_sql']! as List;
  return {
    for (final entity in fixed.cast<Map<String, Object?>>())
      entity['name']! as String: _columns(
        ((entity['sql']! as List).single as Map)['sql'] as String,
      ),
  };
}

Map<String, Column> _columns(String createTable) => {
  for (final match in RegExp(
    r'"(\w+)" (TEXT|INTEGER|REAL|BLOB|ANY) (NOT NULL|NULL)'
    r'''(?:(?! REFERENCES)[^,(]*CHECK ?\("\w+" IN \(((?:'\w+'(?:, )?)+)\)\))?''',
  ).allMatches(createTable))
    match[1]!: (
      type: match[2]!,
      nullable: match[3] == 'NULL',
      values: {
        for (final value in RegExp(r"'(\w+)'").allMatches(match[4] ?? ''))
          value[1]!,
      },
    ),
};

List<String> compareTables({
  required Map<String, Map<String, Column>> described,
  required Map<String, Map<String, Column>> exported,
}) {
  final problems = <String>[];
  for (final MapEntry(key: table, value: columns) in exported.entries) {
    final wanted = described[table];
    if (wanted == null) {
      problems.add('$table is not in $spec');
      continue;
    }
    for (final name in {...wanted.keys, ...columns.keys}) {
      final (want, have) = (wanted[name], columns[name]);
      if (want == null) {
        problems.add('$table.$name is not in $spec');
      } else if (have == null) {
        problems.add('$table.$name is missing');
      } else if (want.type != have.type || want.nullable != have.nullable) {
        problems.add('$table.$name is $have, $spec says $want');
      } else if (want.values.difference(have.values).isNotEmpty ||
          have.values.difference(want.values).isNotEmpty) {
        problems.add(
          '$table.$name takes ${have.values}, $spec says ${want.values}',
        );
      }
    }
  }
  return problems;
}

void main() {
  final versions = readSchemas(Directory(schemas));
  final newest = (versions.keys.toList()..sort()).last;
  final exported = exportedTables(versions[newest]!);
  final described = describedTables(File(spec).readAsStringSync());
  final problems = compareTables(described: described, exported: exported)
    ..forEach(stderr.writeln);
  stdout.writeln(
    'check_tables: ${problems.length} problem(s), '
    '${exported.length} of ${described.length} tables built',
  );
  if (problems.isNotEmpty) exitCode = 1;
}
