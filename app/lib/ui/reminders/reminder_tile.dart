import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/reminders/reminder_words.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/check_screen.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/foresight/shortfall_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:expense_manager/ui/zakat/zakat_screen.dart';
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
  final ReminderSubject of;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (of) {
    AboutSeries(:final of) => _ofSeries(context, ref, of),
    AboutLastDay(of: LimitedToday(:final account)) => LedgerTile(
      leading: LookBadge(
        icon: accountIcon(account.type),
        colour: LookColour.blue,
      ),
      title: account.title,
      subtitle: ReminderWords.onScreen(context.texts).bodyOf(kind, about, of),
      money: (of as AboutLastDay).leftUntil(about),
      onTap: () => openPage(context, AccountScreen(account.id!)),
    ),
    AboutCardUse(of: UsedCard(:final account)) => LedgerTile(
      leading: LookBadge(
        icon: accountIcon(account.type),
        colour: LookColour.blue,
      ),
      title: account.title,
      subtitle: ReminderWords.onScreen(context.texts).bodyOf(kind, about, of),
      onTap: () => openPage(context, AccountScreen(account.id!)),
    ),
    AboutLimit(:final category) => LedgerTile(
      leading: LookBadge(
        icon: LookIcon.of(category.icon),
        colour: LookColour.of(category.colour),
      ),
      title: category.nameIn(context.language),
      subtitle: ReminderWords.onScreen(context.texts).bodyOf(kind, about, of),
      onTap: () => openPage(context, const BudgetScreen()),
    ),
    AboutShortfall(:final currency) => LedgerTile(
      leading: const Icon(Icons.error_outline),
      title: context.currencyName(currency),
      subtitle: ReminderWords.onScreen(context.texts).bodyOf(kind, about, of),
      onTap: () => openPage(context, ShortfallScreen(currency)),
    ),
    AboutLunarYear() => LedgerTile(
      leading: const Icon(Icons.dark_mode_outlined),
      title: context.texts.reminderLunar,
      subtitle: ReminderWords.onScreen(context.texts).bodyOf(kind, about, of),
      onTap: () => openPage(context, const ZakatScreen()),
    ),
    AboutAccountsToCheck() => LedgerTile(
      leading: const Icon(Icons.fact_check_outlined),
      title: context.texts.reminderAccounts,
      subtitle: ReminderWords.onScreen(context.texts).bodyOf(kind, about, of),
      onTap: () => openPage(context, const CheckScreen()),
    ),
  };

  Widget _ofSeries(BuildContext context, WidgetRef ref, Followed of) {
    final texts = context.texts;
    final date = switch (kind) {
      .due ||
      .missed ||
      .check => of.dates.where((one) => one.day == about).firstOrNull,
      _ => null,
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
      subtitle: ReminderWords.onScreen(texts).bodyOf(kind, about, this.of),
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
