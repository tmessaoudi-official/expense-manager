import 'package:decimal/decimal.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What another app kept, as its file says it, before anything is decided
/// (`ENG-043`). Each reader of a file gives this, so that what follows knows
/// nothing of the app it came from.
final class FormerLedger {
  const new({
    required this.accounts,
    required this.categories,
    required this.rows,
    this.repeats = const [],
  });

  final List<FormerAccount> accounts;
  final List<FormerCategory> categories;
  final List<FormerRow> rows;
  final List<FormerRepeat> repeats;
}

enum FormerAccountKind {
  current,
  cash,
  card,
  savings,
  other;

  /// What it is when it is made here.
  AccountType get type => switch (this) {
    .current || .other => .current,
    .cash => .cash,
    .card => .card,
    .savings => .savings,
  };
}

final class FormerAccount {
  const new({
    required this.id,
    required this.name,
    required this.currencyCode,
    required this.kind,
    this.isClosed = false,
  });

  final String id;
  final String name;
  final String currencyCode;
  final FormerAccountKind kind;
  final bool isClosed;
}

final class FormerCategory {
  const new({required this.id, required this.name, this.parentId});

  final String id;
  final String name;
  final String? parentId;
}

/// What a row of the other app was.
enum FormerKind { expense, income, movedOut, movedIn, lowered, raised }

final class FormerRow {
  const new({
    required this.id,
    required this.kind,
    required this.day,
    required this.accountId,
    required this.amount,
    this.typed,
    this.typedCurrencyCode,
    this.categoryId,
    this.pairId,
    this.text = '',
    this.memo = '',
  });

  final String id;

  /// Null for one that the reader does not know.
  final FormerKind? kind;

  /// As the file writes it.
  final String day;
  final String accountId;

  /// In the currency of the account, above zero, as the file writes it.
  final String amount;

  /// What was typed, where it was in another currency.
  final String? typed;
  final String? typedCurrencyCode;
  final String? categoryId;

  /// The same on the two sides of a transfer.
  final String? pairId;

  /// The short text, and the long one.
  final String text;
  final String memo;
}

enum FormerPace { weekly, everyFourWeeks, monthly, everySixMonths, yearly }

final class FormerRepeat {
  const new({
    required this.id,
    required this.kind,
    required this.pace,
    required this.next,
    required this.accountId,
    required this.amount,
    this.toAccountId,
    this.categoryId,
    this.text = '',
    this.memo = '',
  });

  final String id;
  final FormerKind? kind;

  /// Null for one that the reader does not know: the user sets it.
  final FormerPace? pace;
  final String next;
  final String accountId;
  final String? toAccountId;
  final String amount;
  final String? categoryId;
  final String text;
  final String memo;
}

final _plain = RegExp(r'^-?\d{1,18}(\.\d{1,12})?$');

/// [text] as an amount of [currency], or null when it is none, or holds more
/// decimals than the currency has. Nothing is ever rounded into the ledger.
Money? formerAmount(String text, Currency currency) {
  // Written out in full. A few letters such as "1e999999999" would be a number
  // that fills the memory.
  if (!_plain.hasMatch(text.trim())) return null;
  final value = Decimal.tryParse(text.trim());
  if (value == null) return null;
  final minor = value.shift(currency.storageExponent);
  if (!minor.isInteger || minor.toBigInt().bitLength > 53) return null;
  return Money(minor.toBigInt().toInt(), currency);
}

/// [text] as a day, or null.
Day? formerDay(String text) {
  try {
    return Day.parse(text);
  } on FormatException {
    return null;
  }
}
