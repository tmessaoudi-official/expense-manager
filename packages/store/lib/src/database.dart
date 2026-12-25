import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/reference_rows.dart';
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/device.dart';
import 'package:store/src/tables/identity.dart';
import 'package:store/src/tables/ledger.dart';
import 'package:store/src/tables/rates.dart';
import 'package:store/src/tables/reference.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    CurrencyTable,
    CurrencyFormatTable,
    ParameterValueTable,
    RulePackTable,
    HouseholdTable,
    MemberTable,
    SettingTable,
    PocketSettingTable,
    AccountTable,
    CategoryTable,
    PayeeTable,
    PayeeAliasTable,
    TransactionTable,
    TransactionSplitTable,
    TagTable,
    TransactionTagTable,
    ConversionTable,
    CashCountTable,
    FxRateTable,
  ],
)
class StoreDatabase extends _$StoreDatabase {
  new(super.e);

  /// The same number, for whoever needs it before a database is open.
  static const newestVersion = 2;

  /// Raised with every change of a table; `tool/check_store.dart` holds that.
  @override
  int get schemaVersion => 2;

  /// What brings version `n` to version `n + 1`, by `n`.
  ///
  /// The statements are written out: a step goes on making what its version
  /// had, whatever the tables become later.
  Map<int, Future<void> Function(Migrator)> get steps => {
    1: (_) => customStatement(
      'CREATE TABLE "cash_count" ( '
      '"household_id" TEXT NOT NULL REFERENCES household (id), '
      '"id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), '
      '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, '
      '"deleted_at" INTEGER NULL, '
      '"account_id" TEXT NOT NULL REFERENCES account (id), '
      '"counted_on" TEXT NOT NULL '
      "CHECK(\"counted_on\" LIKE '____-__-__'), "
      '"counted_minor" INTEGER NOT NULL, "expected_minor" INTEGER NOT NULL, '
      '"adjustment_transaction_id" TEXT NULL REFERENCES "transaction" (id), '
      'PRIMARY KEY ("id")) STRICT',
    ),
  };

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => _inOneGo(schemaVersion, migrator.createAll),
    onUpgrade: (migrator, from, to) async {
      for (var version = from; version < to; version++) {
        final step = steps[version];
        if (step == null) throw StateError('No migration from $version');
        await _inOneGo(version + 1, () => step(migrator));
      }
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await refreshReferenceRows(this);
    },
  );

  /// The change and its version number are saved together or not at all, so an
  /// app killed in the middle starts again from a whole database.
  Future<void> _inOneGo(int version, Future<void> Function() change) =>
      transaction(() async {
        // Another opener may have done it while this one waited for its turn.
        final found = await customSelect('PRAGMA user_version').getSingle();
        if (found.read<int>('user_version') >= version) return;
        await change();
        final broken = await customSelect('PRAGMA foreign_key_check').get();
        if (broken.isNotEmpty) {
          throw StateError('A migration broke ${broken.length} link(s)');
        }
        await customStatement('PRAGMA user_version = $version');
      });
}
