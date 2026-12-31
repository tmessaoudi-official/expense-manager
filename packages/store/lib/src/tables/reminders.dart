// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:engines/engines.dart' show PlannedState;
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/identity.dart';

/// "Remind me later", on anything that reminds.
@DataClassName('SnoozeRow')
class SnoozeTable extends SyncedTable {
  @override
  String get tableName => 'snooze';

  TextColumn get targetType => text().check(
    targetType.isIn(const [
      'occurrence', 'series', 'suggestion', 'rating', 'cash_count', //
      'last_day',
    ]),
  )();

  /// A date of a series is named by both: `<series>/2026-03-10`. So is the
  /// last day of money of an account.
  TextColumn get targetId => text()();
  TextColumn get untilOn =>
      text().check(isDay(untilOn)).map(const DayConverter())();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {targetType, targetId},
  ];
}

/// What this phone was given to show, and what became of it (`ENG-012`).
@DataClassName('ScheduledNotificationRow')
class ScheduledNotificationTable extends StrictTable {
  @override
  String get tableName => 'scheduled_notification';

  TextColumn get id => text().check(isIdentifier(id))();

  /// The number the phone knows it by.
  IntColumn get platformId => integer().unique()();
  TextColumn get notificationKind => text()();
  TextColumn get targetType => text().check(
    targetType.isIn(const [
      'series', 'budget_line', 'pocket', 'account', 'zakat', //
    ]),
  )();
  TextColumn get targetId => text()();
  TextColumn get aboutOn =>
      text().check(isDay(aboutOn)).map(const DayConverter())();
  TextColumn get step => text()();
  IntColumn get fireAt => integer().map(const InstantConverter())();
  TextColumn get state => text()
      .check(state.isIn(const ['scheduled', 'delivered', 'opened', 'missed']))
      .map(const EnumConverter(PlannedState.values))();
  IntColumn get checkedAt =>
      integer().map(const InstantConverter()).nullable()();
  IntColumn get acknowledgedAt =>
      integer().map(const InstantConverter()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {notificationKind, targetType, targetId, aboutOn, step},
  ];
}
