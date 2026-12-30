import 'package:decimal/decimal.dart';
import 'package:engines/src/ledger/budget_line.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/ledger/month_result.dart';
import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What the user is looking for among their entries (`LED-009`). Every part
/// that is set must hold.
final class EntryFilter {
  const new({
    this.text = '',
    this.from,
    this.to,
    this.least,
    this.most,
    this.accountId,
    this.categoryId,
    this.payeeId,
    this.tag,
    this.status,
    this.currency,
    this.isAwaited = false,
    this.figure,
    this.line,
  });

  /// Each word is looked for on its own, in the payee, the note or what the
  /// bank wrote.
  final String text;
  final Day? from;
  final Day? to;

  /// In units and without a sign: 50 finds 50 € and 50 DT. Both what the
  /// account paid and what the merchant charged are looked at.
  final Decimal? least;
  final Decimal? most;
  final String? accountId;

  /// The categories inside it are looked at too.
  final String? categoryId;

  /// That payee, whatever else is written like it.
  final String? payeeId;
  final String? tag;
  final EntryStatus? status;

  /// Of the account, or of the merchant.
  final Currency? currency;

  /// Only what is expected back and has not come back yet (`LED-011`).
  final bool isAwaited;

  /// Only the entries behind this figure of a month (`FOR-006`).
  final MonthFigure? figure;

  /// Only the entries that a line of the budget counts (`BUD-001`).
  final LineFigure? line;

  /// What [text] looks for, written as [foldName] writes it.
  List<String> get words => {
    for (final word in foldName(text).split(' '))
      if (word.isNotEmpty) word,
  }.toList();

  EntryFilter copyWith({
    String? text,
    Day? Function()? from,
    Day? Function()? to,
    Decimal? Function()? least,
    Decimal? Function()? most,
    String? Function()? accountId,
    String? Function()? categoryId,
    String? Function()? payeeId,
    String? Function()? tag,
    EntryStatus? Function()? status,
    Currency? Function()? currency,
    bool? isAwaited,
    MonthFigure? Function()? figure,
    LineFigure? Function()? line,
  }) => EntryFilter(
    text: text ?? this.text,
    from: from == null ? this.from : from(),
    to: to == null ? this.to : to(),
    least: least == null ? this.least : least(),
    most: most == null ? this.most : most(),
    accountId: accountId == null ? this.accountId : accountId(),
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    payeeId: payeeId == null ? this.payeeId : payeeId(),
    tag: tag == null ? this.tag : tag(),
    status: status == null ? this.status : status(),
    currency: currency == null ? this.currency : currency(),
    isAwaited: isAwaited ?? this.isAwaited,
    figure: figure == null ? this.figure : figure(),
    line: line == null ? this.line : line(),
  );

  bool get isEmpty => words.isEmpty && _others == const EntryFilter()._others;

  Object get _others => (
    from, to, least, most, accountId, categoryId, payeeId, tag, //
    status, currency?.code, isAwaited, figure, line,
  );

  @override
  bool operator ==(Object other) =>
      other is EntryFilter && other.text == text && other._others == _others;

  @override
  int get hashCode => Object.hash(text, _others);
}

/// What the entries of a filter come to, in one currency. A transfer inside one
/// currency comes to nothing when both its accounts are looked at.
final class FilterTotal {
  const new({
    required this.total,
    required this.estimated,
    required this.unconverted,
  });

  final Money total;

  /// How many of its amounts may still move with a rate.
  final int estimated;

  /// How many are not in [total] at all, for want of a rate.
  final int unconverted;
}
