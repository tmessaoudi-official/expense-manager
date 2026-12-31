// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/identity.dart';
import 'package:store/src/tables/ledger.dart';
import 'package:store/src/tables/reference.dart';
import 'package:store/src/tables/series.dart';

@DataClassName('BudgetRow')
class BudgetTable extends SyncedTable {
  @override
  String get tableName => 'budget';

  /// Empty as long as there is one budget: no screen shows it.
  TextColumn get name => text()();
  TextColumn get mode => text()
      .check(mode.isIn(const ['limits', 'envelope']))
      .map(const EnumConverter(BudgetMode.values))();
  TextColumn get period => text()
      .check(period.isIn(const ['monthly', 'weekly', 'pay_cycle', 'custom']))
      .map(const EnumConverter(BudgetPeriod.values))();
  IntColumn get startDay => integer().check(startDay.isBetweenValues(1, 28))();
  TextColumn get scopeJurisdiction =>
      text().check(isCountryCode(scopeJurisdiction)).nullable()();

  /// How much of the quote one of the base is worth. The three go together.
  TextColumn get planningRate => text().nullable()();
  TextColumn get planningRateBase =>
      text().nullable().references(CurrencyTable, #code)();
  TextColumn get planningRateQuote =>
      text().nullable().references(CurrencyTable, #code)();
  BoolColumn get isActive => boolean()();

  /// The income whose days begin each period, with `pay_cycle` alone.
  TextColumn get incomeSeriesId =>
      text().nullable().references(SeriesTable, #id)();
}

/// Another kind of period from a day on, until a newer row. What the budget
/// itself says holds until the oldest one.
@DataClassName('BudgetCycleRow')
class BudgetCycleTable extends SyncedTable {
  @override
  String get tableName => 'budget_cycle';

  TextColumn get budgetId => text().references(BudgetTable, #id)();
  TextColumn get effectiveFrom =>
      text().check(isDay(effectiveFrom)).map(const DayConverter())();
  TextColumn get period => text()
      .check(period.isIn(const ['monthly', 'weekly', 'pay_cycle', 'custom']))
      .map(const EnumConverter(BudgetPeriod.values))();
  IntColumn get startDay => integer().check(startDay.isBetweenValues(1, 28))();

  /// What the limits said before it and after it, so that it can be taken back
  /// until it begins (see `limits_kept.dart`).
  TextColumn get limits => text()();

  /// The income whose days begin each period, with `pay_cycle` alone.
  TextColumn get incomeSeriesId =>
      text().nullable().references(SeriesTable, #id)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {budgetId, effectiveFrom},
  ];
}

/// A limit from a period on, until a newer row of the same line.
@DataClassName('BudgetLineRow')
class BudgetLineTable extends SyncedTable {
  @override
  String get tableName => 'budget_line';

  TextColumn get budgetId => text().references(BudgetTable, #id)();
  TextColumn get categoryId => text().references(CategoryTable, #id)();
  TextColumn get currency => text().references(CurrencyTable, #code)();
  TextColumn get span => text()
      .check(span.isIn(const ['period', 'year']))
      .map(const EnumConverter(LimitSpan.values))();
  TextColumn get effectiveFrom =>
      text().check(isDay(effectiveFrom)).map(const DayConverter())();

  /// Null when the line has no limit from that day on.
  IntColumn get limitMinor =>
      integer().check(limitMinor.isBiggerThanValue(0)).nullable()();
  TextColumn get countBasis => text()
      .check(countBasis.isIn(const ['account_amount', 'original_amount']))
      .map(const EnumConverter(CountBasis.values))();
  TextColumn get rolloverPolicy => text()
      .check(rolloverPolicy.isIn(const ['none', 'carry_surplus', 'carry_both']))
      .map(const EnumConverter(CarryOver.values))();
  TextColumn get origin => text()
      .check(origin.isIn(const ['user', 'proposed']))
      .map(const EnumConverter(LimitOrigin.values))();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {budgetId, categoryId, currency, span, effectiveFrom},
  ];
}
