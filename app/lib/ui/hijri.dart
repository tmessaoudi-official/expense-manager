import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/hijri.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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

  /// "rajab 1448".
  String hijriMonth(HijriMonth of) =>
      texts.hijriMonthOf(_name(of.month), '${of.year}');

  /// "12 rajab 1448".
  String hijri(HijriDate date) => texts.hijriDate(
    date.day == 1 ? texts.firstOfMonth : '${date.day}',
    _name(date.month.month),
    '${date.month.year}',
  );
}

/// [day] in the Hijri calendar, or nothing when the user wants none.
String? hijriOf(BuildContext context, WidgetRef ref, Day day) =>
    ref.watch(datesShownProvider) == .usual
    ? null
    : _hijri(context, ref.watch(hijriCalendarProvider), day);

String? _hijri(BuildContext context, HijriCalendar calendar, Day day) {
  final date = calendar.dateOf(day);
  return date == null ? null : context.hijri(date);
}

/// The dates above the entries of [day]: what is said first, and the Hijri
/// date that stands beside it.
({String first, String? beside}) datesOf(
  BuildContext context,
  Day day, {
  required Day today,
  required HijriCalendar calendar,
  required DatesShown shown,
}) {
  final hijri = shown == .usual ? null : _hijri(context, calendar, day);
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
