import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/hijri.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/hijri.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// Whether Hijri dates are shown, and when each month starts (`SET-006`).
class HijriScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<HijriScreen> createState() => _HijriScreenState();
}

class _HijriScreenState extends ConsumerState<HijriScreen> {
  static const _step = 12;

  /// How many months are listed before the current one, and after it.
  int _before = 1;
  int _after = _step;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final shown = ref.watch(datesShownProvider);
    final today = ref.watch(todayProvider);
    final calendar = ref.watch(hijriCalendarProvider);
    final isArabic = ref.watch(isHijriArabicProvider);
    final now = calendar.dateOf(today)!.month;
    const oldest = HijriMonth(1, 1);
    final months = [now];
    while (months.length <= _before && months.first > oldest) {
      months.insert(0, months.first.before);
    }
    for (var i = 0; i < _after; i++) {
      months.add(months.last.after);
    }
    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: child,
    );
    Widget more(String name, VoidCallback show) => padded(
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(onPressed: show, child: Text(name)),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.hijriTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            RadioGroup<DatesShown>(
              groupValue: shown,
              onChanged: (one) =>
                  tryToSave(context, () => showDates(ref, one!)),
              child: Column(
                children: [
                  for (final one in DatesShown.values)
                    RadioListTile(
                      value: one,
                      title: Text(switch (one) {
                        DatesShown.both => texts.datesBoth,
                        DatesShown.usual => texts.datesUsual,
                        DatesShown.hijri => texts.datesHijri,
                      }),
                      subtitle: Text(
                        _example(
                          datesOf(
                            context,
                            today,
                            today: today,
                            calendar: calendar,
                            shown: one,
                            isArabic: isArabic,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (shown == .hijri) ...[
              padded(Text(texts.datesHijriNote)),
              const SizedBox(height: 12),
            ],
            SwitchListTile(
              title: Text(texts.hijriArabic),
              subtitle: Text(
                context.hijri(calendar.dateOf(today)!, isArabic: true),
              ),
              value: isArabic,
              onChanged: (isOn) =>
                  tryToSave(context, () => writeHijriInArabic(ref, isOn: isOn)),
            ),
            // Zakat is counted in that calendar, and shows it to all.
            if (shown == .usual) padded(Text(texts.hijriOnlyZakat)),
            if (shown != .usual) ...[
              padded(Text(texts.hijriNote)),
              padded(FormTitle(texts.hijriMonths)),
              if (months.first > oldest)
                more(
                  texts.hijriEarlier,
                  () => setState(() => _before += _step),
                ),
              for (final month in months)
                LedgerTile(
                  key: ValueKey(month),
                  title: toBeginningOfSentenceCase(
                    context.hijriMonth(month, isArabic: isArabic),
                  ),
                  subtitle: [
                    if (month == now) texts.hijriNow,
                    context.dayAlone(calendar.startOf(month)),
                    ?_shift(context, calendar, month),
                  ].join(' · '),
                  onTap: () =>
                      unawaited(showSheet<void>(context, _StartSheet(month))),
                ),
              more(texts.hijriLater, () => setState(() => _after += _step)),
            ],
          ],
        ),
      ),
    );
  }

  /// What that choice gives for today.
  String _example(({String first, String? beside}) dates) =>
      [dates.first, ?dates.beside].join(' · ');

  /// Null when the month starts where it is calculated.
  String? _shift(
    BuildContext context,
    HijriCalendar calendar,
    HijriMonth month,
  ) {
    final shift = calendar.shiftOf(month);
    if (shift == 0) return null;
    final said = context.shiftOfMonth(shift);
    return calendar.moveOf(month) == 0
        ? context.texts.hijriFollows(said)
        : context.texts.hijriMoved(said);
  }
}

extension on BuildContext {
  /// "lundi 8 février 2027".
  String dayAlone(Day day) => DateFormat.yMMMMEEEEd(language)
      .format(DateTime(day.year, day.month, day.day))
      .replaceFirst(RegExp(r'\b1\b'), day.day == 1 ? texts.firstOfMonth : '1');

  String shiftOfMonth(int days) =>
      days < 0 ? texts.hijriSooner(-days) : texts.hijriAfter(days);
}

/// The days on which a month can start.
class _StartSheet extends ConsumerWidget {
  const new(this.month);

  final HijriMonth month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final calendar = ref.watch(hijriCalendarProvider);
    final isArabic = ref.watch(isHijriArabicProvider);
    const plain = HijriCalendar();
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(
          toBeginningOfSentenceCase(
            context.hijriMonth(month, isArabic: isArabic),
          ),
          more: texts.hijriNote,
        ),
        RadioGroup<int>(
          groupValue: calendar.moveOf(month),
          onChanged: (days) async {
            final close = closing(context);
            final isDone = await tryToSave(
              context,
              () => moveHijri(ref, month, days!),
            );
            if (isDone) close();
          },
          child: Column(
            children: [
              for (
                var days = -HijriCalendar.farthest;
                days <= HijriCalendar.farthest;
                days++
              )
                if (calendar.moving(month, days) case final moved?)
                  RadioListTile(
                    value: days,
                    title: Text(
                      toBeginningOfSentenceCase(
                        context.dayAlone(moved.startOf(month)),
                      ),
                    ),
                    subtitle: Text(
                      days == 0 ? texts.hijriLeft : context.shiftOfMonth(days),
                    ),
                  )
                else
                  RadioListTile(
                    value: days,
                    enabled: false,
                    title: Text(
                      toBeginningOfSentenceCase(
                        context.dayAlone(plain.startOf(month).addDays(days)),
                      ),
                    ),
                    subtitle: Text(
                      texts.hijriNoRoom,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
