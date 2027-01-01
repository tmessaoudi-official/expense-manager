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
    this.personId,
    this.eventId,
    this.tag,
    this.status,
    this.currency,
    this.isAwaited = false,
    this.figure,
    this.line,
    this.ids,
    this.isUncategorised = false,
    this.isToReview = false,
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

  /// Only the parts that were paid for this one (`LED-016`).
  final String? personId;

  /// Only the expenses of this event (`LED-021`).
  final String? eventId;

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

  /// Only these entries.
  final List<String>? ids;

  /// Only what the user could still give a category to (`INS-011`): entries of
  /// now, in an account that is in use, with a part that has none.
  final bool isUncategorised;

  /// Only what the user wants to come back to (`LED-017`).
  final bool isToReview;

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
    String? Function()? personId,
    String? Function()? eventId,
    String? Function()? tag,
    EntryStatus? Function()? status,
    Currency? Function()? currency,
    bool? isAwaited,
    MonthFigure? Function()? figure,
    LineFigure? Function()? line,
    List<String>? Function()? ids,
    bool? isToReview,
  }) => EntryFilter(
    text: text ?? this.text,
    from: from == null ? this.from : from(),
    to: to == null ? this.to : to(),
    least: least == null ? this.least : least(),
    most: most == null ? this.most : most(),
    accountId: accountId == null ? this.accountId : accountId(),
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    personId: personId == null ? this.personId : personId(),
    eventId: eventId == null ? this.eventId : eventId(),
    tag: tag == null ? this.tag : tag(),
    status: status == null ? this.status : status(),
    currency: currency == null ? this.currency : currency(),
    isAwaited: isAwaited ?? this.isAwaited,
    figure: figure == null ? this.figure : figure(),
    line: line == null ? this.line : line(),
    ids: ids == null ? this.ids : ids(),
    isUncategorised: isUncategorised,
    isToReview: isToReview ?? this.isToReview,
  );

  bool get isEmpty => words.isEmpty && _others == const EntryFilter()._others;

  Object get _others => (
    from, to, least, most, accountId, categoryId, personId, eventId, //
    tag, status, currency?.code, isAwaited, figure, line, ids?.join(' '), //
    isUncategorised, isToReview,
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
    required this.paidBack,
    required this.estimated,
    required this.unconverted,
  });

  final Money total;

  /// What came back for the purchases in it, never more than they cost. When
  /// what repaid them is in [total] too, it is there already.
  final Money paidBack;

  /// How many of its amounts may still move with a rate.
  final int estimated;

  /// How many are not in [total] at all, for want of a rate.
  final int unconverted;
}
