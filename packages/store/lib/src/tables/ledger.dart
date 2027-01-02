// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/identity.dart';
import 'package:store/src/tables/reference.dart';

@DataClassName('PocketSettingRow')
class PocketSettingTable extends SyncedTable {
  @override
  String get tableName => 'pocket_setting';

  TextColumn get currency => text().references(CurrencyTable, #code)();
  IntColumn get bufferMinor => integer()();
  IntColumn get sortOrder => integer()();
  BoolColumn get isHidden => boolean()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {householdId, currency},
  ];
}

@DataClassName('AccountRow')
@TableIndex(
  name: 'account_order',
  columns: {#householdId, #archivedAt, #sortOrder},
)
class AccountTable extends SyncedTable {
  @override
  String get tableName => 'account';

  TextColumn get name => text()();
  TextColumn get type => text()
      .check(
        type.isIn(const [
          'cash', 'current', 'savings', 'card', 'wallet', 'loan', //
        ]),
      )
      .map(const EnumConverter(AccountType.values))();
  TextColumn get currency => text().references(CurrencyTable, #code)();
  TextColumn get jurisdiction => text().check(isCountryCode(jurisdiction))();
  TextColumn get convertibility => text()
      .check(
        convertibility.isIn(const [
          'convertible', 'local_only', 'blocked', 'unknown', //
        ]),
      )
      .map(const EnumConverter(Convertibility.values))();
  IntColumn get openingBalanceMinor => integer()();
  BoolColumn get isOpeningKnown => boolean()();
  TextColumn get openingDate =>
      text().check(isDay(openingDate)).map(const DayConverter())();
  BoolColumn get isOnBudget => boolean()();

  /// The user counts it for zakat (`ENG-032`).
  BoolColumn get isZakatCounted =>
      boolean().withDefault(const Constant(false))();
  TextColumn get institutionName => text().nullable()();

  /// Whom it belongs to, as the user names them. Null for their own.
  TextColumn get ownerName => text().nullable()();

  /// The limits of the account (`LED-014`): the most its purchases take in one
  /// day, a bit for each weekday it pays nothing, Monday first, and the country
  /// whose public holidays it does not work on.
  IntColumn get dayMostMinor =>
      integer().check(dayMostMinor.isBiggerThanValue(0)).nullable()();
  IntColumn get closedWeekdays => integer()
      .check(closedWeekdays.isBetweenValues(0, 127))
      .withDefault(const Constant(0))();
  TextColumn get holidaysOf =>
      text().check(isCountryCode(holidaysOf)).nullable()();

  /// What happens beyond them. Null exactly when it has none.
  TextColumn get beyond => text()
      .check(beyond.isIn(const ['stop', 'rest']))
      .map(const EnumConverter(BeyondLimit.values))
      .nullable()();
  TextColumn get restAccountId =>
      text().nullable().references(AccountTable, #id)();

  /// The only places where its money works, a limit too, and the last day of
  /// use of what it started with (`LED-015`).
  TextColumn get onlyAt => text().nullable()();
  TextColumn get openingExpiresOn => text()
      .check(isDay(openingExpiresOn))
      .map(const DayConverter())
      .nullable()();

  /// The rule for the last day of what arrives (`ENG-034` rule 7): `date` is a
  /// day of the year, [expiryOn], so many years after that of the arrival.
  TextColumn get expiryUnit => text()
      .check(expiryUnit.isIn(const ['date', 'day', 'month', 'year']))
      .nullable()();
  IntColumn get expiryCount =>
      integer().check(expiryCount.isBiggerOrEqualValue(0)).nullable()();
  TextColumn get expiryOn => text().check(expiryOn.like('__-__')).nullable()();

  /// What must happen once in each calendar month for it to cost nothing, what
  /// a month without it costs, and the day the user said it was done without
  /// an entry (`LED-018`).
  TextColumn get monthlyUse => text()
      .check(monthlyUse.isIn(const ['purchase', 'purchase_or_withdrawal']))
      .map(const EnumConverter(MonthlyUse.values))
      .nullable()();
  IntColumn get monthlyFeeMinor =>
      integer().check(monthlyFeeMinor.isBiggerThanValue(0)).nullable()();
  TextColumn get monthlyUseSaidOn => text()
      .check(isDay(monthlyUseSaidOn))
      .map(const DayConverter())
      .nullable()();
  TextColumn get captureSenderKey => text().nullable()();
  TextColumn get icon => text().nullable()();
  TextColumn get colour => text().nullable()();
  IntColumn get sortOrder => integer()();
  TextColumn get lastReconciledOn => text()
      .check(isDay(lastReconciledOn))
      .map(const DayConverter())
      .nullable()();
  IntColumn get lastReconciledBalanceMinor => integer().nullable()();
  IntColumn get archivedAt =>
      integer().map(const InstantConverter()).nullable()();
}

@DataClassName('CategoryRow')
class CategoryTable extends SyncedTable {
  @override
  String get tableName => 'category';

  TextColumn get parentId => text().nullable().references(CategoryTable, #id)();
  TextColumn get name => text()();
  TextColumn get nameKey => text().nullable()();
  TextColumn get kind => text()
      .check(kind.isIn(const ['expense', 'income', 'transfer']))
      .map(const EnumConverter(CategoryKind.values))();
  TextColumn get nature => text()
      .check(nature.isIn(const ['fixed', 'essential', 'discretionary']))
      .map(const EnumConverter(CategoryNature.values))();
  TextColumn get icon => text()();
  TextColumn get colour => text()();
  IntColumn get sortOrder => integer()();
  TextColumn get systemKey => text()
      .check(
        systemKey.isIn(const [
          'fx_and_fees', 'untracked_cash', 'uncategorised', 'transfer', //
          'unexplained',
        ]),
      )
      .map(const EnumConverter(SystemCategory.values))
      .nullable()();
  IntColumn get archivedAt =>
      integer().map(const InstantConverter()).nullable()();
  TextColumn get seedKey => text().nullable()();
  TextColumn get mergedIntoId =>
      text().nullable().references(CategoryTable, #id)();
}

@DataClassName('PayeeRow')
class PayeeTable extends SyncedTable {
  @override
  String get tableName => 'payee';

  TextColumn get displayName => text()();
  TextColumn get defaultCategoryId =>
      text().nullable().references(CategoryTable, #id)();
  TextColumn get cancelUrl => text().nullable()();
  TextColumn get cancelNotes => text().nullable()();
  TextColumn get declinedCategoryIds => text().nullable()();
}

@DataClassName('PayeeAliasRow')
@TableIndex(name: 'payee_alias_pattern', columns: {#householdId, #pattern})
class PayeeAliasTable extends SyncedTable {
  @override
  String get tableName => 'payee_alias';

  TextColumn get payeeId => text().references(PayeeTable, #id)();
  TextColumn get pattern => text()();
  TextColumn get matchKind => text()
      .check(matchKind.isIn(const ['exact', 'prefix', 'contains']))
      .map(const EnumConverter(AliasMatch.values))();
  TextColumn get origin => text()
      .check(origin.isIn(const ['user', 'learned']))
      .map(const EnumConverter(AliasOrigin.values))();
}

@DataClassName('TransactionRow')
@TableIndex(name: 'transaction_account_date', columns: {#accountId, #date})
@TableIndex(name: 'transaction_household_date', columns: {#householdId, #date})
@TableIndex(name: 'transaction_payee_date', columns: {#payeeId, #date})
@TableIndex(name: 'transaction_import_hash', columns: {#importHash})
@TableIndex.sql(
  'CREATE INDEX transaction_external_ref '
  'ON "transaction" (account_id, external_ref) '
  'WHERE external_ref IS NOT NULL',
)
@TableIndex(name: 'transaction_peer', columns: {#transferPeerId})
@TableIndex(name: 'transaction_status', columns: {#status})
@TableIndex(name: 'transaction_history', columns: {#isHistory, #date})
@TableIndex.sql(
  'CREATE INDEX transaction_fee_of '
  'ON "transaction" (fee_of_id) '
  'WHERE fee_of_id IS NOT NULL',
)
@TableIndex.sql(
  'CREATE INDEX transaction_rest_of '
  'ON "transaction" (rest_of_id) '
  'WHERE rest_of_id IS NOT NULL',
)
@TableIndex.sql(
  'CREATE INDEX transaction_repays '
  'ON "transaction" (repays_transaction_id) '
  'WHERE repays_transaction_id IS NOT NULL',
)
@TableIndex.sql(
  'CREATE INDEX transaction_event '
  'ON "transaction" (event_id) '
  'WHERE event_id IS NOT NULL',
)
class TransactionTable extends SyncedTable {
  @override
  String get tableName => 'transaction';

  TextColumn get accountId => text().references(AccountTable, #id)();
  TextColumn get date => text().check(isDay(date)).map(const DayConverter())();
  IntColumn get occurredAt =>
      integer().map(const InstantConverter()).nullable()();
  TextColumn get bookedOn =>
      text().check(isDay(bookedOn)).map(const DayConverter()).nullable()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().references(CurrencyTable, #code)();
  IntColumn get originalAmountMinor => integer().nullable()();
  TextColumn get originalCurrency =>
      text().nullable().references(CurrencyTable, #code)();
  TextColumn get fxRate => text().nullable()();
  TextColumn get fxSource => text()
      .check(
        fxSource.isIn(const [
          'statement', 'network', 'reference', 'derived', 'user', //
        ]),
      )
      .map(const EnumConverter(FxSource.values))
      .nullable()();
  TextColumn get fxStatus => text()
      .check(
        fxStatus.isIn(const [
          'none', 'estimated', 'realised', 'unconverted', //
        ]),
      )
      .map(const EnumConverter(FxStatus.values))();
  TextColumn get fxRateDate =>
      text().check(isDay(fxRateDate)).map(const DayConverter()).nullable()();
  TextColumn get referenceRateId => text().nullable()();
  TextColumn get feeOfId =>
      text().nullable().references(TransactionTable, #id)();

  /// On both legs of a transfer: the purchase that it covers a part of
  /// (`LED-014`).
  TextColumn get restOfId =>
      text().nullable().references(TransactionTable, #id)();
  TextColumn get payeeId => text().nullable().references(PayeeTable, #id)();
  TextColumn get descriptionRaw => text().nullable()();
  TextColumn get note => text().nullable()();

  /// The note and the bank's text as `foldName` writes them: folding 20,000
  /// rows at each letter typed takes ten times as long as reading them.
  TextColumn get searchText => text().nullable()();
  TextColumn get status => text()
      .check(status.isIn(const ['pending', 'cleared', 'reconciled']))
      .map(const EnumConverter(EntryStatus.values))();
  TextColumn get source => text()
      .check(
        source.isIn(const [
          'manual', 'import', 'migration', 'notification', //
          'sms_notification', 'receipt', 'voice', 'share', 'pdf_statement', //
          'bank',
        ]),
      )
      .map(const EnumConverter(EntrySource.values))();
  BoolColumn get isHistory => boolean()();
  TextColumn get importBatchId => text().nullable()();
  TextColumn get importHash => text().nullable()();
  TextColumn get externalRef => text().nullable()();
  IntColumn get balanceAfterMinor => integer().nullable()();

  /// The two legs point at each other, so the link is checked once both are
  /// written.
  TextColumn get transferPeerId => text().nullable().references(
    TransactionTable,
    #id,
    initiallyDeferred: true,
  )();
  TextColumn get jurisdictionOverride =>
      text().check(isCountryCode(jurisdictionOverride)).nullable()();
  BoolColumn get isReimbursable => boolean()();

  /// The user calls this expense occasional (`LED-013`).
  BoolColumn get isOccasional => boolean().withDefault(const Constant(false))();

  /// The user wants to come back to it (`LED-017`). Both legs of a transfer
  /// have the same.
  BoolColumn get isToReview => boolean().withDefault(const Constant(false))();

  /// Whether the card of its account paid it, as the user said (`LED-018`).
  /// Null while they said nothing. It counts on a purchase only.
  BoolColumn get isByCard => boolean().nullable()();

  /// The last day on which what arrived can be used, or, on money that left, of
  /// what it takes off (`LED-015`).
  TextColumn get expiresOn =>
      text().check(isDay(expiresOn)).map(const DayConverter()).nullable()();

  /// The event this expense is in (`LED-021`). It stays when the event is
  /// deleted, and counts only while the event is there.
  TextColumn get eventId => text().nullable().references(EventTable, #id)();

  /// The name of its category in the app it came from, "Group › Name"
  /// (`CAP-012`). Never changed: it is how an old entry is found again.
  TextColumn get formerCategory => text().nullable()();

  /// On money that came in: the purchase it repays (`LED-011`).
  TextColumn get repaysTransactionId =>
      text().nullable().references(TransactionTable, #id)();

  @override
  List<String> get customConstraints => const [
    "CHECK ((fx_status = 'none') = (original_currency IS NULL))",
    'CHECK (transfer_peer_id IS NULL OR fee_of_id IS NULL)',
  ];
}

@DataClassName('TransactionSplitRow')
@TableIndex(name: 'split_transaction', columns: {#transactionId})
@TableIndex(name: 'split_category', columns: {#categoryId})
@TableIndex.sql(
  'CREATE INDEX split_person '
  'ON transaction_split (person_id) '
  'WHERE person_id IS NOT NULL',
)
class TransactionSplitTable extends SyncedTable {
  @override
  String get tableName => 'transaction_split';

  TextColumn get transactionId => text().references(TransactionTable, #id)();
  TextColumn get categoryId =>
      text().nullable().references(CategoryTable, #id)();
  IntColumn get amountMinor => integer()();
  IntColumn get originalAmountMinor => integer().nullable()();
  TextColumn get memo => text().nullable()();
  TextColumn get categorySource => text()
      .check(
        categorySource.isIn(const [
          'user', 'rule', 'payee_default', 'learned', 'words', 'starter', //
          'imported', 'none',
        ]),
      )
      .map(const EnumConverter(CategorySource.values))();
  IntColumn get confidenceBp =>
      integer().check(confidenceBp.isBetweenValues(0, 10000)).nullable()();
  IntColumn get confirmedAt =>
      integer().map(const InstantConverter()).nullable()();
  IntColumn get sortOrder => integer()();
  TextColumn get proposedCategoryId =>
      text().nullable().references(CategoryTable, #id)();
  TextColumn get evidence => text().nullable()();

  /// For whom it was paid (`LED-016`).
  TextColumn get personId => text().nullable().references(PersonTable, #id)();
}

/// Someone an expense was paid for (`LED-016`).
@DataClassName('PersonRow')
class PersonTable extends SyncedTable {
  @override
  String get tableName => 'person';

  TextColumn get name => text()();
}

enum LoanReason {
  /// Owed before the app.
  start,

  /// The user said that nothing is owed any more.
  settled,
}

/// A trip, a party, a move: expenses that belong together (`LED-021`).
@DataClassName('EventRow')
@TableIndex(name: 'event_first_day', columns: {#householdId, #firstDay})
class EventTable extends SyncedTable {
  @override
  String get tableName => 'event';

  TextColumn get name => text()();
  TextColumn get kind => text()
      .check(kind.isIn(const ['trip', 'party', 'move', 'other']))
      .map(const EnumConverter(EventKind.values))();
  TextColumn get firstDay =>
      text().check(isDay(firstDay)).map(const DayConverter())();
  TextColumn get lastDay =>
      text().check(isDay(lastDay)).map(const DayConverter())();
  TextColumn get currency => text().references(CurrencyTable, #code)();
  IntColumn get plannedMinor =>
      integer().check(plannedMinor.isBiggerThanValue(0)).nullable()();

  /// Its expenses are occasional (`LED-013`).
  BoolColumn get isOutOfUsual => boolean().withDefault(const Constant(true))();

  /// It is proposed for the new expenses of its dates.
  BoolColumn get isProposed => boolean().withDefault(const Constant(true))();

  @override
  List<String> get customConstraints => const ['CHECK (last_day >= first_day)'];
}

/// What changed what a person owes, and is no entry of an account (`LED-020`).
@DataClassName('LoanChangeRow')
@TableIndex(
  name: 'loan_change_person',
  columns: {#householdId, #personId, #currency},
)
class LoanChangeTable extends SyncedTable {
  @override
  String get tableName => 'loan_change';

  TextColumn get personId => text().references(PersonTable, #id)();
  TextColumn get currency => text().references(CurrencyTable, #code)();
  TextColumn get day => text().check(isDay(day)).map(const DayConverter())();

  /// What it adds to what the person owes.
  IntColumn get amountMinor => integer().check(amountMinor.equals(0).not())();
  TextColumn get reason => text()
      .check(reason.isIn(const ['start', 'settled']))
      .map(const EnumConverter(LoanReason.values))();
}

@DataClassName('TagRow')
class TagTable extends SyncedTable {
  @override
  String get tableName => 'tag';

  TextColumn get name => text()();
}

@DataClassName('TransactionTagRow')
class TransactionTagTable extends SyncedTable {
  @override
  String get tableName => 'transaction_tag';

  TextColumn get transactionId => text().references(TransactionTable, #id)();
  TextColumn get tagId => text().references(TagTable, #id)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {transactionId, tagId},
  ];
}

/// What the user held when they counted a cash account (`ENG-007` rule 5).
@DataClassName('CashCountRow')
class CashCountTable extends SyncedTable {
  @override
  String get tableName => 'cash_count';

  TextColumn get accountId => text().references(AccountTable, #id)();
  TextColumn get countedOn =>
      text().check(isDay(countedOn)).map(const DayConverter())();
  IntColumn get countedMinor => integer()();
  IntColumn get expectedMinor => integer()();
  TextColumn get adjustmentTransactionId =>
      text().nullable().references(TransactionTable, #id)();
}

/// Money that could still be used after its last day (`LED-015`).
@DataClassName('KeptAmountRow')
@TableIndex(name: 'kept_amount_account', columns: {#accountId})
class KeptAmountTable extends SyncedTable {
  @override
  String get tableName => 'kept_amount';

  TextColumn get accountId => text().references(AccountTable, #id)();
  TextColumn get expiredOn =>
      text().check(isDay(expiredOn)).map(const DayConverter())();
  TextColumn get keptOn =>
      text().check(isDay(keptOn)).map(const DayConverter())();
  IntColumn get amountMinor =>
      integer().check(amountMinor.isBiggerThanValue(0))();
  TextColumn get untilOn =>
      text().check(isDay(untilOn)).map(const DayConverter())();
}

/// Two entries that the user said are not one transfer (`ENG-006` rule 8).
@DataClassName('DeclinedTransferRow')
class DeclinedTransferTable extends SyncedTable {
  @override
  String get tableName => 'declined_transfer';

  TextColumn get outgoingId => text().references(TransactionTable, #id)();
  TextColumn get incomingId => text().references(TransactionTable, #id)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {outgoingId, incomingId},
  ];
}

@DataClassName('ConversionRow')
@TableIndex(name: 'conversion_out', columns: {#legOutId})
@TableIndex(name: 'conversion_in', columns: {#legInId})
class ConversionTable extends SyncedTable {
  @override
  String get tableName => 'conversion';

  TextColumn get legOutId => text().references(TransactionTable, #id)();
  TextColumn get legInId => text().references(TransactionTable, #id)();
  TextColumn get realisedRate => text()();
  TextColumn get referenceRateId => text().nullable()();
  TextColumn get methodLabel => text().nullable()();
}
