import 'dart:async';

import 'package:expense_manager/ledger/events.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/events/event_bar.dart';
import 'package:expense_manager/ui/events/event_screen.dart';
import 'package:expense_manager/ui/events/event_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// On the first page while an event goes on: what it cost so far (`LED-021`
/// acceptance 9). Nothing the rest of the time.
class EventCard extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final now = eventOn(today, ref.watch(eventsProvider).value ?? const []);
    if (now == null) return const SizedBox.shrink();
    final one = ref
        .watch(eventsSpentProvider)
        .value
        ?.where((one) => one.event.id == now.id)
        .firstOrNull;
    if (one == null) return const SizedBox.shrink();
    final texts = context.texts;
    final EventSpent(:event, :cost) = one;
    final facts = event.facts;
    return Card.filled(
      margin: const EdgeInsets.only(bottom: 16),
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      semanticContainer: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LedgerTile(
            leading: EventBadge(facts.kind),
            title: facts.name,
            subtitle: [
              ?context.eventDay(facts, today: today),
              if (facts.planned case final planned?)
                texts.eventOf(context.money(planned)),
              if (cost.isAbout) texts.estimated,
              if (cost.withoutRate.isNotEmpty)
                texts.holdsUnconverted(cost.withoutRate.length),
            ].join(' · '),
            money: cost.spent,
            onTap: () => unawaited(openPage(context, EventScreen(event.id))),
          ),
          if (EventBar.isDrawn(context, facts))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: EventBar(facts, cost),
            ),
          if (context.eventRest(cost) case final rest?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: WholeWords(rest),
            ),
        ],
      ),
    );
  }
}
