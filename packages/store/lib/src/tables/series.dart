// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/identity.dart';
import 'package:store/src/tables/ledger.dart';
import 'package:store/src/tables/reference.dart';

enum SeriesKind { bill, subscription, income, transfer }

/// What the user said of one date, or `settled`: what had settled it by itself
/// when other terms came.
enum OccurrenceDecision { skipped, matched, settled }

/// A bill, a subscription, a regular income or a regular transfer. What is
/// expected of it is in its terms.
@DataClassName('SeriesRow')
class SeriesTable extends SyncedTable {
  @override
  String get tableName => 'series';

  TextColumn get kind => text()
      .check(kind.isIn(const ['bill', 'subscription', 'income', 'transfer']))
      .map(const EnumConverter(SeriesKind.values))();

  /// Null for the name of the payee, or of the account it goes to.
  TextColumn get name => text().nullable()();
  TextColumn get categoryId =>
      text().nullable().references(CategoryTable, #id)();
  BoolColumn get isAutopay => boolean()();
  IntColumn get noticePeriodDays =>
      integer().check(noticePeriodDays.isBiggerOrEqualValue(0)).nullable()();
  TextColumn get commitmentEndsOn => text()
      .check(isDay(commitmentEndsOn))
      .map(const DayConverter())
      .nullable()();
  TextColumn get plannedEndOn =>
      text().check(isDay(plannedEndOn)).map(const DayConverter()).nullable()();
  TextColumn get endedOn =>
      text().check(isDay(endedOn)).map(const DayConverter()).nullable()();

  /// Whether its dates are announced, and how long before when the user pays by
  /// hand. The defaults are for the ledgers that had neither.
  BoolColumn get isReminderOn => boolean().withDefault(const Constant(true))();
  IntColumn get reminderLeadDays => integer()
      .check(reminderLeadDays.isBiggerOrEqualValue(0))
      .withDefault(const Constant(3))();

  /// Whether the user counts on an income. The default is for the ledgers that
  /// did not ask.
  BoolColumn get isIncomeGuaranteed =>
      boolean().withDefault(const Constant(true))();

  /// Whether the balance counts the usual amount from its day on, until the
  /// user tells the real one (`ENG-035`).
  BoolColumn get isEstimateCounted =>
      boolean().withDefault(const Constant(true))();

  /// Whether the app asks once a month how much a subscription is used
  /// (`WTH-002`).
  BoolColumn get isUseAsked => boolean().withDefault(const Constant(true))();

  /// No amount is asked for before this day. Null when it is not known: then
  /// none is.
  TextColumn get askedFrom =>
      text().check(isDay(askedFrom)).map(const DayConverter()).nullable()();
}

/// The terms of a series from a day on, until a newer row.
@DataClassName('SeriesTermsRow')
class SeriesTermsTable extends SyncedTable {
  @override
  String get tableName => 'series_terms';

  TextColumn get seriesId => text().references(SeriesTable, #id)();
  TextColumn get effectiveFrom =>
      text().check(isDay(effectiveFrom)).map(const DayConverter())();
  TextColumn get anchorDate =>
      text().check(isDay(anchorDate)).map(const DayConverter())();
  TextColumn get rrule => text()();
  TextColumn get accountId => text().references(AccountTable, #id)();
  TextColumn get toAccountId =>
      text().nullable().references(AccountTable, #id)();
  TextColumn get payeeId => text().nullable().references(PayeeTable, #id)();
  TextColumn get chargeCurrency => text().references(CurrencyTable, #code)();
  BoolColumn get isChargeCurrencyUnknown => boolean()();
  IntColumn get amountMinor =>
      integer().check(amountMinor.isBiggerThanValue(0))();
  BoolColumn get isAmountVariable => boolean()();
  IntColumn get amountToleranceBp =>
      integer().check(amountToleranceBp.isBiggerOrEqualValue(0))();

  /// The two go together: until when, and at which price.
  TextColumn get trialEndsOn =>
      text().check(isDay(trialEndsOn)).map(const DayConverter()).nullable()();
  IntColumn get trialAmountMinor =>
      integer().check(trialAmountMinor.isBiggerOrEqualValue(0)).nullable()();

  /// The least that an income can be, or the most of a bill. Only of an amount
  /// that varies.
  IntColumn get carefulMinor =>
      integer().check(carefulMinor.isBiggerThanValue(0)).nullable()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {seriesId, effectiveFrom},
  ];
}

/// What the user said of one date of a series. The other dates have no row:
/// they are worked out (`ENG-008`).
@DataClassName('OccurrenceRow')
class OccurrenceTable extends SyncedTable {
  @override
  String get tableName => 'occurrence';

  TextColumn get seriesId => text().references(SeriesTable, #id)();
  TextColumn get dueOn =>
      text().check(isDay(dueOn)).map(const DayConverter())();
  TextColumn get decision => text()
      .check(decision.isIn(const ['skipped', 'matched', 'settled']))
      .map(const EnumConverter(OccurrenceDecision.values))();

  /// Null for a date that is skipped.
  TextColumn get matchedTransactionId =>
      text().nullable().references(TransactionTable, #id)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {seriesId, dueOn},
  ];
}

/// A payment that never settles a date of a series by itself: the user said so.
@DataClassName('SeriesRefusalRow')
class SeriesRefusalTable extends SyncedTable {
  @override
  String get tableName => 'series_refusal';

  TextColumn get seriesId => text().references(SeriesTable, #id)();
  TextColumn get transactionId => text().references(TransactionTable, #id)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {seriesId, transactionId},
  ];
}
