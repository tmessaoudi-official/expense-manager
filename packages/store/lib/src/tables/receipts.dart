// Drift reads these getters as descriptions and never runs them.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/identity.dart';
import 'package:store/src/tables/ledger.dart';
import 'package:store/src/tables/reference.dart';

enum AttachmentKind { receipt, invoice, exchangeSlip, statement, other }

/// A file that goes with an entry. The file itself is sealed, beside the
/// database.
@DataClassName('AttachmentRow')
@TableIndex(name: 'attachment_transaction', columns: {#transactionId})
class AttachmentTable extends SyncedTable {
  @override
  String get tableName => 'attachment';

  TextColumn get transactionId =>
      text().nullable().references(TransactionTable, #id)();

  /// Its name in the folder of the photos.
  TextColumn get filePath => text()();
  TextColumn get mime => text()();
  TextColumn get sha256 => text()();
  IntColumn get byteSize => integer().check(byteSize.isBiggerThanValue(0))();
  TextColumn get kind => text()
      .check(
        kind.isIn(const [
          'receipt', 'invoice', 'exchange_slip', 'statement', 'other', //
        ]),
      )
      .map(const EnumConverter(AttachmentKind.values))();
}

enum ReceiptState { draft, saved, discarded }

enum ReceiptSource { tesseract, system, pdf, none }

/// What was read of one receipt (`CAP-007`). What the reader was not sure of
/// is null.
@DataClassName('ReceiptRow')
@TableIndex(name: 'receipt_transaction', columns: {#transactionId})
@TableIndex(name: 'receipt_attachment', columns: {#attachmentId})
class ReceiptTable extends SyncedTable {
  @override
  String get tableName => 'receipt';

  TextColumn get transactionId =>
      text().nullable().references(TransactionTable, #id)();
  TextColumn get attachmentId =>
      text().nullable().references(AttachmentTable, #id)();

  /// The user kept its photo when it went with an entry, be it off it since.
  BoolColumn get isPhotoKept => boolean()();
  TextColumn get state => text()
      .check(state.isIn(const ['draft', 'saved', 'discarded']))
      .map(const EnumConverter(ReceiptState.values))();
  TextColumn get reader => text()
      .check(reader.isIn(const ['tesseract', 'system', 'pdf', 'none']))
      .map(const EnumConverter(ReceiptSource.values))();
  TextColumn get readerLanguages => text().nullable()();
  TextColumn get textRaw => text().nullable()();
  TextColumn get payeeText => text().nullable()();
  TextColumn get receiptDate =>
      text().check(isDay(receiptDate)).map(const DayConverter()).nullable()();
  IntColumn get totalMinor => integer().nullable()();
  TextColumn get currency =>
      text().nullable().references(CurrencyTable, #code)();
  IntColumn get stampDutyMinor => integer().nullable()();
  TextColumn get vatLines => text().nullable()();
  TextColumn get payments => text().nullable()();
  IntColumn get totalConfidenceBp => integer()();
  IntColumn get unreadLineCount => integer()();
}

enum ReceiptLineKind { item, discount }

enum ReceiptLineUnit { piece, kilogram, litre }

/// One printed line that could be read. Never a promise that all are here.
@DataClassName('ReceiptLineRow')
@TableIndex(name: 'receipt_line_order', columns: {#receiptId, #sortOrder})
class ReceiptLineTable extends SyncedTable {
  @override
  String get tableName => 'receipt_line';

  TextColumn get receiptId => text().references(ReceiptTable, #id)();
  IntColumn get sortOrder => integer()();
  TextColumn get labelRaw => text()();

  /// Its name without what was misread. Null when that is how it is printed.
  TextColumn get label => text().nullable()();

  /// The name that the user gave it, which wins.
  TextColumn get labelSaid => text().nullable()();
  IntColumn get quantityMilli => integer().nullable()();
  IntColumn get amountMinor => integer()();

  /// What was read, when the user said another amount. Null otherwise.
  IntColumn get amountReadMinor => integer().nullable()();

  /// What is counted, and the price of one: as they are printed.
  TextColumn get unit => text()
      .check(unit.isIn(const ['piece', 'kilogram', 'litre']))
      .map(const EnumConverter(ReceiptLineUnit.values))
      .nullable()();
  TextColumn get unitPrice => text().nullable()();
  TextColumn get kind => text()
      .check(kind.isIn(const ['item', 'discount']))
      .map(const EnumConverter(ReceiptLineKind.values))();
  TextColumn get categoryId =>
      text().nullable().references(CategoryTable, #id)();
}

/// Which account a way to pay stands for, as receipts print it.
@DataClassName('PaymentNameRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX payment_name_key '
  'ON payment_name (household_id, name_key) WHERE deleted_at IS NULL',
)
class PaymentNameTable extends SyncedTable {
  @override
  String get tableName => 'payment_name';

  TextColumn get nameKey => text()();
  TextColumn get accountId => text().references(AccountTable, #id)();
}
