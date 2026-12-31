import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/hijri.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/hijri.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

extension ZakatWords on BuildContext {
  /// "14 mars 2027", with its year whatever the day.
  String wholeDay(Day day) => DateFormat.yMMMMd(language)
      .format(DateTime(day.year, day.month, day.day))
      .replaceFirst(RegExp(r'\b1\b'), day.day == 1 ? texts.firstOfMonth : '1');

  /// The same with its Hijri date. Here it is shown to all: the year of zakat
  /// is counted in it.
  String bothDays(WidgetRef ref, Day day) {
    final date = ref.watch(hijriCalendarProvider).dateOf(day);
    if (date == null) return wholeDay(day);
    final isArabic = ref.watch(isHijriArabicProvider);
    // Between two brackets it is too long for one line of large text.
    final said = hijri(date, isArabic: isArabic).replaceAll('\u00a0', ' ');
    return '${wholeDay(day)} ($said)';
  }

  /// "euro, dollar des États-Unis".
  String currencyNames(Iterable<String> codes) =>
      [for (final code in codes) currencyInside(Currency.of(code))].join(', ');
}
