import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Which kinds are pointed out (`GRD-010`), and what was put away.
class InsightSettings extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final quiet = ref.watch(quietKindsProvider);
    final hidden = ref.watch(hiddenInsightsProvider).value?.length ?? 0;
    final memory = ref.watch(insightMemoryProvider);
    final muted = ref.watch(proposedProvider).value?.muted ?? const {};
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.insightsChoose)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          children: [
            for (final kind in InsightKind.values) ...[
              SwitchListTile(
                title: Text(switch (kind) {
                  InsightKind.limits => texts.insightsLimits,
                  InsightKind.unusual => texts.insightsUnusual,
                  InsightKind.again => texts.insightsAgain,
                  InsightKind.prices => texts.insightsPrices,
                  InsightKind.subscriptions => texts.insightsSubscriptions,
                  InsightKind.week => texts.insightsWeek,
                  InsightKind.back => texts.insightsBack,
                  InsightKind.trials => texts.insightsTrials,
                  InsightKind.cancelBy => texts.insightsCancelBy,
                  InsightKind.putOff => texts.insightsPutOff,
                  InsightKind.awaited => texts.insightsAwaited,
                  InsightKind.yearly => texts.insightsYearly,
                  InsightKind.usual => texts.insightsUsual,
                  InsightKind.review => texts.insightsReview,
                  InsightKind.currencies => texts.insightsCurrencies,
                  InsightKind.stays => texts.insightsStays,
                  InsightKind.missing => texts.insightsMissing,
                }),
                subtitle: Text(switch (kind) {
                  InsightKind.limits => texts.insightsLimitsHelp,
                  InsightKind.unusual => texts.insightsUnusualHelp,
                  InsightKind.again => texts.insightsAgainHelp,
                  InsightKind.prices => texts.insightsPricesHelp,
                  InsightKind.subscriptions => texts.insightsSubscriptionsHelp,
                  InsightKind.week => texts.insightsWeekHelp(soonDays),
                  InsightKind.back => texts.insightsBackHelp,
                  InsightKind.trials => texts.insightsTrialsHelp,
                  InsightKind.cancelBy => texts.insightsCancelByHelp,
                  InsightKind.putOff => texts.insightsPutOffHelp,
                  InsightKind.awaited => texts.insightsAwaitedHelp(
                    AwaitedProposal.days,
                  ),
                  InsightKind.yearly => texts.insightsYearlyHelp,
                  InsightKind.usual => texts.insightsUsualHelp,
                  InsightKind.review => texts.insightsReviewHelp,
                  InsightKind.currencies => texts.insightsCurrenciesHelp,
                  InsightKind.stays => texts.insightsStaysHelp,
                  InsightKind.missing => texts.insightsMissingHelp,
                }),
                value: !quiet.contains(kind),
                onChanged: (isOn) => unawaited(
                  tryToSave(context, () => memory.pointOut(kind, isOn: isOn)),
                ),
              ),
              if (!quiet.contains(kind))
                for (final MapEntry(key: suggestion, value: until)
                    in muted.entries)
                  if (suggestion.isSwitchedBy == kind)
                    _Paused(suggestion, until),
            ],
            if (hidden > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(texts.insightsHidden(hidden)),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () =>
                          unawaited(tryToSave(context, memory.bringAllBack)),
                      child: Text(
                        texts.insightsBringBack,
                        textAlign: TextAlign.center,
                      ),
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

/// A kind that was refused three times in a row, and the way back.
class _Paused extends ConsumerWidget {
  const new(this.kind, this.until);

  final SuggestionKind kind;
  final Day until;

  Future<void> _resume(BuildContext context, WidgetRef ref) async {
    final (messenger, texts) = (undoMessenger(context), context.texts);
    final (suggestions, change) = (
      ref.read(storeProvider).suggestions,
      ref.read(changeProvider),
    );
    var ids = const <String>[];
    if (!await tryToSave(
      context,
      () async => ids = await suggestions.forgive(kind, change()),
    )) {
      return;
    }
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.suggestNoted,
      onUndo: () => suggestions.resent(ids, change()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final day = context.dayInside(until, today: ref.watch(todayProvider));
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          // "Your week" goes on: what it leads to is what waits.
          Text(
            kind == .unused
                ? texts.insightsUnusedPausedUntil(day)
                : texts.insightsPausedUntil(day),
          ),
          TextButton(
            onPressed: () => unawaited(_resume(context, ref)),
            child: Text(texts.insightsResume),
          ),
        ],
      ),
    );
  }
}
