import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/src/reference_rows.dart';
import 'package:store/src/repositories/identity_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:test/test.dart';

import 'ledger.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late StoreDatabase db;
  setUp(() {
    db = StoreDatabase(NativeDatabase.memory());
    addTearDown(db.close);
  });

  Future<List<Object?>> column(String sql) async => [
    for (final row in await db.customSelect(sql).get()) row.data.values.first,
  ];

  test('a link to a table that grows is followed through an index', () async {
    // For each row that goes, SQLite looks for those that name it. Without an
    // index it reads them all: a restore would take minutes.
    const growing = {'transaction', 'import_merge', 'attachment', 'receipt'};
    // A few counts of cash, however long the ledger.
    const few = {
      'cash_count.adjustment_transaction_id',
      // What the user said by hand of a date.
      'occurrence.matched_transaction_id',
      'series_refusal.transaction_id',
      'declined_transfer.outgoing_id',
      'declined_transfer.incoming_id',
      // One a year.
      'zakat_record.paid_transaction_id',
    };
    final followed = <String, List<Object?>>{};
    for (final table in db.allTables) {
      final name = table.actualTableName;
      for (final link
          in await db.customSelect('PRAGMA foreign_key_list("$name")').get()) {
        final from = link.read<String>('from');
        if (!growing.contains(link.read<String>('table'))) continue;
        if (few.contains('$name.$from')) continue;
        final plan = await db
            .customSelect(
              'EXPLAIN QUERY PLAN SELECT 1 FROM "$name" WHERE "$from" = ?',
              variables: [const Variable('one')],
            )
            .get();
        followed['$name.$from'] = [
          for (final step in plan) step.read<String>('detail'),
        ];
      }
    }
    expect(followed, hasLength(14));
    expect(
      followed.values,
      everyElement(everyElement(startsWith('SEARCH'))),
      reason: '$followed',
    );
  });

  group('the shipped currencies', () {
    test('are all there, with the decimals of the standard', () async {
      expect(await column('SELECT count(*) FROM currency'), [
        Currency.all.length,
      ]);
      expect(
        await column(
          "SELECT storage_exponent FROM currency WHERE code IN ('JPY', 'TND') "
          'ORDER BY code',
        ),
        [0, 3],
      );
      expect(
        await column('SELECT count(*) FROM currency WHERE is_accountable = 0'),
        [13],
      );
      expect(
        await column(
          'SELECT symbol FROM currency_format '
          "WHERE locale = 'fr-TN' AND currency = 'TND'",
        ),
        ['DT'],
      );
      expect(await column('SELECT count(*) FROM currency_format'), [
        Currency.all.length * supportedLocales.length,
      ]);
    });

    test('are corrected in a ledger made by an older app', () async {
      await db.customStatement(
        "UPDATE currency SET name_fr = 'x', iso_list_version = 'old' "
        "WHERE code = 'TND'",
      );
      await db.customStatement(
        "DELETE FROM currency_format WHERE locale = 'fr-TN'",
      );
      await db.customStatement(
        'INSERT INTO currency SELECT '
        "'XAA', '000', 2, 2, 2, 0, 'XAA', 'Gone', 'Partie', 'Gone', 1, "
        "'old', 'old'",
      );
      await refreshReferenceRows(db);
      expect(await column("SELECT name_fr FROM currency WHERE code = 'TND'"), [
        'dinar tunisien',
      ]);
      expect(await column('SELECT count(*) FROM currency_format'), [
        Currency.all.length * supportedLocales.length,
      ]);
      // An account may still use a currency that left the list.
      expect(await column("SELECT name_en FROM currency WHERE code = 'XAA'"), [
        'Gone',
      ]);
    });
  });

  test('the rule packs are there: France on, Tunisia empty and off', () async {
    final packs = await db.select(db.rulePackTable).get();
    expect(
      {for (final pack in packs) pack.country: pack.isEnabled},
      {'FR': true, 'TN': false},
    );
    expect(await column('SELECT count(*) FROM parameter_value'), [0]);
    await db.customStatement('UPDATE rule_pack SET is_enabled = 1');
    await refreshReferenceRows(db);
    expect(
      await column("SELECT is_enabled FROM rule_pack WHERE country = 'TN'"),
      [0],
    );
  });

  group('the tables refuse', () {
    Future<void> refused(String sql) async {
      await expectLater(
        db.customStatement(sql),
        throwsA(isA<SqliteException>()),
        reason: sql,
      );
    }

    test('a fraction where an integer belongs', () async {
      await refused("INSERT INTO setting VALUES ('a', 'b', 1.5)");
      await refused(
        "INSERT INTO rule_pack VALUES ('FR', 'x', '2026-01-01', NULL, 1)",
      );
    });

    test('a value outside its list, a wrong code, a wrong date', () async {
      await refused(
        "INSERT INTO rule_pack VALUES ('FR', 1, '2026-01-01', NULL, 2)",
      );
      await refused(
        "INSERT INTO rule_pack VALUES ('FRA', 1, '2026-01-01', NULL, 1)",
      );
      await refused(
        "INSERT INTO rule_pack VALUES ('FR', 1, '1 janvier', NULL, 1)",
      );
      await refused(
        "UPDATE currency SET storage_exponent = 1 WHERE code = 'EUR'",
      );
      await refused("INSERT INTO household VALUES ('1', 0, 0, NULL, 'a')");
    });

    test('a member without a household or with an unknown currency', () async {
      await expectLater(
        db
            .into(db.memberTable)
            .insert(
              MemberTableCompanion.insert(
                id: owner.id,
                householdId: owner.householdId,
                createdAt: now,
                updatedAt: now,
                displayName: '',
                role: .owner,
                locale: '',
                homeCurrency: 'TND',
                reportingCurrency: 'TND',
                digitsStyle: DigitsStyle.latin,
                weekStart: 1,
                currentCountry: 'TN',
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  test('the owner is saved with their household, or not at all', () async {
    final identity = IdentityRepository(db);
    final wrong = Person(
      id: owner.id,
      householdId: owner.householdId,
      name: owner.name,
      locale: owner.locale,
      homeCurrency: owner.homeCurrency,
      reportingCurrency: owner.reportingCurrency,
      digits: owner.digits,
      weekStart: 8,
      country: owner.country,
    );
    await expectLater(
      identity.createOwner(wrong, changeAt(0)),
      throwsA(isA<SqliteException>()),
    );
    expect(await column('SELECT count(*) FROM household'), [0]);
    await identity.createOwner(owner, changeAt(0));
    expect(await column('SELECT count(*) FROM household'), [1]);
    expect(await column('SELECT created_at FROM member'), [
      now.millisecondsSinceEpoch,
    ]);
  });

  test('a preference is replaced, and watchers hear of it', () async {
    final settings = SettingRepository(db);
    final seen = expectLater(
      settings.watchAll(),
      emitsInOrder([
        isEmpty,
        {SettingKey.language: 'dark'},
        {SettingKey.language: 'light'},
      ]),
    );
    await pumpEventQueue();
    await settings.write(SettingKey.language, 'dark', now: now);
    await pumpEventQueue();
    await settings.write(SettingKey.language, 'light', now: now);
    await seen;
    expect(await settings.read(SettingKey.language), 'light');
    expect(await settings.read(SettingKey.draft), isNull);
  });
}
