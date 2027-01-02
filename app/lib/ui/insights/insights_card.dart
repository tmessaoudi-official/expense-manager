import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/forgetting.dart';
import 'package:expense_manager/ui/insights/insight_open.dart';
import 'package:expense_manager/ui/insights/insight_words.dart';
import 'package:expense_manager/ui/insights/suggestion_card.dart';
import 'package:expense_manager/ui/insights/suggestion_words.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/tabs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Under the pockets of the first page: what comes first among all that is
/// worth a look (`SCR-002`). The limits have a card of their own above.
class InsightsCard extends ConsumerWidget {
  const new({super.key});

  static const _most = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    forgetWhatIsSorted(ref);
    final insights = [
      for (final insight
          in ref.watch(insightsProvider).value ?? const <Insight>[])
        if (insight is! LimitInsight) insight,
    ];
    final proposed =
        ref.watch(proposedProvider).value?.shown ?? const <Proposal>[];
    if (insights.isEmpty && proposed.isEmpty) return const SizedBox.shrink();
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
                texts.homeInsights,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          for (final one in proposed.take(_most))
            if (proposedWords(context, ref, one) case (
              :final title,
              :final sentence,
            ))
              LedgerTile(
                leading: pictureOfProposal(context, one),
                leadingWidth: 24,
                title: title,
                subtitle: sentence,
                // What can be done of it is there.
                onTap: () => context.go(AppTab.insights.path),
              ),
          for (final insight in insights.take(
            _most - proposed.take(_most).length,
          ))
            if (wordsOf(context, ref, insight) case (
              :final title,
              :final sentence,
            ))
              LedgerTile(
                leading: pictureOf(context, insight),
                leadingWidth: 24,
                title: title,
                subtitle: sentence,
                onTap: () => openInsight(context, ref, insight),
              ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton(
                onPressed: () => context.go(AppTab.insights.path),
                child: Text(texts.homeInsightsSee),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
