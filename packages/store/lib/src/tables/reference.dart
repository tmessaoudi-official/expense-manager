// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/tables/columns.dart';

@DataClassName('CurrencyRow')
class CurrencyTable extends StrictTable {
  @override
  String get tableName => 'currency';

  TextColumn get code => text().check(isCurrencyCode(code))();
  TextColumn get numericCode => text().check(isCurrencyCode(numericCode))();
  IntColumn get storageExponent =>
      integer().check(storageExponent.isIn(const [0, 2, 3, 4]))();
  IntColumn get displayDigits => integer()();
  IntColumn get cashDigits => integer()();
  IntColumn get cashRounding => integer()();
  TextColumn get defaultSymbol => text()();
  TextColumn get nameEn => text()();
  TextColumn get nameFr => text()();
  TextColumn get nameAr => text()();
  BoolColumn get isAccountable => boolean()();
  TextColumn get isoListVersion => text()();
  TextColumn get cldrVersion => text()();

  @override
  Set<Column<Object>> get primaryKey => {code};
}

@DataClassName('CurrencyFormatRow')
class CurrencyFormatTable extends StrictTable {
  @override
  String get tableName => 'currency_format';

  TextColumn get locale => text()();
  TextColumn get currency => text().references(CurrencyTable, #code)();
  TextColumn get symbol => text()();
  TextColumn get symbolPosition => text()
      .check(symbolPosition.isIn(const ['before', 'after']))
      .map(const EnumConverter(SymbolPosition.values))();
  TextColumn get pattern => text()();
  TextColumn get decimalSep => text()();
  TextColumn get groupSep => text()();
  TextColumn get bidiMarks => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {locale, currency};
}

@DataClassName('ParameterValueRow')
class ParameterValueTable extends StrictTable {
  @override
  String get tableName => 'parameter_value';

  TextColumn get key => text()();
  TextColumn get country => text().check(isCountryCode(country))();
  TextColumn get validFrom =>
      text().check(isDay(validFrom)).map(const DayConverter())();
  TextColumn get validTo =>
      text().check(isDay(validTo)).map(const DayConverter()).nullable()();
  TextColumn get value => text()();
  TextColumn get unit => text()();
  TextColumn get sourceUrl => text()();
  TextColumn get sourceDate =>
      text().check(isDay(sourceDate)).map(const DayConverter()).nullable()();
  TextColumn get lastChecked =>
      text().check(isDay(lastChecked)).map(const DayConverter())();

  @override
  Set<Column<Object>> get primaryKey => {key, validFrom};
}

@DataClassName('RulePackRow')
class RulePackTable extends StrictTable {
  @override
  String get tableName => 'rule_pack';

  TextColumn get country => text().check(isCountryCode(country))();
  IntColumn get version => integer()();
  TextColumn get validFrom =>
      text().check(isDay(validFrom)).map(const DayConverter())();
  TextColumn get sourceUrl => text().nullable()();
  BoolColumn get isEnabled => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {country, version};
}
