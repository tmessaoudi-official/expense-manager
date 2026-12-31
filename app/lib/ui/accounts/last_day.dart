import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart';

/// The last day on which an amount can be used (`LED-015`): from [first] on, or
/// null when the calendar is closed.
Future<Day?> pickLastDay(
  BuildContext context, {
  required Day? day,
  required Day first,
  required Day today,
}) => pickDay(
  context,
  // Most last a year.
  start: day ?? today.addDays(365),
  first: first,
  last: Day(today.year + 20, 12, 31),
);

/// "Valid until 30 June 2027", or that it can be used on any day.
extension LastDayWords on BuildContext {
  String lastDay(Day? day, {required Day today}) => day == null
      ? texts.noLastDay
      : toBeginningOfSentenceCase(
          texts.validUntil(dayInside(day, today: today)),
        );
}

/// The last day of use of an amount, in a form. It can be taken away.
class LastDayTile extends ConsumerWidget {
  const new({
    required this.title,
    required this.day,
    required this.first,
    required this.onChanged,
    super.key,
  });

  final String title;
  final Day? day;
  final Day first;
  final ValueChanged<Day?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(context.lastDay(day, today: today)),
      trailing: day == null
          ? const Icon(Icons.chevron_right)
          : IconButton(
              tooltip: context.texts.removeLastDay,
              icon: const Icon(Icons.close),
              onPressed: () => onChanged(null),
            ),
      onTap: () async {
        final picked = await pickLastDay(
          context,
          day: day,
          first: first,
          today: today,
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}

/// The same as a chip, in the form of an entry.
class LastDayChip extends ConsumerWidget {
  const new({
    required this.day,
    required this.first,
    required this.onChanged,
    this.isFixed = false,
    super.key,
  });

  final Day? day;
  final Day first;
  final ValueChanged<Day?> onChanged;

  /// It names an amount that has passed: another day would be another one.
  final bool isFixed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return InputChip(
      avatar: const Icon(Icons.hourglass_bottom_outlined, size: 18),
      label: ChipText(context.lastDay(day, today: today)),
      deleteButtonTooltipMessage: context.texts.removeLastDay,
      onDeleted: day == null ? null : () => onChanged(null),
      onPressed: isFixed
          ? null
          : () async {
              final picked = await pickLastDay(
                context,
                day: day,
                first: first,
                today: today,
              );
              if (picked != null) onChanged(picked);
            },
    );
  }
}
