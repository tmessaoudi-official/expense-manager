import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';

/// Brings the shipped tables to what this version of the app holds. A new app
/// can bring a new list without any new table, so this runs at every opening. A
/// currency that left the list stays: an account may still use it.
Future<void> refreshReferenceRows(StoreDatabase db) async {
  final currencies = await db.select(db.currencyTable).get();
  await _refresh(db, db.currencyTable, currencies, _currencies());
  final formats = await db.select(db.currencyFormatTable).get();
  await _refresh(db, db.currencyFormatTable, formats, _formats());
  final packs = await db.select(db.rulePackTable).get();
  await _refresh(db, db.rulePackTable, packs, _packs());
}

Future<void> _refresh<T extends Table, R extends Insertable<R>>(
  StoreDatabase db,
  TableInfo<T, R> table,
  List<R> stored,
  Iterable<R> shipped,
) async {
  final known = stored.toSet();
  final changed = shipped.where((row) => !known.contains(row)).toList();
  if (changed.isEmpty) return;
  await db.batch((batch) => batch.insertAllOnConflictUpdate(table, changed));
}

Iterable<CurrencyRow> _currencies() => Currency.all.map(
  (currency) => CurrencyRow(
    code: currency.code,
    numericCode: currency.numericCode,
    storageExponent: currency.storageExponent,
    displayDigits: currency.displayDigits,
    cashDigits: currency.cashDigits,
    cashRounding: currency.cashStep,
    defaultSymbol: currency.defaultSymbol,
    nameEn: currency.nameEn,
    nameFr: currency.nameFr,
    nameAr: currency.nameAr,
    isAccountable: currency.isAccountable,
    isoListVersion: Currency.isoListVersion,
    cldrVersion: Currency.cldrVersion,
  ),
);

Iterable<RulePackRow> _packs() => shippedRulePacks.map(
  (pack) => RulePackRow(
    country: pack.country,
    version: pack.version,
    validFrom: pack.validFrom,
    isEnabled: pack.isEnabled,
  ),
);

Iterable<CurrencyFormatRow> _formats() => [
  for (final locale in supportedLocales)
    for (final currency in Currency.all) _format(locale, currency),
];

CurrencyFormatRow _format(String locale, Currency currency) {
  final format = CurrencyFormat.of(locale, currency);
  return CurrencyFormatRow(
    locale: locale,
    currency: currency.code,
    symbol: format.symbol,
    symbolPosition: format.symbolPosition,
    pattern: format.pattern,
    decimalSep: format.decimalSeparator,
    groupSep: format.groupSeparator,
    bidiMarks: format.bidiMarks,
  );
}
