import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The days to keep: a period that is often wanted, or a first and a last day.
class PeriodChips extends ConsumerWidget {
  const new({
    required this.from,
    required this.to,
    required this.onChanged,
    super.key,
  });

  final Day? from;
  final Day? to;
  final void Function(Day? from, Day? to) onChanged;

  Future<void> _pick(
    BuildContext context,
    Day today,
    Day? now,
    ValueChanged<Day> onPicked,
  ) async {
    final day = now ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(day.year, day.month, day.day),
      firstDate: DateTime(1990),
      lastDate: DateTime(today.year + 5, 12, 31),
    );
    if (picked != null && context.mounted) onPicked(dayOf(picked));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Chips(
          children: [
            for (final (name, first, last) in [
              (
                texts.periodMonth,
                Day(today.year, today.month, 1),
                Day(today.year, today.month + 1, 0),
              ),
              (
                texts.periodLastMonth,
                Day(today.year, today.month - 1, 1),
                Day(today.year, today.month, 0),
              ),
              (
                texts.periodYear,
                Day(today.year, 1, 1),
                Day(today.year, 12, 31),
              ),
            ])
              ChoiceChip(
                showCheckmark: false,
                label: ChipText(name),
                selected: from == first && to == last,
                onSelected: (isOn) =>
                    isOn ? onChanged(first, last) : onChanged(null, null),
              ),
          ],
        ),
        Chips(
          children: [
            for (final (day, unset, set, change) in [
              (
                from,
                texts.dayFirst,
                texts.daysSince,
                (Day? day) => onChanged(day, to),
              ),
              (
                to,
                texts.dayLast,
                texts.daysUntil,
                (Day? day) => onChanged(from, day),
              ),
            ])
              InputChip(
                avatar: const Icon(Icons.event_outlined, size: 18),
                label: ChipText(
                  day == null
                      ? unset
                      : set(context.dayInside(day, today: today)),
                ),
                deleteButtonTooltipMessage: texts.removeFilter(unset),
                onDeleted: day == null ? null : () => change(null),
                onPressed: () => _pick(context, today, day, change),
              ),
          ],
        ),
      ],
    );
  }
}
