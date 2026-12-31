import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/months.dart';
import 'package:expense_manager/ui/accounts/account_form.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/backup/drive_screen.dart';
import 'package:expense_manager/ui/budget/limits_card.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/insights_card.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/month/month_screen.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:expense_manager/ui/reminders/missed_card.dart';
import 'package:expense_manager/ui/series/first_steps_card.dart';
import 'package:expense_manager/ui/series/series_lists.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// One card for each pocket (`SCR-002`). What can be spent before the next
/// income comes with the forecast.
class HomeView extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final all = ref.watch(accountsProvider);
    if (all.hasError) return Message(sentence: texts.notRead);
    final accounts = all.value;
    if (accounts == null) return const SizedBox.shrink();
    final pockets = pocketsOf(statesOf(accounts));
    if (pockets.isEmpty) {
      return Message(
        sentence: texts.homeEmpty,
        actions: [
          FilledButton(
            onPressed: () => openAccountForm(context),
            child: Text(texts.homeEmptyAction),
          ),
          TextButton(
            onPressed: () => unawaited(openBackup(context, ref)),
            child: Text(texts.haveBackup),
          ),
        ],
      );
    }
    final month = Month.of(ref.watch(todayProvider));
    final months = ref.watch(monthsProvider((first: month, last: month))).value;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const MissedCard(),
        const LimitsCard(),
        for (final pocket in pockets)
          Card.filled(
            margin: const EdgeInsets.only(bottom: 16),
            color: theme.colorScheme.surfaceContainerLow,
            clipBehavior: Clip.antiAlias,
            // The figure is read apart from the accounts under it.
            semanticContainer: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Semantics(
                    container: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          texts.pocketSpendable(
                            context.currencyName(pocket.currency),
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          child: MoneyText(
                            pocket.spendable,
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (pocket.total != pocket.spendable)
                          Text(
                            accounts.any(
                                  (held) =>
                                      !held.account.isArchived &&
                                      held.balance.currency.code ==
                                          pocket.currency.code &&
                                      held.account.convertibility ==
                                          Convertibility.blocked,
                                )
                                ? texts.pocketTotalBlocked(
                                    context.money(pocket.total),
                                  )
                                : texts.pocketTotal(
                                    context.money(pocket.total),
                                  ),
                            style: theme.textTheme.bodyMedium,
                          ),
                        if (pocket.hasLocalOnly)
                          Text(
                            pocket.isLocalOnly
                                ? texts.pocketAllLocalOnly
                                : texts.pocketLocalOnly,
                            style: theme.textTheme.bodyMedium,
                          ),
                        for (final doubt in doubtsOf(texts, [
                          for (final held in accounts)
                            if (!held.account.isArchived &&
                                held.balance.currency.code ==
                                    pocket.currency.code)
                              held,
                        ]))
                          Text(doubt, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
                if (months?.results[(month, pocket.currency.code)]
                    case final result?)
                  LedgerTile(
                    leading: const Icon(Icons.bar_chart),
                    title: texts.monthSoFar(context.monthName(month)),
                    subtitle: result.unknown > 0
                        ? texts.holdsUnconverted(result.unknown)
                        : null,
                    money: result.all.difference,
                    withSign: true,
                    onTap: () => openPage(context, const MonthScreen()),
                  ),
                if (!ref.watch(quietKindsProvider).contains(InsightKind.week))
                  DueSoonTile(currency: pocket.currency.code),
                for (final held in accounts)
                  if (!held.account.isArchived &&
                      held.balance.currency.code == pocket.currency.code)
                    AccountTile(held),
                const SizedBox(height: 8),
              ],
            ),
          ),
        const FirstStepsCard(),
        const InsightsCard(),
      ],
    );
  }
}
