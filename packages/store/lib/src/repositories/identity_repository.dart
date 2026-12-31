import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/category_repository.dart';
import 'package:store/src/tables/identity.dart';

/// The person who uses the app.
final class Person {
  const new({
    required this.id,
    required this.householdId,
    required this.name,
    required this.locale,
    required this.homeCurrency,
    required this.reportingCurrency,
    required this.digits,
    required this.weekStart,
    required this.country,
  });

  final String id;
  final String householdId;
  final String name;
  final String locale;
  final Currency homeCurrency;
  final Currency reportingCurrency;
  final DigitsStyle digits;

  /// 1 for Monday to 7 for Sunday.
  final int weekStart;
  final String country;
}

final class IdentityRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// Null until the first run is finished.
  Stream<Person?> watchOwner() {
    final query = _db.select(_db.memberTable)
      ..where(
        (row) =>
            row.role.equalsValue(MemberRole.owner) & row.deletedAt.isNull(),
      );
    return query.watchSingleOrNull().map(
      (row) => row == null ? null : _of(row),
    );
  }

  /// Saves the owner, their household and the categories it starts with,
  /// together or not at all.
  Future<void> createOwner(Person person, Change change) =>
      _db.transaction(() async {
        final now = change.at;
        await _db
            .into(_db.householdTable)
            .insert(
              HouseholdRow(
                id: person.householdId,
                name: person.name,
                createdAt: now,
                updatedAt: now,
              ),
            );
        await _db
            .into(_db.memberTable)
            .insert(
              MemberRow(
                id: person.id,
                householdId: person.householdId,
                createdAt: now,
                updatedAt: now,
                displayName: person.name,
                role: MemberRole.owner,
                locale: person.locale,
                homeCurrency: person.homeCurrency.code,
                reportingCurrency: person.reportingCurrency.code,
                digitsStyle: person.digits,
                weekStart: person.weekStart,
                currentCountry: person.country,
              ),
            );
        await insertStartingCategories(
          _db,
          household: person.householdId,
          language: person.locale.split('-').first,
          change: change,
        );
      });

  /// Everything can be seen in [currency] from now on (`CUR-004`). No amount
  /// changes.
  Future<void> reportIn(Currency currency, Change change) => _ofOwner(
    MemberTableCompanion(
      reportingCurrency: Value(currency.code),
      updatedAt: Value(change.at),
    ),
  );

  /// Weeks are counted from [weekday] on, 1 for Monday (`SET-002`).
  Future<void> startWeeksOn(int weekday, Change change) => _ofOwner(
    MemberTableCompanion(
      weekStart: Value(weekday),
      updatedAt: Value(change.at),
    ),
  );

  Future<void> _ofOwner(MemberTableCompanion what) =>
      (_db.update(_db.memberTable)..where(
            (row) =>
                row.role.equalsValue(MemberRole.owner) & row.deletedAt.isNull(),
          ))
          .write(what);

  Person _of(MemberRow row) => Person(
    id: row.id,
    householdId: row.householdId,
    name: row.displayName,
    locale: row.locale,
    homeCurrency: Currency.of(row.homeCurrency),
    reportingCurrency: Currency.of(row.reportingCurrency),
    digits: row.digitsStyle,
    weekStart: row.weekStart,
    country: row.currentCountry,
  );
}
