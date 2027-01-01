import 'dart:convert';
import 'dart:typed_data';

import 'package:engines/src/ledger/entry.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What a column of an exported file holds (`ENG-028` rule 1). The names are
/// the same in every language: the app reads them back.
enum ExportColumn {
  date('date'),
  account('account'),
  accountCurrency('account_currency'),
  type('type'),
  amount('amount'),
  currency('currency'),
  originalAmount('original_amount'),
  originalCurrency('original_currency'),
  payee('payee'),
  category('category'),
  subcategory('subcategory'),
  note('note'),
  tags('tags'),
  transferAccount('transfer_account'),
  transferAmount('transfer_amount'),
  transferCurrency('transfer_currency'),
  transferDate('transfer_date'),
  status('status'),
  transactionId('transaction_id'),
  splitIndex('split_index'),
  paidFor('paid_for'),
  event('event');

  new(this.header);

  final String header;
}

/// One cell of an exported row. A date and a number stay what they are in a
/// spreadsheet; an amount keeps the decimals of its currency.
sealed class ExportCell {
  const new();
}

final class ExportedDay extends ExportCell {
  const new(this.day);

  final Day day;
}

final class ExportedAmount extends ExportCell {
  const new(this.money);

  final Money money;

  /// In major units, with a dot and exactly the decimals of the currency.
  String get written {
    final places = money.currency.storageExponent;
    final digits = money.minor.abs().toString().padLeft(places + 1, '0');
    final whole = digits.substring(0, digits.length - places);
    final sign = money.isNegative ? '-' : '';
    if (places == 0) return '$sign$whole';
    return '$sign$whole.${digits.substring(digits.length - places)}';
  }
}

final class ExportedText extends ExportCell {
  const new(this.text);

  final String text;
}

/// The cells of a row that are not empty.
typedef ExportRow = Map<ExportColumn, ExportCell>;

/// An account as a file names it.
typedef ExportedAccount = ({
  String name,
  Currency currency,

  /// What was on it when the day began. Null when it is not asked for, or when
  /// nobody gave it.
  Money? opening,
  Day openingDay,
});

/// A category, and the group it is in when it is in one.
typedef ExportedCategory = ({String name, String? group});

/// Between two tags in one cell.
const exportedTagGap = '; ';

/// What goes into a file. Each part that is not set lets everything through.
final class ExportScope {
  const new({this.from, this.to, this.accountIds, this.categoryIds});

  final Day? from;
  final Day? to;
  final Set<String>? accountIds;

  /// The categories inside a group are not in it by themselves. Null among them
  /// is for what has none.
  final Set<String?>? categoryIds;

  /// An opening balance is of no category, and makes sense only when nothing
  /// that came after it is left out.
  bool get _hasOpenings => from == null && to == null && categoryIds == null;

  bool _holds(Entry entry) => switch (entry) {
    Payment() => _touches(entry.accountId) && _isIn(entry.day),
    // Of no category. It is a row of the account it left, and of the one where
    // it arrived, each on its own day.
    Transfer() =>
      categoryIds == null &&
          (_touches(entry.fromId) && _isIn(entry.day) ||
              _touches(entry.toId) && _isIn(entry.arrivalDay ?? entry.day)),
  };

  bool _isIn(Day day) =>
      (from == null || day >= from!) && (to == null || day <= to!);

  bool _touches(String accountId) => accountIds?.contains(accountId) ?? true;

  bool _hasPart(String? categoryId) =>
      categoryIds?.contains(categoryId) ?? true;
}

/// The rows of a file: the opening balances first, then one row for each part
/// of each of the [entries], in their order.
List<ExportRow> exportedRows({
  required Iterable<Entry> entries,
  required Map<String, ExportedAccount> accounts,
  required Map<String, ExportedCategory> categories,
  ExportScope scope = const ExportScope(),
}) => [
  if (scope._hasOpenings)
    for (final MapEntry(key: id, value: account) in accounts.entries)
      if (account.opening case final opening? when scope._touches(id))
        {
          ExportColumn.date: ExportedDay(account.openingDay),
          ..._of(account),
          ExportColumn.type: const ExportedText('opening'),
          // The only one with a sign: nothing else says that it was a debt.
          ..._paid(opening),
        },
  for (final entry in entries.where(scope._holds))
    ...switch (entry) {
      Payment() => _payment(entry, accounts, categories, scope),
      Transfer() => [_transfer(entry, accounts)],
    },
];

Map<ExportColumn, ExportCell> _of(ExportedAccount? account) => {
  if (account != null) ...{
    ExportColumn.account: ExportedText(account.name),
    ExportColumn.accountCurrency: ExportedText(account.currency.code),
  },
};

Map<ExportColumn, ExportCell> _paid(Money amount) => {
  ExportColumn.amount: ExportedAmount(amount),
  ExportColumn.currency: ExportedText(amount.currency.code),
};

