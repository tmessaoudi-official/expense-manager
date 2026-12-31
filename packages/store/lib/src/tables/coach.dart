// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:engines/engines.dart' show Judgement, SuggestionState, UseLevel;
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/identity.dart';
import 'package:store/src/tables/reference.dart';

enum RatingTarget { transaction, series }

/// What the user said of a purchase, or of how much a subscription was used in
/// a month (`ENG-036`). A row that says nothing: they passed. What could be
/// asked is worked out from the ledger.
@DataClassName('RatingRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX rating_period '
  'ON rating (target_type, target_id, period_start) '
  'WHERE deleted_at IS NULL',
)
@TableIndex.sql(
  'CREATE UNIQUE INDEX rating_purchase ON rating (target_id) '
  "WHERE deleted_at IS NULL AND target_type = 'transaction'",
)
class RatingTable extends SyncedTable {
  @override
  String get tableName => 'rating';

  TextColumn get targetType => text()
      .check(targetType.isIn(const ['transaction', 'series']))
      .map(const EnumConverter(RatingTarget.values))();
  TextColumn get targetId => text()();

  /// The first day of the month that is told about. Only for a series.
  TextColumn get periodStart =>
      text().check(isDay(periodStart)).map(const DayConverter()).nullable()();
  TextColumn get value => text()
      .check(value.isIn(const ['worth_it', 'okay', 'regret']))
      .map(const EnumConverter(Judgement.values))
      .nullable()();
  TextColumn get useLevel => text()
      .check(useLevel.isIn(const ['often', 'sometimes', 'never']))
      .map(const EnumConverter(UseLevel.values))
      .nullable()();
  IntColumn get useCount =>
      integer().check(useCount.isBiggerOrEqualValue(0)).nullable()();

  /// The day the question was due.
  TextColumn get promptOn =>
      text().check(isDay(promptOn)).map(const DayConverter())();
  IntColumn get ratedAt => integer().map(const InstantConverter())();
}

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
