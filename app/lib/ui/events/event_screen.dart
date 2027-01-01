import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/events.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/events/event_bar.dart';
import 'package:expense_manager/ui/events/event_form.dart';
import 'package:expense_manager/ui/events/event_gather.dart';
import 'package:expense_manager/ui/events/event_words.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/level_bar.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// One event: what it cost, where it went, and its expenses (`SCR-037`).
class EventScreen extends ConsumerWidget {
  const new(this.id, {super.key});

  final String id;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final (messenger, texts) = (undoMessenger(context), context.texts);
    final close = closing(context);
    final (events, change) = (
      ref.read(storeProvider).events,
      ref.read(changeProvider),
    );
    if (!await tryToSave(context, () => events.delete(id, change()))) return;
    close();
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.eventDeleted,
      onUndo: () => events.bringBack(id, change()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final all = ref.watch(eventsSpentProvider);
    final one = all.value?.where((one) => one.event.id == id).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(one?.event.facts.name ?? texts.eventsTitle),
        actions: [
          const AmountsEye(),
          if (one != null) ...[
            IconButton(
              tooltip: texts.eventChange,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  unawaited(openEventForm(context, event: one.event)),
            ),
            IconButton(
              tooltip: texts.eventDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => unawaited(_delete(context, ref)),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: one != null
            ? EntryListView(
                filter: EntryFilter(eventId: id),
                showsTotals: false,
                header: _Top(one),
                whenNoneFound: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: Text(texts.eventNoExpense),
                ),
              )
            : all.hasError
            ? Message(sentence: texts.notRead)
            : all.hasValue
            // It was deleted from elsewhere, or its writing was undone.
            ? Message(sentence: texts.eventGone)
            : const SizedBox.shrink(),
      ),
    );
  }
}

class _Top extends ConsumerWidget {
  const new(this.one);

  final EventSpent one;

  Future<void> _leaveOut(
    BuildContext context,
    WidgetRef ref, {
    required bool isOn,
  }) async {
    final event = one.event;
    final facts = event.facts;
    await tryToSave(
      context,
      () => ref
          .read(storeProvider)
          .events
          .save(
            (
              name: facts.name,
              kind: facts.kind,
              first: facts.first,
              last: facts.last,
              currency: facts.currency,
              planned: facts.planned,
              isOutOfUsual: isOn,
              isProposed: facts.isProposed,
            ),
            ref.read(changeProvider)(),
            id: event.id,
          ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final EventSpent(:event, :cost, :expenses) = one;
    final facts = event.facts;
    final today = ref.watch(todayProvider);
    final leftOut = ref.watch(leftOutProvider(event.id)).value?.length ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: _Figure(one, today: today),
        ),
        if (leftOut > 0)
          LedgerTile(
            leading: const Icon(Icons.playlist_add),
            title: texts.eventLeftOut(leftOut),
            subtitle: texts.eventLeftOutHelp,
            onTap: () => unawaited(
              openPage(
                context,
                EventGatherForm(event, isFirst: expenses == 0),
                isForm: true,
              ),
            ),
          ),
        _Paid(facts.currency, cost),
        _Where(cost),
        SwitchListTile(
          title: Text(texts.eventOutOfUsual),
          subtitle: Text(texts.eventOutOfUsualHelp),
          value: facts.isOutOfUsual,
          onChanged: (isOn) => unawaited(_leaveOut(context, ref, isOn: isOn)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.replay),
                label: Text(texts.eventAgain),
                onPressed: () => unawaited(
                  openEventForm(
                    context,
                    start: (
                      name: facts.name,
                      kind: facts.kind,
                      first: null,
                      last: null,
                      currency: facts.currency,
                      planned: facts.planned,
                    ),
                  ),
                ),
              ),
              FormTitle(texts.eventExpenses),
            ],
          ),
        ),
      ],
    );
  }
}

/// The day it is at, what was spent, and what is left.
class _Figure extends StatelessWidget {
  const new(this.one, {required this.today});

  final EventSpent one;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final EventSpent(:event, :cost) = one;
    final facts = event.facts;
    final isAbove = cost.above != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            EventBadge(facts.kind),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                [
                  context.eventDates(facts, today: today),
                  ?context.eventDay(facts, today: today),
                ].join(' · '),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          cost.isAbout ? texts.eventSpentAbout : texts.eventSpent,
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: MoneyText(cost.spent, style: theme.textTheme.headlineMedium),
        ),
        if (facts.planned case final planned?)
          Text(texts.eventOf(context.money(planned))),
        if (EventBar.isDrawn(context, facts)) ...[
          const SizedBox(height: 8),
          EventBar(facts, cost),
          const SizedBox(height: 8),
        ],
        if (context.eventRest(cost) case final rest?)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isAbove) ...[
                Icon(
                  Icons.warning_amber,
                  size: 20,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: WholeWords(
                  rest,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: isAbove ? theme.colorScheme.error : null,
                  ),
                ),
              ),
            ],
          ),
        if (!cost.coming.isZero)
          Text(texts.eventComing(context.money(cost.coming))),
        if (cost.withoutRate.isNotEmpty)
          Text(texts.holdsUnconverted(cost.withoutRate.length)),
      ],
    );
  }
}

/// What was paid in each currency, when it was in another one too, and the
/// rates the total rests on.
class _Paid extends StatelessWidget {
  const new(this.into, this.cost);

  final Currency into;
  final EventCost cost;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final EventCost(:paid, :rates) = cost;
    final isOther = paid.any((one) => one.currency.code != into.code);
    if (!isOther && rates.isEmpty) return const SizedBox.shrink();
    String rate(String code) => switch (rates[code]!) {
      [final only] => texts.eventRate(
        context.rate(Currency.of(code), into, only),
      ),
      _ => texts.eventRates,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FormTitle(texts.eventPaid),
          for (final one in paid)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  MoneyText(
                    one,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (rates.containsKey(one.currency.code))
                    Text(rate(one.currency.code)),
                ],
              ),
            ),
          // An account in a third currency: its rate is that of no price.
          for (final code in rates.keys)
            if (!paid.any((one) => one.currency.code == code)) Text(rate(code)),
        ],
      ),
    );
  }
}

/// Where it went, the largest category first.
class _Where extends ConsumerWidget {
  const new(this.cost);

  final EventCost cost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final isHidden = AmountsScope.hides(context);
    final parts =
        [
          for (final MapEntry(key: id, value: money) in cost.byCategory.entries)
            if (!money.isZero)
              (
                category: categoryOf(ref, id),
                name:
                    categoryOf(ref, id)?.nameIn(context.language) ??
                    texts.noCategory,
                money: money,
              ),
        ]..sort((a, b) {
          final most = b.money.compareTo(a.money);
          return most != 0
              ? most
              : foldName(a.name).compareTo(foldName(b.name));
        });
    if (parts.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FormTitle(texts.eventWhere),
        ),
        for (final (:category, :name, :money) in parts) ...[
          LedgerTile(
            leading: LookBadge(
              icon: LookIcon.of(category?.icon),
              colour: LookColour.of(category?.colour),
            ),
            title: name,
            money: money,
            onTap: null,
          ),
          if (!isHidden)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(72, 0, 24, 8),
              child: LevelBar(
                length: barOf(money, parts.first.money, steps: LevelBar.most),
                colour: Theme.of(context).colorScheme.primary,
              ),
            ),
        ],
      ],
    );
  }
}