Map<ExportColumn, ExportCell> _words(Entry entry) => {
  if (entry.note case final note?) ExportColumn.note: ExportedText(note),
  if (entry.tags.isNotEmpty)
    ExportColumn.tags: ExportedText(entry.tags.join(exportedTagGap)),
  if (entry.id case final id?) ExportColumn.transactionId: ExportedText(id),
};

Iterable<ExportRow> _payment(
  Payment entry,
  Map<String, ExportedAccount> accounts,
  Map<String, ExportedCategory> categories,
  ExportScope scope,
) sync* {
  final whole = entry.foreign?.original;
  // A purchase that waits for a rate comes to nothing so far.
  final isOut = entry.amount.isNegative || (whole?.isNegative ?? false);
  // One leg of a transfer that lost the other has no part.
  final splits = entry.splits.isEmpty
      ? [Split(amount: entry.amount)]
      : entry.splits;
  for (final (index, split) in splits.indexed) {
    if (!scope._hasPart(split.categoryId)) continue;
    final original = split.original ?? (splits.length == 1 ? whole : null);
    final category = entry.isAside ? null : categories[split.categoryId];
    yield {
      ExportColumn.date: ExportedDay(entry.day),
      ..._of(accounts[entry.accountId]),
      ExportColumn.type: ExportedText(switch (entry) {
        Payment(isLoan: true) => isOut ? 'loan_given' : 'loan_received',
        Payment(isUnexplained: true) => 'correction',
        _ => isOut ? 'expense' : 'income',
      }),
      ..._paid(split.amount.abs()),
      if (original != null) ...{
        ExportColumn.originalAmount: ExportedAmount(original.abs()),
        ExportColumn.originalCurrency: ExportedText(original.currency.code),
      },
      // What the bank wrote stands for a name that nobody gave.
      if (entry.payee ?? entry.rawText case final payee?)
        ExportColumn.payee: ExportedText(payee),
      if (category != null) ...{
        ExportColumn.category: ExportedText(category.group ?? category.name),
        if (category.group != null)
          ExportColumn.subcategory: ExportedText(category.name),
      },
      ..._words(entry),
      ExportColumn.status: ExportedText(entry.status.name),
      ExportColumn.splitIndex: ExportedText('$index'),
      if (split.person case final person?)
        ExportColumn.paidFor: ExportedText(person),
      if (entry.event case final event?)
        ExportColumn.event: ExportedText(event.name),
    };
  }
}

ExportRow _transfer(Transfer entry, Map<String, ExportedAccount> accounts) => {
  ExportColumn.date: ExportedDay(entry.day),
  ..._of(accounts[entry.fromId]),
  ExportColumn.type: const ExportedText('transfer'),
  ..._paid(entry.sent),
  ..._words(entry),
  if (accounts[entry.toId] case final to?)
    ExportColumn.transferAccount: ExportedText(to.name),
  ExportColumn.transferAmount: ExportedAmount(entry.received),
  ExportColumn.transferCurrency: ExportedText(entry.received.currency.code),
  ExportColumn.transferDate: ExportedDay(entry.arrivalDay ?? entry.day),
  ExportColumn.splitIndex: const ExportedText('0'),
};

/// Rule 4: UTF-8 with its mark, without which Excel misreads the accents.
Uint8List exportedCsv(List<ExportRow> rows) {
  final text = StringBuffer('\ufeff')
    ..write(ExportColumn.values.map((column) => column.header).join(','))
    ..write('\r\n');
  for (final row in rows) {
    text
      ..write(
        ExportColumn.values.map((column) => _csvOf(row[column])).join(','),
      )
      ..write('\r\n');
  }
  return utf8.encode('$text');
}

String _csvOf(ExportCell? cell) => switch (cell) {
  null => '',
  ExportedDay(:final day) => '$day',
  ExportedAmount(:final written) => written,
  ExportedText(:final text) => _quoted(withoutFormula(text)),
};

String _quoted(String text) =>
    text.contains(_special) ? '"${text.replaceAll('"', '""')}"' : text;

/// Spaces at an end too: some readers take them off.
final _special = RegExp(r'[",;\t\r\n]|^\s|\s$');

/// What a spreadsheet can take for the start of a cell, then for a formula. In
/// French, Excel cuts at each semicolon, and it cuts at the end of a line. Of
/// several such places in a row, the last one is enough: this reads a long text
/// once.
final _formula = RegExp(
  r"""((?:^|[;\t\r\n])(?:[^\S\t\r\n]|")*)('*)(?=[=+@\-＝＋＠－])""",
);

/// Rule 6: a spreadsheet runs what starts like a formula. One apostrophe more
/// also for what has some already, so that it can be told from ours.
String withoutFormula(String text) =>
    text.replaceAllMapped(_formula, (found) => "${found[1]}'${found[2]}");

/// What was written [withoutFormula], as it was before.
String readFormulaText(String text) => text.replaceAllMapped(
  _formula,
  (found) => '${found[1]}${found[2]!.isEmpty ? '' : found[2]!.substring(1)}',
);
