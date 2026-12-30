import 'dart:async';

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/reminders/reminder_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// At the top of the first page: what a reminder was about, when it may never
/// have been seen and there is still something to do (`OBL-003` acceptance 3).
class MissedCard extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<MissedCard> createState() => _MissedCardState();
}

class _MissedCardState extends ConsumerState<MissedCard> {
  static const _few = 3;

  bool _showsAll = false;

  Future<void> _close(List<MissedReminder> all) => tryToSave(
    context,
    () => ref.read(storeProvider).reminders.close([
      for (final one in all) ...one.ids,
    ], now: ref.read(clockProvider)().toUtc()),
  );

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final asked = ref.watch(askedProvider);
    final all = [
      for (final one
          in ref.watch(missedRemindersProvider).value ??
              const <MissedReminder>[])
        // What is to be checked has a card of its own.
        if (!asked.any(
          (check) =>
              switch (one.of) {
                AboutSeries(:final of) => of.id == check.of.id,
                _ => false,
              } &&
              one.about == check.check.date.day,
        ))
          one,
    ];
    if (all.isEmpty) return const SizedBox.shrink();
    final shown = _showsAll ? all : all.take(_few);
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
                texts.missedTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          for (final one in shown)
            ReminderTile(kind: one.kind, about: one.about, of: one.of),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Wrap(
              alignment: WrapAlignment.end,
              children: [
                if (shown.length < all.length)
                  TextButton(
                    onPressed: () => setState(() => _showsAll = true),
                    child: Text(texts.missedOthers(all.length - shown.length)),
                  ),
                TextButton(
                  onPressed: () => unawaited(_close(all)),
                  child: Text(texts.missedClose),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
