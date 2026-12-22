// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/reference.dart';

/// The columns every synced table carries (docs/spec/02-data-model.md §1.2),
/// `household_id` aside.
abstract class SyncedRoot extends StrictTable {
  TextColumn get id => text().check(isIdentifier(id))();
  IntColumn get createdAt => integer().map(const InstantConverter())();
  IntColumn get updatedAt => integer().map(const InstantConverter())();
  IntColumn get deletedAt =>
      integer().map(const InstantConverter()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

abstract class SyncedTable extends SyncedRoot {
  TextColumn get householdId => text().references(HouseholdTable, #id)();
}

@DataClassName('HouseholdRow')
class HouseholdTable extends SyncedRoot {
  @override
  String get tableName => 'household';

  TextColumn get name => text()();
}

enum MemberRole { owner, member, viewer }

@DataClassName('MemberRow')
class MemberTable extends SyncedTable {
  @override
  String get tableName => 'member';

  TextColumn get displayName => text()();
  TextColumn get role => text()
      .check(role.isIn(const ['owner', 'member', 'viewer']))
      .map(const EnumConverter(MemberRole.values))();
  TextColumn get locale => text()();
  TextColumn get homeCurrency => text().references(CurrencyTable, #code)();
  TextColumn get reportingCurrency => text().references(CurrencyTable, #code)();
  TextColumn get digitsStyle => text()
      .check(digitsStyle.isIn(const ['latin', 'arabic_indic']))
      .map(const EnumConverter(DigitsStyle.values))();
  IntColumn get weekStart => integer().check(weekStart.isBetweenValues(1, 7))();
  TextColumn get currentCountry =>
      text().check(isCountryCode(currentCountry))();
}
