import 'dart:io';

import 'package:test/test.dart';

import '../tool/check_store.dart' show readSchemas, schemas;
import '../tool/check_tables.dart';

void main() {
  final chapter = File(spec).readAsStringSync();
  final described = describedTables(chapter);
  final schema = readSchemas(Directory(schemas))[1]!;

  List<String> withChange(String from, String to) {
    expect(schema, contains(from), reason: 'the break must land');
    final changed = schema.replaceAll(from, to);
    return [
      ...compareTables(described: described, exported: exportedTables(changed)),
      ...looseTables(changed),
    ];
  }

  test('reads a table of the chapter, its sync columns included', () {
    final member = described['member']!;
    expect(member.keys, containsAll(['household_id', 'deleted_at', 'role']));
    expect(member['role']!.values, {'owner', 'member', 'viewer'});
    expect(member['deleted_at']!.nullable, isTrue);
    expect(described['household']!.keys, isNot(contains('household_id')));
    expect(described['setting']!.keys, ['key', 'value', 'updated_at']);
    expect(described, hasLength(44));
  });

  test('the real tables pass', () {
    expect(withChange('"member"', '"member"'), isEmpty);
  });

  test('refuses a column that is missing, renamed or new', () {
    expect(
      withChange(r'\"week_start\"', r'\"first_day\"'),
      unorderedEquals([
        'member.week_start is missing',
        startsWith('member.first_day is not in'),
      ]),
    );
  });

  // `FND-003` acceptance 4.
  test('refuses a synced table without a sync column', () {
    expect(
      withChange(r'\"deleted_at\"', r'\"removed_at\"'),
      containsAll([
        'member.deleted_at is missing',
        'household.deleted_at is missing',
      ]),
    );
  });

  test('refuses another kind, another null and another list', () {
    expect(withChange(r'\"display_name\" TEXT', r'\"display_name\" INTEGER'), [
      startsWith('member.display_name is'),
      startsWith('payee.display_name is'),
    ]);
    expect(
      withChange(r'\"bidi_marks\" TEXT NULL', r'\"bidi_marks\" TEXT NOT NULL'),
      hasLength(1),
    );
    expect(withChange("'owner', ", ''), [contains('member.role takes')]);
  });

  test('refuses another key, a lost link and a table that is not strict', () {
    expect(withChange(') STRICT', ')'), hasLength(16));
    expect(
      withChange(
        r'PRIMARY KEY (\"key\", \"valid_from\")',
        r'PRIMARY KEY (\"key\")',
      ),
      [startsWith('parameter_value.valid_from is not in the primary key')],
    );
    expect(
      withChange('REFERENCES household (id)', ''),
      allOf(
        hasLength(10),
        contains('member.household_id points to null, not household.id'),
      ),
    );
  });

  test('refuses an index that is missing, or that nobody asked for', () {
    List<String> compare(String table, Set<String> columns) => compareIndexes(
      described: describedIndexes(chapter),
      exported: {table: columns},
      tables: [table],
    );
    expect(compare('payee_alias', {'household_id, pattern'}), isEmpty);
    expect(compare('payee_alias', {'pattern'}), [
      'payee_alias has no index on (household_id, pattern)',
      'payee_alias has an index on (pattern) that is not in $spec',
    ]);
    expect(compare('tag', {}), isEmpty);
    expect(
      describedIndexes(chapter)['transaction'],
      hasLength(8),
      reason: 'the list goes over two lines',
    );
  });

  test('reads a list whose values are explained', () {
    Set<String> values(String table, String column) =>
        described[table]![column]!.values;
    expect(values('receipt', 'reader'), {'tesseract', 'system', 'none'});
    expect(values('rating', 'use_level'), {'often', 'sometimes', 'never'});
    expect(values('scheduled_notification', 'state'), hasLength(5));
    expect(values('suggestion', 'action_kind'), hasLength(10));
  });

  test('refuses a table the chapter does not know', () {
    expect(
      withChange(r'\"setting\"', r'\"preference\"').join(),
      isEmpty,
      reason: 'the name comes from the entity, not from the statement',
    );
    expect(withChange('"name": "setting"', '"name": "preference"'), [
      startsWith('preference is not in'),
    ]);
  });
}
