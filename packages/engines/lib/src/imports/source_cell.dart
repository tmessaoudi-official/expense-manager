import 'package:decimal/decimal.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// One field of a file, as the file holds it.
sealed class SourceCell {
  const new();

  String get text;
  bool get isEmpty => text.trim().isEmpty;
}

final class TextCell extends SourceCell {
  const new(this.text);

  @override
  final String text;
}

/// A number of Excel, as it is stored: never read through a `double`.
final class NumberCell extends SourceCell {
  const new(this.text);

  @override
  final String text;
}

/// A date of Excel.
final class DayCell extends SourceCell {
  const new(this.day);

  final Day day;

  @override
  String get text => '$day';
}

/// A row and its number in the file, from 1.
typedef SourceRow = ({int line, List<SourceCell> cells});

final _stored = RegExp(
  r'^[+-]?(?:\d{1,30}(?:\.\d{0,40})?|\.\d{1,40})(?:[eE][+-]?\d{1,3})?$',
);

/// The noise of Excel is beyond this many decimals (`ENG-015` rule 8).
const _excelDecimals = 6;

/// The amount a number cell stores as [stored]. Null when it has more decimals
/// than [currency], or is no number.
Money? moneyOfExcel(String stored, Currency currency) {
  if (!_stored.hasMatch(stored)) return null;
  final minor = Decimal.parse(stored)
      .round(scale: _excelDecimals)
      .shift(currency.storageExponent);
  if (!minor.isInteger || minor.toBigInt().bitLength > 62) return null;
  return Money(checkedInt(minor.toBigInt()), currency);
}

/// The last day Excel knows, 31 December 9999, in the system of 1900.
const _lastDay = 2958465;

/// The day a cell of dates stores as [stored]; its hour is left out. Null when
/// it cannot be one.
Day? dayOfExcel(String stored, {required bool from1904}) {
  if (!_stored.hasMatch(stored)) return null;
  final number = Decimal.parse(stored).floor().toBigInt();
  if (number.isNegative || number > BigInt.from(_lastDay)) return null;
  final count = number.toInt();
  if (from1904) return Day(1904, 1, 1).addDays(count);
  // Excel holds 1900 for a leap year: its day 60 never was.
  if (count == 0 || count == 60) return null;
  return Day(1899, 12, count < 60 ? 31 : 30).addDays(count);
}

const _time =
    r'(?:[T ]\d{1,2}[:h]\d{2}(?::\d{2}(?:[.,]\d+)?)?(?:Z|[+-]\d{2}:?\d{2})?)?';
final _yearLast = RegExp(
  r'^(\d{1,2})([/.\- ])(\d{1,2})\2(\d{4}|\d{2})'
  '$_time\$',
);
final _yearAhead = RegExp(
  r'^(\d{4})([/.\-]?)(\d{2})\2(\d{2})'
  '$_time\$',
);

/// The order of day, month and year in a column of dates.
enum DayOrder {
  dayFirst('dd/MM/yyyy'),
  monthFirst('MM/dd/yyyy'),
  yearFirst('yyyy-MM-dd');

  new(this.pattern);

  /// As `ImportProfile.date_format` keeps it. It stands for the order: what
  /// separates the three may differ.
  final String pattern;

  /// The day written in [text], with or without an hour after it.
  Day? read(String text) {
    final isAhead = this == DayOrder.yearFirst;
    final match = (isAhead ? _yearAhead : _yearLast).firstMatch(text.trim());
    if (match == null) return null;
    final [one, two, three] = [
      for (final group in [1, 3, 4]) int.parse(match[group]!),
    ];
    final (year, month, day) = switch (this) {
      DayOrder.dayFirst => (three, two, one),
      DayOrder.monthFirst => (three, one, two),
      DayOrder.yearFirst => (one, two, three),
    };
    final whole = year < 100 ? 2000 + year : year; // not money: a year
    final found = Day(whole, month, day);
    // 31 February would become 3 March.
    return found.month == month && found.day == day ? found : null;
  }
}
