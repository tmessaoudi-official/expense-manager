import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/reminders/reminder_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// A reminder of [kind] about [about], as a line that opens what it is about.
class ReminderTile extends ConsumerWidget {
  const new({
    required this.kind,
    required this.about,
    required this.of,
    super.key,
  });

  final ReminderKind kind;
  final Day about;
  final Followed of;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final date = switch (kind) {
      .due || .missed => of.dates.where((one) => one.day == about).firstOrNull,
      .trialEnds || .lastDay || .plannedEnd => null,
    };
    return LedgerTile(
      leading: pictureOfSeries(
        of,
        ref.watch(categoriesProvider).value ?? const [],
      ),
      title: context.seriesName(
        of,
        ref.watch(accountsProvider).value ?? const [],
      ),
      subtitle: ReminderWords.onScreen(texts).bodyOf(kind, about, of),
      money: switch (date) {
        final date? when of.isIncome => date.price,
        final date? when of.facts.kind == .transfer => date.price,
        final date? => -date.price,
        null => null,
      },
      withSign: of.isIncome,
      onTap: () => date == null
          ? openPage(context, SeriesScreen(of.id))
          : openDate(context, ref, (of: of, date: date), withSeries: true),
    );
  }
}
