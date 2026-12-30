import 'dart:async';

import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/foresight/afford_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/insight_open.dart';
import 'package:expense_manager/ui/insights/insight_settings.dart';
import 'package:expense_manager/ui/insights/insight_words.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What is worth knowing, with what it rests on (`SCR-016`).
class InsightsView extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(insightsProvider);
    if (read.hasError) return Message(sentence: texts.notRead);
    final insights = read.value;
    if (insights == null) return const SizedBox.shrink();
    final settings = LedgerTile(
      leading: const Icon(Icons.tune),
      title: texts.insightsChoose,
      onTap: () => openPage(context, const InsightSettings()),
    );
    if (insights.isEmpty) {
      final isLearning =
          ref.watch(quietKindsProvider).isEmpty &&
          ref.watch(putAwayProvider).isEmpty;
      return Column(
        children: [
          Expanded(
            child: Message(
              sentence: isLearning ? texts.insightsEmpty : texts.insightsNone,
              actions: [
                FilledButton(
                  onPressed: () => addEntry(context),
                  child: Text(texts.insightsEmptyAction),
                ),
              ],
            ),
          ),
          const AffordTile(null),
          settings,
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        for (final insight in insights)
          _InsightCard(insight, key: ValueKey(insight.key)),
        const AffordTile(null),
        settings,
      ],
    );
  }
}

class _InsightCard extends ConsumerWidget {
  const new(this.insight, {super.key});

  final Insight insight;

  Future<void> _putAway(BuildContext context, WidgetRef ref) async {
    final (messenger, texts) = (undoMessenger(context), context.texts);
    // Read now: this card is gone when the user changes their mind.
    final memory = ref.read(insightMemoryProvider);
    if (!await tryToSave(context, () => memory.putAway(insight))) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.insightHidden,
      onUndo: () => memory.bringBack(insight),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final said = wordsOf(context, ref, insight);
    return Card.filled(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      color: theme.colorScheme.surfaceContainerLow,
      semanticContainer: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  pictureOf(context, insight),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WholeWords(
                          said.title,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(said.sentence),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => unawaited(_putAway(context, ref)),
                    child: Text(switch (insight) {
                      OddInsight() => texts.insightNormal,
                      LimitInsight() ||
                      PriceInsight() ||
                      SubscriptionsInsight() => texts.insightPutAway,
                    }),
                  ),
                  if (insight case PriceInsight(:final of))
                    TextButton(
                      onPressed: () => keepPrice(context, ref, of),
                      child: Text(texts.seriesKeepPrice),
                    ),
                  TextButton(
                    onPressed: () => openInsight(context, ref, insight),
                    child: Text(switch (insight) {
                      LimitInsight() => texts.insightSeeLimit,
                      OddInsight() => texts.insightSee,
                      PriceInsight() => texts.insightSeeDates,
                      SubscriptionsInsight() => texts.insightSeeSubscriptions,
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
