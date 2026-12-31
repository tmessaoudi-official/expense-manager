/// Compares the exported tables with the ones docs/spec/02-data-model.md
/// describes: the same columns, kinds, empty values, lists of values, primary
/// keys and links, all strict, and the sync columns of §1.2 on every table
/// marked "Synced: yes" (`FND-003`, acceptance 4). The indexes and what is
/// unique too. `tool/built_tables.txt` lists the tables the code has.
library;

import 'dart:convert';
import 'dart:io';

import 'check_store.dart' show readSchemas, schemas;
import 'check_vectors.dart' show readBuilt;

const spec = 'docs/spec/02-data-model.md';
const builtList = 'tool/built_tables.txt';

/// One column: its kind, whether it may be empty, its list of values, whether
/// it is in the primary key, and the column it points to.
typedef Column = ({
  String type,
  bool nullable,
  Set<String> values,
  bool isKey,
  String? link,
});

/// A column that the chapter gives to a package to come.
final _later = RegExp(r'Comes with `WPK-\d{3}`');

const Map<String, Column> _syncColumns = {
  'id': (type: 'TEXT', nullable: false, values: {}, isKey: true, link: null),
  'household_id': (
    type: 'TEXT',
    nullable: false,
    values: {},
    isKey: false,
    link: 'household.id',
  ),
  'created_at': _instant,
  'updated_at': _instant,
  'deleted_at': (
    type: 'INTEGER',
    nullable: true,
    values: {},
    isKey: false,
    link: null,
  ),
};
const Column _instant = (
  type: 'INTEGER',
  nullable: false,
  values: {},
  isKey: false,
  link: null,
);

/// `CurrencyFormat` is the table `currency_format`.
String tableNameOf(String entity) => entity
    .replaceAllMapped(RegExp('(?<=.)[A-Z]'), (match) => '_${match[0]}')
    .toLowerCase();

/// The columns that a package to come brings, by table.
Map<String, Set<String>> laterColumns(String markdown) => {
  for (final section in markdown.split('### Entity: ').skip(1))
    tableNameOf(section.split('\n').first.trim()): {
      for (final row in RegExp(
        r'^\| `(\w+)` \|(.*)$',
        multiLine: true,
      ).allMatches(section))
        if (_later.hasMatch(row[2]!)) row[1]!,
    },
};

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
    // "Primary key with `currency`": the note stands on one of the two.
    final keys = {
      for (final row in rows)
        if (RegExp(r'Primary key(?: with ((?:(?:, | and )?`\w+`)+))?')
                .firstMatch(row[4]!)
            case final note?) ...[
          row[1]!,
          for (final other in RegExp(r'`(\w+)`').allMatches(note[1] ?? ''))
            other[1]!,
        ],
    };
    for (final row in rows) {
      final link = RegExp(r'References `(\w+)\.(\w+)`').firstMatch(row[4]!);
      columns[row[1]!] = (
        type: row[2]!,
        nullable: row[3] == 'yes',
        values: _listedValues(row[4]!.trim()),
        isKey: keys.contains(row[1]),
        link: link == null ? null : '${tableNameOf(link[1]!)}.${link[2]}',
      );
    }
    tables[tableNameOf(section.split('\n').first.trim())] = columns;
  }
  return tables;
}

/// The values of notes that open with a list: "`owner`, `member` (of the
/// household) or `viewer`."
Set<String> _listedValues(String notes) {
  final list = RegExp(
    r'(?<=^(?:[^`:]*: )?)`[a-z_]+`(?: \([^)]*\))?(?:(?:,| or) `[a-z_]+`(?: \([^)]*\))?)+',
  ).stringMatch(notes)?.replaceAll(RegExp(r'\([^)]*\)'), '');
  return list == null
      ? {}
      : {for (final match in RegExp('`([a-z_]+)`').allMatches(list)) match[1]!};
}

