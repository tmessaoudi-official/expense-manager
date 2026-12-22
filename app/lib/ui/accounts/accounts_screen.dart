import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/account_form.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The accounts, one list for each currency (`SCR-009`).
class AccountsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final all = ref.watch(accountsProvider);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.accountsTitle),
        actions: [
          IconButton(
            tooltip: texts.accountNew,
            icon: const Icon(Icons.add),
            onPressed: () => openAccountForm(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (all) {
        AsyncValue(:final value?) when value.isEmpty => Message(
          sentence: texts.homeEmpty,
          actions: [
            FilledButton(
              onPressed: () => openAccountForm(context),
              child: Text(texts.homeEmptyAction),
            ),
          ],
        ),
        AsyncValue(:final value?) => _List(value),
        AsyncValue(hasError: true) => Message(sentence: texts.notRead),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _List extends ConsumerWidget {
  const new(this.all);

  final List<AccountBalance> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final open = [
      for (final held in all)
        if (!held.account.isArchived) held,
    ];
    final archived = [
      for (final held in all)
        if (held.account.isArchived) held,
    ];
    final pockets = pocketsOf(statesOf(open));
    List<AccountBalance> of(Pocket pocket) => [
      for (final held in open)
        if (held.balance.currency.code == pocket.currency.code) held,
    ];
    return CustomScrollView(
      slivers: [
        for (final pocket in pockets) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 16,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      context.currencyName(pocket.currency),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  MoneyText(pocket.total, style: theme.textTheme.titleSmall),
                ],
              ),
            ),
          ),
          SliverReorderableList(
            itemCount: of(pocket).length,
            itemBuilder: (context, index) {
              final held = of(pocket)[index];
              return ReorderableDelayedDragStartListener(
                key: ValueKey(held.account.id),
                index: index,
                child: AccountTile(held),
              );
            },
            onReorderItem: (from, to) {
              final moved = of(pocket);
              moved.insert(to, moved.removeAt(from));
              final ids = [
                for (final other in pockets)
                  for (final held in other == pocket ? moved : of(other))
                    held.account.id!,
              ];
              unawaited(
                tryToSave(
                  context,
                  () => ref
                      .read(storeProvider)
                      .accounts
                      .reorder(ids, ref.read(changeProvider)()),
                ),
              );
            },
          ),
        ],
        if (archived.isNotEmpty)
          SliverToBoxAdapter(
            child: ExpansionTile(
              title: Text(texts.accountsArchived),
              shape: const Border(),
              children: [for (final held in archived) AccountTile(held)],
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class AccountTile extends StatelessWidget {
  const new(this.held, {super.key});

  final AccountBalance held;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final AccountBalance(:account, :balance) = held;
    return LedgerTile(
      leading: LookBadge(
        icon: accountIcon(account.type),
        colour: LookColour.blue,
      ),
      title: account.name,
      subtitle: [
        if (!account.isOpeningKnown)
          texts.accountOpeningNotSet
        else
          accountTypeName(texts, account.type),
        if (account.convertibility == Convertibility.localOnly) texts.localOnly,
      ].join(' · '),
      money: balance,
      onTap: () => openPage(context, AccountScreen(account.id!)),
    );
  }
}

/// One account and everything that touched it.
class AccountScreen extends ConsumerWidget {
  const new(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final held = ref
        .watch(accountsProvider)
        .value
        ?.where((held) => held.account.id == id)
        .firstOrNull;
    if (held == null) return Scaffold(appBar: AppBar());
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(held.account.name),
        actions: [
          IconButton(
            tooltip: texts.accountEdit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => openAccountForm(context, held.account),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: EntryListView(
        accountId: id,
        header: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                child: MoneyText(
                  held.balance,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              if (!held.account.isOpeningKnown)
                TextButton(
                  onPressed: () => openAccountForm(context, held.account),
                  child: Text(texts.accountOpeningSet),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
