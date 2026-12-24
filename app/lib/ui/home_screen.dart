import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/accounts/account_form.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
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
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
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
                for (final held in accounts)
                  if (!held.account.isArchived &&
                      held.balance.currency.code == pocket.currency.code)
                    AccountTile(held),
                const SizedBox(height: 8),
              ],
            ),
          ),
      ],
    );
  }
}
