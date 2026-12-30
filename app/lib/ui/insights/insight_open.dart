import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/budget/limit_view.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/insight_words.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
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
      }),
    );

/// The payments that [insight] rests on, under what it says.
class InsightEntriesScreen extends ConsumerWidget {
  const new(this.insight, {super.key});

  /// As it was when it was touched.
  final OddInsight insight;

  EntryFilter get _filter {
    final OddCharge(:charges, :last) = insight.odd;
    return switch (insight.odd) {
      UnusualAmount() => EntryFilter(
        payeeId: last.payeeId,
        currency: last.cost.currency,
        to: last.day,
      ),
      SameAgain() => EntryFilter(
        payeeId: last.payeeId,
        accountId: last.accountId,
        from: charges.first.day,
        to: last.day,
      ),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final said = wordsOf(context, ref, insight);
    return Scaffold(
      appBar: AppBar(title: PageTitle(said.title)),
      body: SafeArea(
        child: EntryListView(
          filter: _filter,
          showsTotals: false,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              said.sentence,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          whenNoneFound: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(context.texts.insightGone),
          ),
        ),
      ),
    );
  }
}
