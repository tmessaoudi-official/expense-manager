import 'dart:async';

import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/ledger/health.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/backup/backup_words.dart';
import 'package:expense_manager/ui/backup/restore_screen.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Whether the ledger holds together, and where it does not (`TRU-007`). It
/// shows, and repairs nothing.
class HealthScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final health = ref.watch(healthProvider);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.healthTitle),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: switch (health.value) {
          _ when health.hasError => Message(sentence: texts.notRead),
          null => const SizedBox.shrink(),
          (count: 0, first: _) => Message(
            sentence: texts.healthFine,
            more: texts.healthDaily,
          ),
          (:final count, :final first) => _Findings(count, first),
        },
      ),
    );
  }
}

class _Findings extends ConsumerWidget {
  const new(this.count, this.first);

  final int count;
  final List<Finding> first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final names = {
      for (final held
          in ref.watch(accountsProvider).value ?? <AccountBalance>[])
        held.account.id: held.account.title,
    };
    const sides = EdgeInsets.symmetric(horizontal: 16);
    final rows = <Widget>[
      Padding(
        padding: sides,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              child: Headline(texts.healthFound(count)),
            ),
            const SizedBox(height: 12),
            Text(texts.healthNoRepair),
            if (ref.watch(lastBackupProvider) case final last?) ...[
              const SizedBox(height: 12),
              Text(texts.healthRestore(context.instant(last.at))),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => unawaited(pickBackup(context, ref)),
                  child: Text(texts.restoreTitle),
                ),
              ),
            ],
          ],
        ),
      ),
      for (final (index, one) in first.indexed) ...[
        if (index == 0 || first[index - 1].broken != one.broken)
          Padding(
            padding: sides,
            child: FormTitle(switch (one.broken) {
              .partsAddUp => texts.healthParts,
              .accountCurrency => texts.healthCurrency,
              .twoLegs => texts.healthTransfer,
              .noRateNoAmount => texts.healthRate,
              .countableCurrency => texts.healthCountable,
            }),
          ),
        for (final entry in one.entries) EntryTile(entry),
        if (names[one.accountId] case final name?)
          LedgerTile(
            leading: const Icon(Icons.account_balance_outlined),
            title: name,
            onTap: () => openPage(context, const AccountsScreen()),
          ),
      ],
      if (count > first.length)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(texts.healthMore(count - first.length)),
        ),
    ];
    return ListView.builder(
      // The undo does not cover the last line.
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 96),
      itemCount: rows.length,
      itemBuilder: (context, index) => rows[index],
    );
  }
}
