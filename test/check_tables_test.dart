import 'dart:io';

import 'package:test/test.dart';

import '../tool/check_store.dart' show readSchemas, readVersion, schemas, store;
import '../tool/check_tables.dart';

void main() {
  final chapter = File(spec).readAsStringSync();
  final described = describedTables(chapter);
  final newest = readVersion(
    File('$store/lib/src/database.dart').readAsStringSync(),
  )!;
  final schema = readSchemas(Directory(schemas))[newest]!;

  List<String> withChange(String from, String to) {
    expect(schema, contains(from), reason: 'the break must land');
    final changed = schema.replaceAll(from, to);
    return [
      ...compareTables(
        described: described,
        exported: exportedTables(changed),
        later: laterColumns(chapter),
      ),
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
    expect(described, hasLength(50));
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

  test('leaves out a column of a package to come, and says when it came', () {
    const chapter =
        '### Entity: Pet\n'
        '| `name` | TEXT | no | |\n'
        '| `chip` | TEXT | no | Its number. Comes with `WPK-099` |\n';
    const text = (
      type: 'TEXT',
      nullable: false,
      values: <String>{},
      isKey: false,
      link: null,
    );
    List<String> problems(Map<String, Column> columns) => compareTables(
      described: describedTables(chapter),
      exported: {'pet': columns},
      later: laterColumns(chapter),
    );
    expect(laterColumns(chapter), {
      'pet': {'chip'},
    });
    expect(problems({'name': text}), isEmpty);
    expect(problems({}), ['pet.name is missing']);
    expect(problems({'name': text, 'chip': text}), [
      'pet.chip is said to come later',
    ]);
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
    expect(withChange(') STRICT', ')'), hasLength(43));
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
        hasLength(35),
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
      hasLength(11),
      reason: 'the list goes over two lines',
    );
  });

  test('reads what is unique from a line, and from the note of a column', () {
    final unique = describedUnique(chapter);
    expect(unique['fx_rate'], {'base, provider, quote, rate_date, rate_kind'});
    expect(unique['transaction_tag'], {'tag_id, transaction_id'});
    expect(unique['pocket_setting'], {'currency, household_id'});
    // `store` compares the names: SQLite cannot.
    expect(unique['tag'], isEmpty);
  });

  test('refuses a rule of uniqueness that is lost, or that is not asked', () {
    List<String> check(String from, String to) {
      expect(schema, contains(from), reason: 'the break must land');
      return compareUnique(
        described: describedUnique(chapter),
        exported: exportedUnique(schema.replaceFirst(from, to)),
        tables: exportedTables(schema).keys,
      );
    }

    expect(check('fx_rate', 'fx_rate'), isEmpty);
    const rule =
        r'UNIQUE (\"rate_date\", \"base\", \"quote\", \"provider\", '
        r'\"rate_kind\")';
    expect(check(rule, 'CHECK (1)'), [
      'fx_rate may hold (base, provider, quote, rate_date, rate_kind) twice',
    ]);
    expect(check(rule, '$rule, ${r'UNIQUE (\"rate\")'}'), [
      'fx_rate wants (rate) unique, unlike $spec',
    ]);
    // The other two ways drift writes one.
    const rate = r'\"rate\" TEXT NOT NULL';
    expect(check(rate, '$rate UNIQUE'), hasLength(1));
    expect(
      check('CREATE INDEX payee_alias', 'CREATE UNIQUE INDEX payee_alias'),
      hasLength(1),
    );
  });

  test('refuses a built table that is gone, and a new one nobody listed', () {
    final tables = exportedTables(schema).keys.toSet();
    expect(compareBuilt(listed: tables, exported: tables), isEmpty);
    expect(compareBuilt(listed: tables, exported: tables.difference({'tag'})), [
      'tag is in $builtList and has no table',
    ]);
    expect(compareBuilt(listed: {}, exported: {'tag'}), [
      'tag is built: add it to $builtList',
    ]);
  });

  test('reads a list whose values are explained', () {
    Set<String> values(String table, String column) =>
        described[table]![column]!.values;
    const readers = {'tesseract', 'system', 'pdf', 'none'};
    expect(values('receipt', 'reader'), readers);
    expect(values('rating', 'use_level'), {'often', 'sometimes', 'never'});
    expect(values('scheduled_notification', 'state'), hasLength(4));
    expect(values('suggestion', 'state'), hasLength(5));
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
