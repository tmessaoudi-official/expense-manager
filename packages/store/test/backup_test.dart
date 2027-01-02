import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/src/opening/functions.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';
import 'migration_harness.dart';
import 'repaid_links.dart';

/// The ledger as rows, out and back (06-architecture.md §9).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Database raw;
  late StoreDatabase db;
  late Store store;

  Future<StoreDatabase> empty() async {
    final db = StoreDatabase(memory());
    addTearDown(db.close);
    return db;
  }

  /// Every row of [db] that a backup holds, as SQLite gives it.
  Future<Map<String, List<Object?>>> all(StoreDatabase db) async => {
    for (final table in BackupRepository.carried)
      table: [
        for (final row
            in await db
                .customSelect('SELECT * FROM "$table" ORDER BY rowid')
                .get())
          if (table != 'setting' || SettingKey.of(row.read('key'))!.travels)
            row.data,
      ],
  };

  Future<LedgerRows> out() async =>
      (await store.backup.read(changeAt(5))).rows!;

  LedgerRows having(LedgerRows rows, String table, String lines) => (
    version: rows.version,
    tables: {...rows.tables, table: utf8.encode(lines)},
  );

  /// The tables that a [version] had, with the rows of now.
  LedgerRows at(int version, LedgerRows rows) => (
    version: version,
    tables: {
      for (final table in BackupRepository.carriedAt(version))
        table: rows.tables[table]!,
    },
  );

  String lines(LedgerRows rows, String table) =>
      utf8.decode(rows.tables[table]!);

  Matcher refused(LoadProblem problem, [String? table]) => throwsA(
    isA<RowsRefused>()
        .having((it) => it.problem, 'problem', problem)
        .having((it) => it.table, 'table', table),
  );

  /// Each table with two rows and each column once with a value, once without.
  setUp(() async {
    raw = sqlite3.openInMemory();
    installFunctions(raw);
    db = StoreDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);
    store = Store(db);
    await store.settings.write(SettingKey.language, 'french', now: now);
    raw.execute('PRAGMA foreign_keys = OFF');
    for (final table in BackupRepository.leftOut) {
      raw.execute('DELETE FROM "$table"');
    }
    raw
      ..execute(
        File('test/ledgers/v${db.schemaVersion}.sql').readAsStringSync(),
      )
      ..execute("DELETE FROM setting WHERE key = 'privacy.hide_amounts'")
      // Rows made for the columns: some do not add up.
      ..execute(
        'UPDATE "transaction" SET deleted_at = 7 WHERE substr(id, 35) '
        "IN ('60', '62', '63', '64')",
      );
  });

  test('each table is in a backup, or left out of it on purpose', () {
    const carried = BackupRepository.carried;
    const leftOut = BackupRepository.leftOut;
    const ofPhone = BackupRepository.ofPhone;
    expect([
      ...carried,
      ...leftOut,
      ...ofPhone,
    ], hasLength(db.allTables.length));
    expect(
      {...carried, ...leftOut, ...ofPhone},
      {for (final table in db.allTables) table.actualTableName},
    );
  });

  test('all rows come back as they were, deleted ones too', () async {
    final before = await all(db);
    expect(before.values, everyElement(isNotEmpty));
    final other = await empty();
    await Store(other).backup.fill(await out());
    expect(await all(other), before);
  });

  // Each row takes the same way in a file as it does on a phone.
  for (final (version, spaced) in [
    (5, false), (5, true), (6, false), (7, false), (8, false), //
    (9, false), (10, false), (11, false), (12, false), //
    (13, false), (14, false), (15, false), (16, false),
    (17, false), (18, false), (19, false), (20, false),
    (21, false), (22, false), (23, false), (24, false),
    (25, false), (26, false), (27, false),
  ]) {
    test(
      'what version $version wrote ${spaced ? 'with spaces ' : ''}comes back '
      'as its migration leaves it',
      () async {
        final old = sqlite3.openInMemory();
        creation(exportedSchemas()[version]!).forEach(old.execute);
        old
          ..execute(File('test/ledgers/v$version.sql').readAsStringSync())
          ..execute("UPDATE setting SET key = 'language'");
        if (version == 5) addLinksOfFive(old);
        old.userVersion = version;
        final held = readRows(old);
        const pretty = JsonEncoder.withIndent(' ');
        final rows = (
          version: version,
          tables: {
            for (final table in BackupRepository.carriedAt(version))
              table: utf8.encode(
                [
                  for (final row in held[table]!)
                    if (spaced)
                      '${pretty.convert(row).replaceAll('\n', ' ')}\n'
                    else
                      '${jsonEncode(row)}\n',
                ].join(),
              ),
          },
        );
        final migrated = StoreDatabase(NativeDatabase.opened(old));
        addTearDown(migrated.close);
        final other = await empty();
        await Store(other).backup.fill(rows);
        expect(await all(other), await all(migrated));
        expect(
          lines(await out(), 'transaction'),
          contains('"repays_transaction_id":"'),
        );
      },
    );
  }

  // No check of the database sees a column that is there no more.
  for (final (what, named) in [
    ('a row that is not there', '"0198c0de-0000-7000-8000-00000000dead"'),
    ('no row', '7'),
  ]) {
    test('rows of version 5 are refused when a purchase names '
        '$what', () async {
      final rows = await out();
      final now = RegExp('"repays_transaction_id":(null|"[^"]*")');
      final sixes = const LineSplitter().convert(lines(rows, 'transaction'));
      LedgerRows five(String named) => (
        version: 5,
        tables: having(
          at(5, rows),
          'transaction',
          [
            for (final (index, line) in sixes.indexed)
              line.replaceFirst(
                now,
                '"reimbursed_transaction_id":${index == 0 ? named : null}',
              ),
            '',
          ].join('\n'),
        ).tables,
      );
      await Store(await empty()).backup.fill(five('null'));
      final other = await empty();
      await expectLater(
        Store(other).backup.fill(five(named)),
        refused(LoadProblem.damaged, 'transaction'),
      );
      expect((await all(other)).values, everyElement(isEmpty));
    });
  }

  test('rows of version 5 without the column it had are refused', () async {
    final rows = await out();
    final other = await empty();
    await expectLater(
      Store(other).backup.fill(at(5, rows)),
      refused(LoadProblem.damaged, 'transaction'),
    );
  });

  test('more rows than are read at a time all come back, in order', () async {
    raw.execute('''
      WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n
        WHERE i < 2500)
      INSERT INTO tag (household_id, id, created_at, updated_at, name)
      SELECT (SELECT min(id) FROM household),
        printf('0198c0de-0000-7000-8000-%012x', 9000 - i), 1, 1, 'tag ' || i
      FROM n''');
    final before = await all(db);
    expect(before['tag'], hasLength(greaterThan(2500)));
    final other = await empty();
    await Store(other).backup.fill(await out());
    expect((await all(other))['tag'], before['tag']);
  });

  test('a row may come before the one it points to', () async {
    final rows = await out();
    final other = await empty();
    await Store(other).backup.fill((
      version: rows.version,
      tables: {
        for (final table in rows.tables.keys)
          table: utf8.encode(
            const LineSplitter()
                .convert(lines(rows, table))
                .reversed
                .map((line) => '$line\n')
                .join(),
          ),
      },
    ));
    expect((await all(other))['category'], hasLength(4));
  });

  test('all of the lock, and nothing else, belongs to the phone', () {
    for (final key in SettingKey.values) {
      final isOfLock = key.key.startsWith('lock.');
      expect(key.isOfPhone, isOfLock, reason: key.key);
      if (isOfLock) expect(key.travels, isFalse, reason: key.key);
    }
  });

  test('what only holds for this phone does not travel', () async {
    for (final key in SettingKey.values) {
      await store.settings.write(key, 'here', now: now);
    }
    raw.execute("INSERT INTO setting VALUES ('of.tomorrow', 'x', 1)");
    final rows = await out();
    expect(lines(rows, 'setting'), contains('"language"'));
    for (final kept in ['entry.draft', 'health.', 'of.tomorrow']) {
      expect(lines(rows, 'setting'), isNot(contains(kept)));
    }
    final other = await empty();
    await Store(other).backup.fill(rows);
    expect((await Store(other).settings.watchAll().first).keys, {
      SettingKey.language,
      SettingKey.accountsCombined,
      SettingKey.occasionalOut,
      SettingKey.budgetsOccasionalOut,
      SettingKey.usualOccasionalOut,
      SettingKey.amountsHidden,
      SettingKey.transactionsCalendar,
      SettingKey.lastAccount,
      SettingKey.lastCurrency,
      SettingKey.learnsSince,
      SettingKey.importedSince,
      SettingKey.insightsPutAway,
      SettingKey.insightsOff,
      SettingKey.receiptPhotos,
      SettingKey.hijriDates,
      SettingKey.hijriStarts,
      SettingKey.hijriLetters,
      SettingKey.zakatCountry,
      SettingKey.zakatRule,
      SettingKey.zakatStart,
      SettingKey.firstStepsPutAway,
      SettingKey.checkPutOff,
      SettingKey.checkCardOff,
      SettingKey.reminderMinute,
      SettingKey.reminderQuiet,
      SettingKey.remindersOff,
      SettingKey.reminderAmounts,
      SettingKey.backupReminder,
    });
    // Nor when a file has it: that look was at another ledger.
    final third = await empty();
    await Store(third).backup.fill(
      having(
        rows,
        'setting',
        [
          for (final key in ['health.checked_on', 'of.tomorrow', 'language'])
            '{"key":"$key","value":"x","updated_at":1}\n',
        ].join(),
      ),
    );
    expect(
      await third.customSelect('SELECT "key" FROM setting').get(),
      hasLength(1),
    );
  });

  group('is not made while', () {
    for (final (what, sql) in [
      (
        'parts do not add up',
        'UPDATE "transaction" SET deleted_at = NULL WHERE substr(id, 35) = '
            "'60'",
      ),
      (
        'a transfer has one side',
        'UPDATE "transaction" SET deleted_at = NULL WHERE substr(id, 35) = '
            "'63'",
      ),
      (
        'an account is in another currency',
        "UPDATE account SET currency = iif(currency = 'TND', 'EUR', 'TND')",
      ),
    ]) {
      test(what, () async {
        raw.execute(sql);
        final (:blocking, :rows) = await store.backup.read(changeAt(5));
        expect(rows, isNull);
        expect(blocking, isNotEmpty);
        // The settings tell it at once, not tomorrow.
        expect(await store.health.watchFound().first, isNotEmpty);
      });
    }
  });

  test('is made when only a rate is wrong', () async {
    raw.execute(
      'UPDATE "transaction" SET fx_status = \'estimated\', fx_rate = NULL '
      'WHERE deleted_at IS NULL AND original_currency IS NOT NULL',
    );
    expect(await store.health.check(), isNotEmpty);
    expect((await store.backup.read(changeAt(5))).rows, isNotNull);
  });

  test('rows can be read when the ledger does not hold together', () async {
    await store.settings.write(.lockPin, 'secret', now: now);
    final whole = await store.backup.livingRows();
    expect(whole.tables.keys, BackupRepository.carried);
    // What only this phone knows is in no file that anyone can read.
    expect(lines(whole, 'setting'), isNot(contains('lock.')));
    final [first, ...] = lines(whole, 'transaction').split('\n');
    await db.customStatement(
      'UPDATE "transaction" SET amount_minor = amount_minor + 1 WHERE id = ?',
      [(jsonDecode(first) as Map<String, Object?>)['id']],
    );
    expect((await store.backup.read(changeAt(6))).rows, isNull);
    expect((await store.backup.livingRows()).tables.keys, whole.tables.keys);
  });

  test('what was deleted is not in the rows to read', () async {
    final before = await store.backup.livingRows();
    final gone = [
      for (final line in lines(before, 'transaction').trim().split('\n'))
        '${(jsonDecode(line) as Map<String, Object?>)['id']}',
    ];
    for (final id in gone) {
      await db.customStatement(
        'UPDATE "transaction" SET deleted_at = 1 WHERE id = ?',
        [id],
      );
    }
    final after = await store.backup.livingRows();
    expect(lines(after, 'transaction'), isEmpty);
    // Its parts say of themselves that they are still there.
    expect(lines(before, 'transaction_split'), isNotEmpty);
    for (final table in [
      'transaction_split',
      'transaction_tag',
      'conversion',
    ]) {
      expect(lines(after, table), isEmpty, reason: table);
    }
    expect(lines(after, 'account'), lines(before, 'account'));
    // A backup has them: they can still be brought back.
    expect(lines(await out(), 'transaction'), isNotEmpty);
  });

  test('says what does not hold together in what was loaded', () async {
    final rows = await out();
    final other = await empty();
    final parts = lines(rows, 'transaction_split').split('\n');
    final found = await Store(other).backup
        .fill(having(rows, 'transaction_split', parts.first));
    expect(found, isNotEmpty);
  });

  group('is refused, and nothing is written, when', () {
    Future<void> fails(LedgerRows rows, Matcher matcher) async {
      final other = await empty();
      await expectLater(Store(other).backup.fill(rows), matcher);
      for (final table in BackupRepository.carried) {
        final held = await other.customSelect('SELECT 1 FROM "$table"').get();
        expect(held, isEmpty, reason: table);
      }
      // It is still good for the right file.
      await Store(other).backup.fill(await out());
    }

    test('a newer app wrote it', () async {
      final rows = await out();
      await fails((
        version: rows.version + 1,
        tables: rows.tables,
      ), refused(LoadProblem.newer));
    });

    test('its version never made a backup', () async {
      final rows = await out();
      await fails((
        version: BackupRepository.oldestVersion - 1,
        tables: rows.tables,
      ), refused(LoadProblem.damaged));
    });

    test('a table is missing, or one too many', () async {
      final rows = await out();
      await fails((
        version: rows.version,
        tables: {...rows.tables}..remove('tag'),
      ), refused(LoadProblem.damaged));
      await fails(having(rows, 'currency', ''), refused(LoadProblem.damaged));
      // The limits of the budgets are never lost without a word.
      await fails((
        version: rows.version,
        tables: at(6, rows).tables,
      ), refused(LoadProblem.damaged));
      await fails((
        version: 6,
        tables: rows.tables,
      ), refused(LoadProblem.damaged));
    });

    for (final (what, table, change) in [
      ('a line is cut', 'tag', (String all) => all.substring(0, 40)),
      ('a line is no object', 'tag', (String all) => '[1]\n$all'),
      (
        'a column has another name',
        'tag',
        (String all) => all.replaceAll('"name"', r'"name\") --"'),
      ),
      ('a column is missing', 'tag', (String all) => '{"id":"a"}\n'),
      (
        'there is a column too many',
        'tag',
        (String all) => all.replaceAll('}', ',"more":1}'),
      ),
      (
        'an amount is no whole number',
        'account',
        (String all) => all.replaceAll(
          RegExp('(?<="opening_balance_minor":)-?[0-9]+'),
          '1.5',
        ),
      ),
      (
        'an amount is a word',
        'account',
        (String all) => all.replaceAll(
          RegExp('(?<="opening_balance_minor":)-?[0-9]+'),
          '"much"',
        ),
      ),
      (
        'a value is a list',
        'tag',
        (String all) => all.replaceAll(RegExp('(?<="name":)"[^"]*"'), '[1]'),
      ),
      ('a row is there twice', 'tag', (String all) => '$all$all'),
      ('a row points to nothing', 'tag', (String all) => ''),
    ]) {
      test(what, () async {
        final rows = await out();
        final changed = change(lines(rows, table));
        expect(changed, isNot(lines(rows, table)));
        final where = what.contains('points') ? 'transaction_tag' : table;
        await fails(
          having(rows, table, changed),
          refused(LoadProblem.damaged, where),
        );
      });
    }

    test('there is a ledger already', () async {
      final rows = await out();
      final other = await empty();
      await Store(other).identity.createOwner(owner, changeAt(1));
      final before = await all(other);
      await expectLater(Store(other).backup.fill(rows), throwsStateError);
      expect(await all(other), before);
    });
  });

  test('comes back in the encrypted file of a phone, or is refused there '
      'as well', () async {
    final folder = newFolder();
    StoreDatabase phone(String name) {
      final db = StoreDatabase(
        openEncrypted(
          File('${folder.path}/$name'),
          keyOf(1),
          newestVersion: StoreDatabase.newestVersion,
          mayMigrate: true,
          mayCreate: true,
        ),
      );
      addTearDown(db.close);
      return db;
    }

    final rows = await out();
    final other = phone('good');
    await Store(other).backup.fill(rows);
    expect(await all(other), await all(db));
    final tags = lines(rows, 'tag');
    await expectLater(
      Store(phone('twice')).backup.fill(having(rows, 'tag', '$tags$tags')),
      refused(LoadProblem.damaged, 'tag'),
    );
    expect(filesHolding(folder, 'Maison'), isEmpty);
  });
}
