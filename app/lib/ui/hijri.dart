import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/hijri.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// In a line that goes from left to right, the day would stand on the wrong
/// side of the year without marks around them.
String _apart(String arabic) => '\u2067$arabic\u2069';

extension HijriWords on BuildContext {
  String _name(int month) => switch (month) {
    1 => texts.hijri1,
    2 => texts.hijri2,
    3 => texts.hijri3,
    4 => texts.hijri4,
    5 => texts.hijri5,
    6 => texts.hijri6,
    7 => texts.hijri7,
    8 => texts.hijri8,
    9 => texts.hijri9,
    10 => texts.hijri10,
    11 => texts.hijri11,
    _ => texts.hijri12,
  };

  String _arabic(int month) => switch (month) {
    1 => texts.hijriArabic1,
    2 => texts.hijriArabic2,
    3 => texts.hijriArabic3,
    4 => texts.hijriArabic4,
    5 => texts.hijriArabic5,
    6 => texts.hijriArabic6,
    7 => texts.hijriArabic7,
    8 => texts.hijriArabic8,
    9 => texts.hijriArabic9,
    10 => texts.hijriArabic10,
    11 => texts.hijriArabic11,
    _ => texts.hijriArabic12,
  };

  /// "rajab 1448", or "رجب 1448".
  String hijriMonth(HijriMonth of, {required bool isArabic}) => isArabic
      ? _apart('${_arabic(of.month)} ${of.year}')
      : texts.hijriMonthOf(_name(of.month), '${of.year}');

  /// "12 rajab 1448", or "12 رجب 1448".
  String hijri(HijriDate date, {required bool isArabic}) {
    final HijriDate(:day, :month) = date;
    return isArabic
        ? _apart('$day ${_arabic(month.month)} ${month.year}')
              .replaceAll(' ', '\u00a0')
        : texts.hijriDate(
            day == 1 ? texts.firstOfMonth : '$day',
            _name(month.month),
            '${month.year}',
          );
  }
}

/// [day] in the Hijri calendar, or nothing when the user wants none.
String? hijriOf(BuildContext context, WidgetRef ref, Day day) =>
    ref.watch(datesShownProvider) == .usual
    ? null
    : _hijri(
        context,
        ref.watch(hijriCalendarProvider),
        day,
        isArabic: ref.watch(isHijriArabicProvider),
      );

String? _hijri(
  BuildContext context,
  HijriCalendar calendar,
  Day day, {
  required bool isArabic,
}) {
  final date = calendar.dateOf(day);
  return date == null ? null : context.hijri(date, isArabic: isArabic);
}

/// The dates above the entries of [day]: what is said first, and the Hijri
/// date that stands beside it.
({String first, String? beside}) datesOf(
  BuildContext context,
  Day day, {
  required Day today,
  required HijriCalendar calendar,
  required DatesShown shown,
  required bool isArabic,
}) {
  final hijri = shown == .usual
      ? null
      : _hijri(context, calendar, day, isArabic: isArabic);
  // A day out of the reach of that calendar keeps the usual date.
  if (hijri == null) {
    return (first: context.day(day, today: today), beside: null);
  }
  if (shown == .both) {
    return (first: context.dayAndDate(day, today: today), beside: hijri);
  }
  final date = context.texts.weekdayAndDate(
    context.weekday(day.weekday),
    hijri,
  );
  return (first: context.withWord(day, date, today: today), beside: null);
}

/// A Hijri date in grey, for beside the one of every day.
class HijriText extends StatelessWidget {
  const new(this.date, {super.key});

  /// Nothing is shown without one.
  final String? date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return switch (date) {
      final said? => Text(
        said,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      null => const SizedBox.shrink(),
    };
  }
}
