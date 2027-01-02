import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/events.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/events/event_form.dart';
import 'package:expense_manager/ui/events/event_screen.dart';
import 'package:expense_manager/ui/events/event_words.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Trips, parties and moves, with what each cost (`SCR-037`).
class EventsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final all = ref.watch(eventsSpentProvider);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.eventsTitle),
        actions: [
          const AmountsEye(),
          IconButton(
            tooltip: texts.eventNew,
            icon: const Icon(Icons.add),
            onPressed: () => unawaited(openEventForm(context)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: switch (all) {
          AsyncValue(:final value?) when value.isEmpty => Message(
            sentence: texts.eventsEmpty,
            more: texts.eventsHelp,
            actions: [
              FilledButton(
                onPressed: () => unawaited(openEventForm(context)),
                child: Text(texts.eventNew),
              ),
            ],
          ),
          AsyncValue(:final value?) => _List(
            value,
            today: ref.watch(todayProvider),
          ),
          AsyncValue(hasError: true) => Message(sentence: texts.notRead),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}

class _List extends StatelessWidget {
  const new(this.all, {required this.today});

  final List<EventSpent> all;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final ahead = [
      for (final one in all)
        if (one.event.facts.first > today) one,
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        for (final (title, some) in [
          (
            texts.eventsNow,
            [
              for (final one in all)
                if (one.event.holds(today)) one,
            ],
          ),
          // The next one first.
          (texts.eventsAhead, ahead.reversed),
          (
            texts.eventsOver,
            [
              for (final one in all)
                if (one.event.facts.last < today) one,
            ],
          ),
        ])
          if (some.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FormTitle(title),
            ),
            for (final one in some) EventTile(one, today: today),
          ],
      ],
    );
  }
}

/// One event, with what it cost.
class EventTile extends StatelessWidget {
  const new(this.one, {required this.today, super.key});

  final EventSpent one;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final EventSpent(:event, :cost) = one;
    final facts = event.facts;
    return LedgerTile(
      leading: EventBadge(facts.kind),
      title: facts.name,
      subtitle: [
        context.eventDates(facts, today: today),
        ?context.eventDay(facts, today: today),
        if (facts.planned case final planned?)
          texts.eventOf(context.money(planned)),
        if (cost.isAbout) texts.estimated,
        if (cost.withoutRate.isNotEmpty)
          texts.holdsUnconverted(cost.withoutRate.length),
      ].join(' · '),
      money: cost.spent,
      onTap: () => unawaited(openPage(context, EventScreen(event.id))),
    );
  }
}

/// The way to the events, on the page where what is ahead is written.
class EventsTile extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => LedgerTile(
    leading: const Icon(Icons.luggage_outlined),
    title: context.texts.eventsTitle,
    subtitle: context.texts.eventsOpenHelp,
    onTap: () => unawaited(openPage(context, const EventsScreen())),
  );
}
