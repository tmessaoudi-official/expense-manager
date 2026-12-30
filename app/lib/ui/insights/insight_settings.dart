import 'dart:async';

import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/series.dart';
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
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.insightsChoose)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          children: [
            for (final kind in InsightKind.values)
              SwitchListTile(
                title: Text(switch (kind) {
                  InsightKind.limits => texts.insightsLimits,
                  InsightKind.unusual => texts.insightsUnusual,
                  InsightKind.again => texts.insightsAgain,
                  InsightKind.prices => texts.insightsPrices,
                  InsightKind.subscriptions => texts.insightsSubscriptions,
                  InsightKind.week => texts.insightsWeek,
                }),
                subtitle: Text(switch (kind) {
                  InsightKind.limits => texts.insightsLimitsHelp,
                  InsightKind.unusual => texts.insightsUnusualHelp,
                  InsightKind.again => texts.insightsAgainHelp,
                  InsightKind.prices => texts.insightsPricesHelp,
                  InsightKind.subscriptions => texts.insightsSubscriptionsHelp,
                  InsightKind.week => texts.insightsWeekHelp(soonDays),
                }),
                value: !quiet.contains(kind),
                onChanged: (isOn) => unawaited(
                  tryToSave(context, () => memory.pointOut(kind, isOn: isOn)),
                ),
              ),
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