Map<String, Map<String, Column>> exportedTables(String schema) {
  return {
    for (final MapEntry(key: name, value: sql) in _statements(schema).entries)
      if (sql.startsWith('CREATE TABLE')) name: _columns(sql),
  };
}

/// What creates each table and each index, by its name.
Map<String, String> _statements(String schema) => {
  for (final entity
      in ((jsonDecode(schema) as Map<String, Object?>)['fixed_sql']! as List)
          .cast<Map<String, Object?>>())
    entity['name']! as String:
        ((entity['sql']! as List).single as Map)['sql'] as String,
};

/// "Indexes: `(account_id, date)`, `(status)`." gives `account_id, date` and
/// `status`.
Map<String, Set<String>> describedIndexes(String markdown) => {
  for (final section in markdown.split('### Entity: ').skip(1))
    tableNameOf(section.split('\n').first.trim()): {
      for (final list in RegExp(
        r'^Index(?:es)?: ((?:`\([^)]+\)`[,.]?\s+)+)',
        multiLine: true,
      ).allMatches(section))
        for (final one in RegExp(r'`\(([^)]+)\)`').allMatches(list[1]!))
          one[1]!,
    },
};

Map<String, Set<String>> exportedIndexes(String schema) {
  final indexes = <String, Set<String>>{};
  for (final sql in _statements(schema).values) {
    final index = RegExp(r'^CREATE INDEX \w+ ON "?(\w+)"? \(([^)]*)\)')
        .firstMatch(sql);
    if (index == null) continue;
    indexes.putIfAbsent(index[1]!, () => {}).add(index[2]!.replaceAll('"', ''));
  }
  return indexes;
}

List<String> compareIndexes({
  required Map<String, Set<String>> described,
  required Map<String, Set<String>> exported,
  required Iterable<String> tables,
}) => [
  for (final table in tables) ...[
    for (final columns
        in described[table]?.difference(exported[table] ?? {}) ?? <String>{})
      '$table has no index on ($columns)',
    for (final columns
        in exported[table]?.difference(described[table] ?? {}) ?? <String>{})
      '$table has an index on ($columns) that is not in $spec',
  ],
];

/// The same columns in another order are the same rule.
String _group(Iterable<String> columns) =>
    (columns.map((name) => name.replaceAll('"', '').trim()).toList()..sort())
        .join(', ');

/// "Unique: `(rate_date, base)`." under a table, or in the note of a column
/// "Unique with `series_id`" and "Unique per household". Where the note goes on
/// with ", without regard to case", `store` holds the rule and SQLite cannot.
Map<String, Set<String>> describedUnique(String markdown) => {
  for (final section in markdown.split('### Entity: ').skip(1))
    tableNameOf(section.split('\n').first.trim()): {
      for (final rule in RegExp(
        r'^Unique: `\(([^)]+)\)`',
        multiLine: true,
      ).allMatches(section))
        _group(rule[1]!.split(',')),
      for (final note in RegExp(
        r'^\| `(\w+)` \|.*\bUnique (?:with `(\w+)`|per household(?!,))',
        multiLine: true,
      ).allMatches(section))
        _group([note[1]!, note[2] ?? 'household_id']),
    },
};

Map<String, Set<String>> exportedUnique(String schema) {
  final unique = <String, Set<String>>{};
  _statements(schema).forEach((name, sql) {
    final index = RegExp(r'^CREATE UNIQUE INDEX \w+ ON "?(\w+)"? \(([^)]*)\)')
        .firstMatch(sql);
    unique.putIfAbsent(index?[1] ?? name, () => {}).addAll([
      if (index != null) _group(index[2]!.split(',')),
      for (final rule in RegExp(r'\bUNIQUE \(([^)]*)\)').allMatches(sql))
        _group(rule[1]!.split(',')),
      for (final column in RegExp(
        r'"(\w+)" (?:TEXT|INTEGER)[^,]*\bUNIQUE\b(?! \()',
      ).allMatches(sql))
        column[1]!,
    ]);
  });
  return unique;
}

