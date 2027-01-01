// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/identity.dart';
import 'package:store/src/tables/ledger.dart';

/// [statement] is the movements of one account, from a bank. [migration] is
/// many accounts in one file, from another app.
enum ImportKind { statement, migration }

enum ImportFormat { csv, xlsx }

/// How a file says which way the money went.
enum SignConvention { signed, debitCreditColumns, inverted, directionColumn }

@DataClassName('ImportProfileRow')
class ImportProfileTable extends SyncedTable {
  @override
  String get tableName => 'import_profile';

  TextColumn get name => text()();
  TextColumn get kind => text()
      .check(kind.isIn(const ['statement', 'migration']))
      .map(const EnumConverter(ImportKind.values))();
  TextColumn get presetKey => text().nullable()();
  TextColumn get accountId => text().nullable().references(AccountTable, #id)();
  TextColumn get format => text()
      .check(format.isIn(const ['csv', 'xlsx']))
      .map(const EnumConverter(ImportFormat.values))();
  TextColumn get encoding => text().nullable()();
  TextColumn get delimiter => text().nullable()();
  TextColumn get decimalSep => text().nullable()();
  TextColumn get dateFormat => text().nullable()();
  IntColumn get skipRows => integer()();
  TextColumn get signConvention => text()
      .check(
        signConvention.isIn(const [
          'signed', 'debit_credit_columns', 'inverted', 'direction_column', //
        ]),
      )
      .map(const EnumConverter(SignConvention.values))();
  TextColumn get columnMap => text()();
  TextColumn get typeValues => text().nullable()();
}

@DataClassName('ImportBatchRow')
class ImportBatchTable extends SyncedTable {
  @override
  String get tableName => 'import_batch';

  TextColumn get profileId =>
      text().nullable().references(ImportProfileTable, #id)();
  TextColumn get kind => text()
      .check(kind.isIn(const ['statement', 'migration']))
      .map(const EnumConverter(ImportKind.values))();
  TextColumn get accountId => text().nullable().references(AccountTable, #id)();
  TextColumn get fileName => text()();
  TextColumn get fileSha256 => text()();
  IntColumn get importedAt => integer().map(const InstantConverter())();
  TextColumn get periodStart =>
      text().check(isDay(periodStart)).map(const DayConverter()).nullable()();
  TextColumn get periodEnd =>
      text().check(isDay(periodEnd)).map(const DayConverter()).nullable()();
  IntColumn get rowCount => integer()();
  IntColumn get createdCount => integer()();
  IntColumn get duplicateCount => integer()();
  IntColumn get matchedCount => integer()();
  IntColumn get leftOutCount => integer()();
  IntColumn get createdAccountCount => integer()();
  IntColumn get createdCategoryCount => integer()();

  /// Null when the file held no money, and for a `migration`.
  IntColumn get coverageBp => integer().nullable()();
}

/// What an import changed in a transaction that was there, so that its undo
/// can put it back. Or what was put aside when two of them became one transfer.
@DataClassName('ImportMergeRow')
@TableIndex(name: 'import_merge_batch', columns: {#batchId})
@TableIndex(name: 'import_merge_transaction', columns: {#transactionId})
@TableIndex.sql(
  'CREATE INDEX import_merge_previous '
  'ON import_merge (previous_id) '
  'WHERE previous_id IS NOT NULL',
)
class ImportMergeTable extends SyncedTable {
  @override
  String get tableName => 'import_merge';

  /// Null when the user made the transfer, of two that were there.
  TextColumn get batchId =>
      text().nullable().references(ImportBatchTable, #id)();
  TextColumn get transactionId => text().references(TransactionTable, #id)();

  /// The merge that had completed the same transaction before this one.
  TextColumn get previousId =>
      text().nullable().references(ImportMergeTable, #id)();
  TextColumn get former => text()();
  TextColumn get written => text()();
}

/// What an import from another app created or changed in a row of any table,
/// so that its undo can put it back (`ENG-043` rule 16).
@DataClassName('ImportTouchedRow')
@TableIndex(
  name: 'import_touched_batch',
  columns: {#batchId, #touchedTable, #rowId},
)
class ImportTouchedTable extends SyncedTable {
  @override
  String get tableName => 'import_touched';

  TextColumn get batchId => text().references(ImportBatchTable, #id)();

  /// The name of the table, and the row in it. No link: a row may be of any.
  TextColumn get touchedTable => text()();
  TextColumn get rowId => text()();

  /// What the row is in the file of the other app, by its identifier there:
  /// null for one that the file does not hold.
  TextColumn get formerRef => text().nullable()();

  /// The columns that were changed, as they were, in JSON. Null for a row that
  /// the import created.
  TextColumn get former => text().nullable()();
}
