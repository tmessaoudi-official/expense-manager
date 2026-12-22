import 'package:drift/drift.dart';
import 'package:engines/engines.dart';

/// Every table refuses a value of the wrong kind, a fraction in an amount above
/// all (docs/spec/02-data-model.md §1.1).
abstract class StrictTable extends Table {
  @override
  bool get isStrict => true;
}

/// A calendar day as `2026-12-22`.
final class DayConverter extends TypeConverter<Day, String> {
  const new();

  @override
  Day fromSql(String fromDb) => Day.parse(fromDb);

  @override
  String toSql(Day value) => '$value';
}

/// An instant in milliseconds since 1970, always read back in UTC.
final class InstantConverter extends TypeConverter<DateTime, int> {
  const new();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}

/// `DigitsStyle.arabicIndic` is stored as `arabic_indic`.
final class EnumConverter<T extends Enum> extends TypeConverter<T, String> {
  const new(this._values);

  final List<T> _values;

  @override
  T fromSql(String fromDb) =>
      _values.firstWhere((value) => toSql(value) == fromDb);

  @override
  String toSql(T value) => value.name.replaceAllMapped(
    RegExp('[A-Z]'),
    (match) => '_${match[0]!.toLowerCase()}',
  );
}

Expression<bool> isCurrencyCode(Expression<String> column) =>
    column.length.equals(3);

Expression<bool> isCountryCode(Expression<String> column) =>
    column.length.equals(2);

Expression<bool> isDay(Expression<String> column) => column.like('____-__-__');

Expression<bool> isIdentifier(Expression<String> column) =>
    column.length.equals(36) & column.equalsExp(column.lower());