List<String> compareUnique({
  required Map<String, Set<String>> described,
  required Map<String, Set<String>> exported,
  required Iterable<String> tables,
}) => [
  for (final table in tables)
    if ((described[table] ?? {}, exported[table] ?? {}) case (
      final wanted,
      final found,
    )) ...[
      for (final columns in wanted.difference(found))
        '$table may hold ($columns) twice',
      for (final columns in found.difference(wanted))
        '$table wants ($columns) unique, unlike $spec',
    ],
];

List<String> compareBuilt({
  required Set<String> listed,
  required Set<String> exported,
}) => [
  for (final table in listed.difference(exported))
    '$table is in $builtList and has no table',
  for (final table in exported.difference(listed))
    '$table is built: add it to $builtList',
];

Map<String, Column> _columns(String createTable) {
  final key = RegExp(r'PRIMARY KEY \(([^)]*)\)').firstMatch(createTable);
  final keys = {
    for (final name in RegExp(r'"(\w+)"').allMatches(key?[1] ?? '')) name[1]!,
  };
  return {
    for (final match in RegExp(
      r'"(\w+)" (TEXT|INTEGER|REAL|BLOB|ANY) (NOT NULL|NULL)'
      r'''(?:(?! REFERENCES)[^,(]*CHECK ?\("\w+" IN \(((?:'\w+'(?:, )?)+)\)\))?'''
      r'(?:[^,(]* REFERENCES "?(\w+)"? ?\("?(\w+)"?\))?',
    ).allMatches(createTable))
      match[1]!: (
        type: match[2]!,
        nullable: match[3] == 'NULL',
        values: {
          for (final value in RegExp(r"'(\w+)'").allMatches(match[4] ?? ''))
            value[1]!,
        },
        isKey: keys.contains(match[1]),
        link: match[5] == null ? null : '${match[5]}.${match[6]}',
      ),
  };
}

/// The tables that SQLite would let take a fraction for an amount.
List<String> looseTables(String schema) => [
  for (final MapEntry(key: name, value: sql) in _statements(schema).entries)
    if (sql.startsWith('CREATE TABLE') &&
        !RegExp(r'\) STRICT;?$').hasMatch(sql))
      '$name is not strict',
];

List<String> compareTables({
  required Map<String, Map<String, Column>> described,
  required Map<String, Map<String, Column>> exported,
  Map<String, Set<String>> later = const {},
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
      if (later[table]?.contains(name) ?? false) {
        if (have != null) problems.add('$table.$name is said to come later');
        continue;
      }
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
      } else if (want.isKey != have.isKey) {
        problems.add(
          '$table.$name is ${have.isKey ? '' : 'not '}in the primary key, '
          'unlike in $spec',
        );
      } else if (want.link != have.link) {
        problems.add('$table.$name points to ${have.link}, not ${want.link}');
      }
    }
  }
  return problems;
}

void main() {
  final versions = readSchemas(Directory(schemas));
  final newest = (versions.keys.toList()..sort()).last;
  final exported = exportedTables(versions[newest]!);
  final chapter = File(spec).readAsStringSync();
  final described = describedTables(chapter);
  final problems = [
    ...compareTables(
      described: described,
      exported: exported,
      later: laterColumns(chapter),
    ),
    ...compareIndexes(
      described: describedIndexes(chapter),
      exported: exportedIndexes(versions[newest]!),
      tables: exported.keys,
    ),
    ...compareUnique(
      described: describedUnique(chapter),
      exported: exportedUnique(versions[newest]!),
      tables: exported.keys,
    ),
    ...looseTables(versions[newest]!),
    ...compareBuilt(
      listed: readBuilt(File(builtList).readAsStringSync()),
      exported: exported.keys.toSet(),
    ),
  ]..forEach(stderr.writeln);
  stdout.writeln(
    'check_tables: ${problems.length} problem(s), '
    '${exported.length} of ${described.length} tables built',
  );
  if (problems.isNotEmpty) exitCode = 1;
}
