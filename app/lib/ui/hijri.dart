import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/hijri.dart';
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
String? hijriOf(BuildContext context, WidgetRef ref, Day day) {
  if (!ref.watch(showsHijriProvider)) return null;
  final date = ref.watch(hijriCalendarProvider).dateOf(day);
  return date == null ? null : context.hijri(date);
}

/// The Hijri date of [day], in grey, for beside the one of every day.
class HijriText extends ConsumerWidget {
  const new(this.day, {super.key});

  final Day day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return switch (hijriOf(context, ref, day)) {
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
