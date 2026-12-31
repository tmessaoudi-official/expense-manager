// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:engines/engines.dart' show SuggestionState;
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/identity.dart';
import 'package:store/src/tables/reference.dart';

/// Something the app proposed, once it was shown, with what the user answered
/// (`ENG-018`). What could be proposed is worked out from the ledger.
@DataClassName('SuggestionRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX suggestion_open '
  'ON suggestion (household_id, suggestion_type, target_id) '
  "WHERE deleted_at IS NULL AND state IN ('shown', 'snoozed')",
)
class SuggestionTable extends SyncedTable {
  @override
  String get tableName => 'suggestion';

  /// `SUG-001`.
  TextColumn get suggestionType => text()();

  /// A series, a payment, or a date of a series: `<series>@2026-03-10`.
  TextColumn get targetId => text()();

  /// The two go together: what it was thought to change in a year.
  TextColumn get currency =>
      text().nullable().references(CurrencyTable, #code)();
  IntColumn get estimatedImpactMinor => integer().nullable()();
  TextColumn get shownOn =>
      text().check(isDay(shownOn)).map(const DayConverter())();
  BoolColumn get wasUrgent => boolean()();
  TextColumn get state => text()
      .check(
        state.isIn(const [
          'shown', 'snoozed', 'accepted', 'dismissed', 'expired', //
        ]),
      )
      .map(const EnumConverter(SuggestionState.values))();
  TextColumn get decidedOn =>
      text().check(isDay(decidedOn)).map(const DayConverter()).nullable()();

  /// When the user answered. Null for one that held no more by itself.
  IntColumn get decidedAt =>
      integer().map(const InstantConverter()).nullable()();

  /// The day a snoozed one comes back.
  TextColumn get untilOn =>
      text().check(isDay(untilOn)).map(const DayConverter()).nullable()();

  /// The user asked for this kind again since: it no longer counts against it.
  BoolColumn get isForgiven => boolean()();
}
