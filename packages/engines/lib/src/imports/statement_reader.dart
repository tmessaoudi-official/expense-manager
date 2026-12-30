import 'package:engines/src/imports/bank_label.dart';
import 'package:engines/src/imports/source_cell.dart';
import 'package:engines/src/imports/statement_layout.dart';
import 'package:engines/src/ledger/entry.dart';
import 'package:engines/src/money/amount_parser.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// A movement, as the bank wrote it.
final class StatementLine {
  const new({
    required this.line,
    required this.day,
    required this.amount,
    required this.label,
    this.original,
    this.reference,
    this.balance,
  });

  /// Its number in the file, from 1.
  final int line;
  final Day day;

  /// Below zero when money leaves the account.
  final Money amount;
  final String label;

  /// What the merchant charged in another currency, on the side of [amount].
  final Money? original;
  final String? reference;

  /// What the account held after it.
  final Money? balance;
}

/// Why a row is left out.
enum UnreadableReason {
  day,
  amount,

  /// It is in another currency than the account.
  currency,

  /// It moves no money.
  nothing,

  /// A debit written the other way round from the others: given back, or a
  /// slip.
  sign,

  /// The column that says which way the money went says something else.
  direction,
}

typedef UnreadableLine = ({int line, UnreadableReason reason});
typedef StatementReading = ({
  List<StatementLine> lines,
  List<UnreadableLine> unreadable,
});

/// Reads [rows] as [layout] says (`ENG-015`). Each row that holds something
/// is in the answer, read or not: none goes without a word.
StatementReading readStatement(
  List<SourceRow> rows,
  StatementLayout layout, {
  required Currency currency,
  required String country,
}) {
  final reader = _Reader(layout, currency, country);
  final data = [
    for (final row in rows.skip(layout.firstRow))
      if (row.cells.any((cell) => !cell.isEmpty)) row,
  ];
  final isDebitBelowZero = reader.countsBelowZero(data);
  final lines = <StatementLine>[];
  final unreadable = <UnreadableLine>[];
  for (final row in data) {
    try {
      lines.add(reader.read(row, isDebitBelowZero: isDebitBelowZero));
    } on _Unreadable catch (problem) {
      unreadable.add((line: row.line, reason: problem.reason));
    }
  }
  return (lines: lines, unreadable: unreadable);
}

final class _Unreadable implements Exception {
  const new(this.reason);

  final UnreadableReason reason;
}

final class _Reader {
  const new(this._layout, this._currency, this._country);

  final StatementLayout _layout;
  final Currency _currency;
  final String _country;

  SourceCell _cell(SourceRow row, StatementField field) =>
      cellOf(row, _layout.columns[field]);

  /// Whether the column of debits writes them with a minus.
  bool countsBelowZero(List<SourceRow> rows) {
    var below = 0;
    var above = 0;
    for (final row in rows) {
      final Money? debit;
      try {
        debit = _money(_cell(row, StatementField.debit));
      } on _Unreadable {
        continue;
      }
      if (debit == null || debit.isZero) continue;
      debit.isNegative ? below++ : above++;
    }
    return below > above;
  }

  StatementLine read(SourceRow row, {required bool isDebitBelowZero}) {
    final day = _day(_cell(row, StatementField.day));
    final amount = _amount(row, isDebitBelowZero: isDebitBelowZero);
    if (amount.isZero) throw const _Unreadable(UnreadableReason.nothing);
    final reference = _cell(row, StatementField.reference).text.trim();
    Money? balance;
    try {
      balance = _money(_cell(row, StatementField.balance));
    } on _Unreadable {
      // It is a remark of the bank, and the line stands without it.
    }
    final signed = switch (_layout.columns[StatementField.direction]) {
      _? => _directed(row, amount),
      null => _layout.isInverted ? -amount : amount,
    };
    final label = _cell(row, StatementField.label).text.trim();
    final charged = originalIn(label, account: _currency, country: _country);
    return StatementLine(
      line: row.line,
      day: day,
      amount: signed,
      label: label,
      original: charged != null && signed.isNegative ? -charged : charged,
      reference: reference.isEmpty ? null : reference,
      balance: balance,
    );
  }

  Day _day(SourceCell cell) =>
      (cell is DayCell ? cell.day : _layout.dayOrder?.read(cell.text)) ??
      (throw const _Unreadable(UnreadableReason.day));

  /// [amount] on the side that the column of direction says.
  Money _directed(SourceRow row, Money amount) {
    final said = foldDirection(_cell(row, StatementField.direction).text);
    final texts = _layout.directions;
    final isOut = texts != null && said == foldDirection(texts.debit);
    if (!isOut && (texts == null || said != foldDirection(texts.credit))) {
      throw const _Unreadable(UnreadableReason.direction);
    }
    if (amount.isNegative) throw const _Unreadable(UnreadableReason.sign);
    return isOut ? -amount : amount;
  }

  Money _amount(SourceRow row, {required bool isDebitBelowZero}) {
    final signed = _money(_cell(row, StatementField.amount));
    if (signed != null) return signed;
    final debit = _money(_cell(row, StatementField.debit));
    final credit = _money(_cell(row, StatementField.credit));
    final isOut = debit != null && !debit.isZero;
    if (isOut && credit != null && !credit.isZero) {
      throw const _Unreadable(UnreadableReason.amount);
    }
    if (isOut) {
      if (debit.isNegative != isDebitBelowZero) {
        throw const _Unreadable(UnreadableReason.sign);
      }
      return isDebitBelowZero ? debit : -debit;
    }
    if (credit?.isNegative ?? false) {
      throw const _Unreadable(UnreadableReason.sign);
    }
    return credit ??
        debit ??
        (throw const _Unreadable(UnreadableReason.amount));
  }

  /// Null when the cell is empty.
  Money? _money(SourceCell cell) {
    if (cell.isEmpty) return null;
    final money = cell is NumberCell
        ? moneyOfExcel(cell.text, _currency)
        : _written(cell.text.trim());
    if (money == null || money.minor.abs() > largestAmount) {
      throw const _Unreadable(UnreadableReason.amount);
    }
    return money;
  }

  Money? _written(String text) {
    // "(12,50)" is how accountants write a minus.
    final isInBrackets = text.startsWith('(') && text.endsWith(')');
    final bare = isInBrackets
        ? text.substring(1, text.length - 1)
        : text.replaceFirst(RegExp(r'^\+\s*'), '');
    final found = parseAmount(
      bare,
      country: _country,
      accountCurrency: _currency,
      decimalMark: _layout.decimalMark,
    );
    if (found == null || found.isAmbiguous || found.rest.isNotEmpty) {
      return null;
    }
    if (found.money.currency.code != _currency.code) {
      throw const _Unreadable(UnreadableReason.currency);
    }
    if (isInBrackets && found.money.isNegative) return null;
    return isInBrackets ? -found.money : found.money;
  }
}
