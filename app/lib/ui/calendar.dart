import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// A day of the calendar, or null. Its weeks begin on the day the user counts
/// them from (`SET-002`), not on the one of the language.
Future<Day?> pickDay(
  BuildContext context, {
  required Day start,
  required Day last,
  Day? first,
}) async {
  DateTime date(Day day) => DateTime(day.year, day.month, day.day);
  final wanted = first ?? Day(1990, 1, 1);
  // The clock may have been ahead when the first day was written.
  final from = wanted > last ? last : wanted;
  final mode = ValueNotifier(DatePickerEntryMode.calendar);
  final picked = await showDatePicker(
    context: context,
    initialDate: date(
      start < from
          ? from
          : start > last
          ? last
          : start,
    ),
    firstDate: date(from),
    lastDate: date(last),
    helpText: context.texts.calendarTitle,
    onDatePickerModeChange: (now) => mode.value = now,
    builder: (_, calendar) => _OwnWeeks(calendar!, mode: mode),
  );
  return picked == null ? null : dayOf(picked);
}

class _OwnWeeks extends ConsumerWidget {
  const new(this.calendar, {required this.mode});

  final Widget calendar;

  /// The pencil on the calendar changes it: a date can be typed too.
  final ValueListenable<DatePickerEntryMode> mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Localizations.override(
    context: context,
    delegates: [_Weeks(ref.watch(firstWeekdayProvider))],
    child: DatePickerTheme(
      data: DatePickerTheme.of(context).copyWith(
        headerHeadlineStyle: Theme.of(context).textTheme.titleLarge,
        toggleButtonTextStyle: Theme.of(context).textTheme.labelMedium,
        // Low enough for the rows of a phone held sideways.
        weekdayStyle: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(height: 1.3),
        dayStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.3),
      ),
      child: ValueListenableBuilder(
        valueListenable: mode,
        // A row of the calendar has room for no more: beyond that, only the
        // first figure of a day would be seen. What is typed has its room.
        builder: (_, now, calendar) => MediaQuery.withClampedTextScaling(
          maxScaleFactor: now == .calendar ? 1.3 : double.infinity,
          // The style of the title beside a date that is typed, on a phone held
          // sideways: there is room for one line.
          child: Theme(
            data: Theme.of(context).copyWith(
              textTheme: Theme.of(context).textTheme.copyWith(
                headlineSmall: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            child: calendar!,
          ),
        ),
        child: calendar,
      ),
    ),
  );
}

/// The words of the calendar in the language of the app, with another first
/// day of the week.
class _Weeks extends LocalizationsDelegate<MaterialLocalizations> {
  const new(this.weekday);

  /// 1 for Monday to 7 for Sunday.
  final int weekday;

  static const _fr = 'fr'; // not shown: a language
  static const _en = 'en'; // not shown: a language

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == _fr || locale.languageCode == _en;

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    final name = locale.languageCode;
    return SynchronousFuture(
      (name == _fr ? _French.new : _English.new)(
        // Theirs begins on Sunday, with 0.
        firstDayOfWeekIndex: weekday % 7,
        fullYearFormat: DateFormat.y(name),
        compactDateFormat: DateFormat.yMd(name),
        shortDateFormat: DateFormat.yMMMd(name),
        mediumDateFormat: DateFormat.MMMEd(name),
        longDateFormat: DateFormat.yMMMMEEEEd(name),
        yearMonthFormat: DateFormat.yMMMM(name),
        shortMonthDayFormat: DateFormat.MMMd(name),
        decimalFormat: NumberFormat.decimalPattern(name),
        twoDigitZeroPaddedFormat: NumberFormat('00', name),
      ),
    );
  }

  @override
  bool shouldReload(_Weeks old) => old.weekday != weekday;
}

class _French extends MaterialLocalizationFr {
  const new({
    required this.firstDayOfWeekIndex,
    required super.fullYearFormat,
    required super.compactDateFormat,
    required super.shortDateFormat,
    required super.mediumDateFormat,
    required super.longDateFormat,
    required super.yearMonthFormat,
    required super.shortMonthDayFormat,
    required super.decimalFormat,
    required super.twoDigitZeroPaddedFormat,
  });

  @override
  final int firstDayOfWeekIndex;
}

class _English extends MaterialLocalizationEn {
  const new({
    required this.firstDayOfWeekIndex,
    required super.fullYearFormat,
    required super.compactDateFormat,
    required super.shortDateFormat,
    required super.mediumDateFormat,
    required super.longDateFormat,
    required super.yearMonthFormat,
    required super.shortMonthDayFormat,
    required super.decimalFormat,
    required super.twoDigitZeroPaddedFormat,
  });

  @override
  final int firstDayOfWeekIndex;
}
