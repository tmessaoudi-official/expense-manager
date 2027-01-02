import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ui/accounts/count_screen.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/budget/limit_view.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/events/event_form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/insight_words.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/rates/conversions_screen.dart';
import 'package:expense_manager/ui/series/series_lists.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The picture of an insight. The words say the same.
Widget pictureOf(BuildContext context, Insight insight) {
  switch (insight) {
    case LimitInsight(:final line):
      final look = paceLook(context, line.state.pace.state);
      return Icon(look.icon, color: look.colour);
    case OddInsight(odd: UnusualAmount()):
      return Icon(
        Icons.trending_up,
        color: Theme.of(context).colorScheme.primary,
      );
    case OddInsight(odd: SameAgain()):
      return Icon(
        Icons.content_copy,
        color: Theme.of(context).colorScheme.primary,
      );
    case PriceInsight():
      return Icon(
        Icons.sell_outlined,
        color: Theme.of(context).colorScheme.primary,
      );
    case BackInsight():
      return Icon(Icons.replay, color: Theme.of(context).colorScheme.primary);
    case SubscriptionsInsight():
      return Icon(
        Icons.event_repeat_outlined,
        color: Theme.of(context).colorScheme.primary,
      );
    case RateInsight() || ConversionsInsight():
      return Icon(
        Icons.currency_exchange,
        color: Theme.of(context).colorScheme.primary,
      );
    case StayInsight():
      return Icon(
        Icons.luggage_outlined,
        color: Theme.of(context).colorScheme.primary,
      );
    case UncategorisedInsight():
      return Icon(
        Icons.label_off_outlined,
        color: Theme.of(context).colorScheme.primary,
      );
    case UncountedInsight():
      return Icon(
        Icons.payments_outlined,
        color: Theme.of(context).colorScheme.primary,
      );
  }
}

/// Opens what [insight] rests on.
void openInsight(BuildContext context, WidgetRef ref, Insight insight) =>
    unawaited(
      openPage(context, switch (insight) {
        LimitInsight(:final line) => LimitScreen(
          line: line.key,
          on: null,
          isWithoutOccasional: ref.read(budgetsLeaveOccasionalOutProvider),
        ),
        OddInsight() => InsightEntriesScreen(insight),
        PriceInsight(:final of) ||
        BackInsight(:final of) ||
        RateInsight(:final of) => SeriesScreen(of.id),
        SubscriptionsInsight() => const SubscriptionsScreen(),
        ConversionsInsight() => ConversionsScreen(
          header: (context, now) => now == null
              ? context.texts.insightConversionsGone
              : context.conversionsSaid(now.cost),
        ),
        StayInsight(:final stay) => EventForm(
          start: (
            name: '',
            kind: EventKind.trip,
            first: stay.first,
            last: stay.goesOn ? null : stay.last,
            currency: Currency.of(stay.usual),
            planned: null,
          ),
        ),
        UncategorisedInsight() => const UncategorisedScreen(),
        UncountedInsight(:final account) => CountScreen(account.id!),
      }, isForm: insight is UncountedInsight || insight is StayInsight),
    );

/// The entries that wait for a category, as many as are counted now.
class UncategorisedScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final count = ref.watch(uncategorisedProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.noCategory),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: EntryListView(
          filter: const EntryFilter(isUncategorised: true),
          showsTotals: false,
          header: count == null
              ? null
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(
                    count == 0
                        ? texts.insightNoCategoryNone
                        : texts.insightNoCategorySaid(count),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
          whenNoneFound: const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// The payments that [insight] rests on, under what it says.
class InsightEntriesScreen extends ConsumerWidget {
  const new(this.insight, {super.key});

  /// As it was when it was touched.
  final OddInsight insight;

  /// They are worked out anew each time the ledger changes (`ENG-017`).
  static EntryFilter _filterOf(OddCharge odd) => EntryFilter(
    ids: [
      if (odd case UnusualAmount(:final before))
        for (final one in before) one.id,
      for (final one in odd.charges) one.id,
    ],
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The user may correct one of these payments and come back here.
    final all = ref.watch(oddProvider).value;
    final now = all == null ? insight : insight.among(all);
    final said = wordsOf(context, ref, now ?? insight);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(said.title),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: EntryListView(
          filter: _filterOf((now ?? insight).odd),
          showsTotals: false,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              now == null ? context.texts.insightGone : said.sentence,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          whenNoneFound: const SizedBox.shrink(),
        ),
      ),
    );
  }
}
