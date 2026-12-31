// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/identity.dart';
import 'package:store/src/tables/ledger.dart';
import 'package:store/src/tables/reference.dart';

/// The nisab, as the user typed it for a country and a time (`ENG-032`).
@DataClassName('ZakatThresholdRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX zakat_threshold_from '
  'ON zakat_threshold (country, valid_from) WHERE deleted_at IS NULL',
)
class ZakatThresholdTable extends SyncedTable {
  @override
  String get tableName => 'zakat_threshold';

  TextColumn get country =>
      text().check(country.isIn(const ['FR', 'TN']))(); // the country's name
  TextColumn get currency => text().references(CurrencyTable, #code)();
  IntColumn get amountMinor =>
      integer().check(amountMinor.isBiggerThanValue(0))();

  /// The first day it applies, until a later one of the same country.
  TextColumn get validFrom =>
      text().check(isDay(validFrom)).map(const DayConverter())();

  /// Where the figure comes from, in the words of the user.
  TextColumn get note => text().nullable()();
}

enum ZakatItemKind {
  /// Gold, cash kept elsewhere, money lent. It adds to the total.
  owned,

  /// A debt that is due. It lowers it.
  owed,
}

/// What counts for zakat and is in no account.
@DataClassName('ZakatItemRow')
class ZakatItemTable extends SyncedTable {
  @override
  String get tableName => 'zakat_item';

  TextColumn get label => text()();
  TextColumn get kind => text()
      .check(kind.isIn(const ['owned', 'owed']))
      .map(const EnumConverter(ZakatItemKind.values))();
  TextColumn get currency => text().references(CurrencyTable, #code)();
  IntColumn get amountMinor =>
      integer().check(amountMinor.isBiggerThanValue(0))();

  /// The first day it counts, and the last one.
  TextColumn get heldFrom =>
      text().check(isDay(heldFrom)).map(const DayConverter())();
  TextColumn get heldUntil =>
      text().check(isDay(heldUntil)).map(const DayConverter()).nullable()();
}

/// What was due on one day, kept by the user. It is never worked out again.
@DataClassName('ZakatRecordRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX zakat_record_due '
  'ON zakat_record (due_on, currency) WHERE deleted_at IS NULL',
)
class ZakatRecordTable extends SyncedTable {
  @override
  String get tableName => 'zakat_record';

  TextColumn get startedOn =>
      text().check(isDay(startedOn)).map(const DayConverter())();
  TextColumn get dueOn =>
      text().check(isDay(dueOn)).map(const DayConverter())();

  /// That of the threshold.
  TextColumn get currency => text().references(CurrencyTable, #code)();
  IntColumn get thresholdMinor => integer()();
  IntColumn get totalMinor => integer()();
  IntColumn get dueMinor => integer()();

  /// What the amounts in another currency were converted at, a line for each:
  /// its code, what one unit was worth, the day of that rate. Null: none was.
  TextColumn get rates => text().nullable()();

  /// The entry that paid it.
  TextColumn get paidTransactionId =>
      text().nullable().references(TransactionTable, #id)();
}
