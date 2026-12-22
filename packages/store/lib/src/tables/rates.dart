// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/tables/columns.dart';

/// Belongs to this phone: rates are neither shipped nor passed on.
@DataClassName('FxRateRow')
@TableIndex(
  name: 'fx_rate_published',
  columns: {#provider, #base, #quote, #publishedDate},
)
class FxRateTable extends StrictTable {
  @override
  String get tableName => 'fx_rate';

  TextColumn get id => text().check(isIdentifier(id))();
  TextColumn get rateDate =>
      text().check(isDay(rateDate)).map(const DayConverter())();
  TextColumn get publishedDate =>
      text().check(isDay(publishedDate)).map(const DayConverter())();
  TextColumn get base => text().check(isCurrencyCode(base))();
  TextColumn get quote => text().check(isCurrencyCode(quote))();
  TextColumn get rate => text()();
  TextColumn get publishedValue => text().nullable()();
  IntColumn get publishedUnit => integer()
      .check(publishedUnit.isIn(const [1, 10, 100, 1000])) // not money: a unit
      .nullable()();
  TextColumn get provider => text()
      .check(provider.isIn(const ['bct', 'ecb', 'blend', 'user']))
      .map(const EnumConverter(FxProvider.values))();
  TextColumn get rateKind => text()
      .check(
        rateKind.isIn(const [
          'reference_interbank', 'reference_cash', 'indicative', 'derived', //
          'user',
        ]),
      )
      .map(const EnumConverter(RateKind.values))();
  IntColumn get fetchedAt => integer().map(const InstantConverter())();
  BoolColumn get isCarriedForward => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {rateDate, base, quote, provider, rateKind},
  ];
}
