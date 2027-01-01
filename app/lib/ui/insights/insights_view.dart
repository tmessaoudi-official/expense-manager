import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/foresight/afford_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/advice_card.dart';
import 'package:expense_manager/ui/insights/forgetting.dart';
import 'package:expense_manager/ui/insights/insight_open.dart';
import 'package:expense_manager/ui/insights/insight_settings.dart';
import 'package:expense_manager/ui/insights/insight_words.dart';
import 'package:expense_manager/ui/insights/review_screen.dart';
import 'package:expense_manager/ui/insights/savings_screen.dart';
import 'package:expense_manager/ui/insights/suggestion_card.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What is worth knowing, with what it rests on, and what could be done of it
/// (`SCR-016`).
class InsightsView extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<InsightsView> createState() => _InsightsViewState();
}

class _InsightsViewState extends ConsumerState<InsightsView> {
  bool _isKeeping = false;

  /// Keeps what is on the page: from now on it was shown. A page that is behind
  /// another tab shows nothing.
  void _keep(Proposed proposed) {
    if (_isKeeping || proposed.toKeep.isEmpty && proposed.over.isEmpty) return;
    _isKeeping = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted) return;
        await ref
            .read(storeProvider)
            .suggestions
            .settle(
              shown: proposed.toKeep,
              over: proposed.over,
              change: ref.read(changeProvider)(),
            );
        // Nothing the user asked for: it is kept the next time.
      } on StoreFailure {
        return;
      } finally {
        _isKeeping = false;
      }
    });
  }

  /// What is said when nothing is odd, with how far the app is in learning what
  /// is usual (`SET-003`): of the currency it knows best, until it knows one.
  String _quiet(AppLocalizations texts, {required bool isUntouched}) {
    final nothing = isUntouched ? texts.insightsQuiet : texts.insightsNone;
    final read = ref.watch(aheadProvider).value;
    if (read == null) return nothing;
    if (read.isEmpty) return isUntouched ? texts.insightsEmpty : nothing;
    if (read.any((one) => one.horizon.week is! Learning)) return nothing;
    final best = read.reduce(
      (a, b) => b.horizon.week.purchases > a.horizon.week.purchases ? b : a,
    );
    final week = best.horizon.week;
    final weeks = week.weeks.clamp(0, Week.enoughWeeks);
    final purchases = week.purchases.clamp(0, Week.enoughPurchases);
    final learning = read.length == 1
        ? texts.insightsLearning(
            weeks,
            Week.enoughWeeks,
            purchases,
            Week.enoughPurchases,
          )
        : texts.insightsLearningIn(
            context.currencyInside(best.balance.currency),
            weeks,
            Week.enoughWeeks,
            purchases,
            Week.enoughPurchases,
          );
    return '$nothing $learning';
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    forgetWhatIsSorted(ref);
    final read = ref.watch(insightsProvider);
    final readToo = ref.watch(proposedProvider);
    if (read.hasError || readToo.hasError) {
      return Message(sentence: texts.notRead);
    }
    final insights = read.value;
    final proposed = readToo.value;
    if (insights == null || proposed == null) return const SizedBox.shrink();
    if (TickerMode.valuesOf(context).enabled) _keep(proposed);
    final settings = LedgerTile(
      leading: const Icon(Icons.tune),
      title: texts.insightsChoose,
      onTap: () => openPage(context, const InsightSettings()),
    );
    final savings = LedgerTile(
      leading: const Icon(Icons.fact_check_outlined),
      title: texts.savingsTitle,
      subtitle: texts.savingsHelp,
      onTap: () => openPage(context, const SavingsScreen()),
    );
    // What it asks can wait: it stops nothing that is worth knowing.
    final review = switch (ref.watch(reviewProvider).value) {
      final review? when review.left > 0 => ReviewCard(review),
      // An answer can be changed for as long as the week lasts.
      final review? when !review.isEmpty => LedgerTile(
        leading: const Icon(Icons.rate_review_outlined),
        title: texts.reviewTitle,
        subtitle: texts.reviewAnswered,
        onTap: () => openPage(context, const ReviewScreen()),
      ),
      _ => null,
    };
    if (insights.isEmpty && proposed.shown.isEmpty) {
      final isUntouched =
          ref.watch(quietKindsProvider).isEmpty &&
          (ref.watch(keptSuggestionsProvider).value ?? const []).isEmpty &&
          ref.watch(putAwayProvider).isEmpty;
      final message = Message(
        sentence: _quiet(texts, isUntouched: isUntouched),
        actions: [
          FilledButton(
            onPressed: () => addEntry(context),
            child: Text(texts.insightsEmptyAction),
          ),
        ],
      );
      // The three ways on are at the bottom, or below what is read first.
      return LayoutBuilder(
        builder: (context, room) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: room.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox.shrink(),
                message,
                Column(
                  children: [
                    ?review,
                    const AffordTile(null),
                    savings,
                    settings,
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        for (final one in proposed.shown)
          SuggestionCard(one, key: ValueKey(one.candidate.key)),
        for (final insight in insights)
          _InsightCard(insight, key: ValueKey(insight.key)),
        ?review,
        const AffordTile(null),
        savings,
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
    return AdviceCard(
      picture: pictureOf(context, insight),
      said: wordsOf(context, ref, insight),
      actions: [
        TextButton(
          onPressed: () => unawaited(_putAway(context, ref)),
          child: Text(switch (insight) {
            OddInsight() => texts.insightNormal,
            LimitInsight() ||
            PriceInsight() ||
            BackInsight() ||
            SubscriptionsInsight() ||
            RateInsight() ||
            ConversionsInsight() ||
            StayInsight() ||
            UncategorisedInsight() ||
            UncountedInsight() => texts.insightPutAway,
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
            PriceInsight() ||
            BackInsight() ||
            RateInsight() => texts.insightSeeDates,
            SubscriptionsInsight() => texts.insightSeeSubscriptions,
            ConversionsInsight() => texts.insightSeeConversions,
            StayInsight() => texts.insightStayAction,
            UncategorisedInsight() => texts.insightSeeEntries,
            UncountedInsight() => texts.countAction,
          }),
        ),
      ],
    );
  }
}
