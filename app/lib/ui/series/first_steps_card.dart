import 'dart:async';

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/moving/moving_desk.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/moving/moving_screen.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What a new ledger still lacks to tell what is coming (`SET-001`): the next
/// income, and up to three bills. Each can be left out, and all of it hidden.
class FirstStepsCard extends ConsumerWidget {
  const new({super.key});

  static const _bills = 3;

  Future<void> _hide(BuildContext context, WidgetRef ref) async {
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final settings = ref.read(storeProvider).settings;
    final now = ref.read(clockProvider)().toUtc();
    final isDone = await tryToSave(
      context,
      () => putFirstStepsAway(settings, now: now),
    );
    if (!isDone) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.firstStepsHidden,
      onUndo: () => settings.forget(.firstStepsPutAway),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final read = ref.watch(seriesProvider);
    // What cannot be read is not said to be missing.
    if (read.hasError || settings.hasError) return const SizedBox.shrink();
    final (all, kept) = (read.value, settings.value);
    if (all == null ||
        kept == null ||
        kept.containsKey(SettingKey.firstStepsPutAway)) {
      return const SizedBox.shrink();
    }
    final hasIncome = all.any((of) => of.isIncome);
    final bills = all.where((of) => of.isContract).length;
    if (hasIncome && bills >= _bills) return const SizedBox.shrink();
    return Card.filled(
      margin: const EdgeInsets.only(bottom: 16),
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      semanticContainer: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Semantics(
              header: true,
              child: WholeWords(
                texts.firstSteps,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          if (!hasIncome)
            LedgerTile(
              leading: const Icon(Icons.south_west),
              title: texts.firstIncome,
              subtitle: texts.firstIncomeWhy,
              onTap: () => openSeriesForm(context, kind: .income),
            ),
          if (bills < _bills)
            LedgerTile(
              leading: const Icon(Icons.event_repeat),
              title: texts.firstBills,
              subtitle: bills == 0
                  ? texts.firstBillsWhy
                  : texts.firstBillsSome(bills, _bills),
              onTap: () => openSeriesForm(context),
            ),
          if (ref.watch(movingRecordProvider) case AsyncData(value: null))
            LedgerTile(
              leading: const Icon(Icons.move_to_inbox_outlined),
              title: texts.movingTitle,
              subtitle: texts.movingNote,
              onTap: () => openPage(context, const MovingScreen()),
            ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton(
                onPressed: () => unawaited(_hide(context, ref)),
                child: Text(texts.firstStepsHide),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
