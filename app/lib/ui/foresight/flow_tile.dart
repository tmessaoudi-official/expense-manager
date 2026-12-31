import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/foresight/safe_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Over some of them.
class FlowsTitle extends StatelessWidget {
  const new(this.text, {this.under, super.key});

  final String text;

  /// Read with it.
  final String? under;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: MergeSemantics(
        child: Semantics(
          header: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WholeWords(
                text,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              if (under case final under?) Text(under),
            ],
          ),
        ),
      ),
    );
  }
}

/// Money that is expected to move, and what a touch on it opens: the date of
/// its series, or the entry.
class FlowTile extends ConsumerWidget {
  const new(
    this.flow, {
    required this.today,
    this.isUnderItsDay = false,
    this.isCareful = false,
    super.key,
  });

  final PocketFlow flow;
  final Day today;

  /// In a list by day, of all that is planned: the day is not told again, and
  /// what is not in the figures is.
  final bool isUnderItsDay;

  /// Where what can be spent is worked out: the most that a bill can be is
  /// shown, and the least of an income to check.
  final bool isCareful;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final day = context.dayInside(flow.day, today: today);
    if (flow.entryId case final id?) {
      final entry = ref.watch(datedProvider(id)).value;
      if (entry == null) return const SizedBox.shrink();
      // Of a purchase that two accounts pay, the one that pays this.
      final payer = switch (entry) {
        Payment(cover: (:final accountId, amount: _)) =>
          entry.id == id ? entry.accountId : accountId,
        _ => null,
      };
      return EntryTile(
        entry,
        first: [
          if (!isUnderItsDay) day,
          for (final AccountBalance(:account)
              in ref.watch(accountsProvider).value ?? const [])
            if (account.id == payer) account.title,
        ],
        accountId: switch (entry) {
          // A transfer is seen from the pocket.
          Transfer(:final fromId)
              when flow.kind == .out || flow.kind == .moveOut =>
            fromId,
          Transfer(:final toId) => toId,
          _ => payer,
        },
      );
    }
    final all = ref.watch(seriesProvider).value ?? const <Followed>[];
    final coming = comingOf(flow, all);
    if (coming == null) return const SizedBox.shrink();
    final isOut = flow.kind == FlowKind.out;
    // Without a rate, what is known is its price.
    final amount =
        (isCareful ? flow.counted : flow.amount) ?? coming.date.price;
    final isAsked = coming.of.askedOn(coming.date.day) != null;
    final about = [
      if (!isUnderItsDay || flow.day < today) day,
      if (isAsked)
        texts.toCheckInside
      else if (flow.day < today)
        texts.safeLate,
      if (isCareful && flow.careful != null)
        if (isOut) texts.countedHighest else texts.countedLowest,
      if (isUnderItsDay && (flow.kind == FlowKind.otherIncome || flow.isLate))
        texts.horizonNotCounted,
      if (isUnderItsDay && flow.amount == null) texts.horizonNoRate,
      if (flow.isEstimate && flow.amount != null && !isAsked) texts.estimated,
    ];
    return LedgerTile(
      leading: pictureOfSeries(
        coming.of,
        ref.watch(categoriesProvider).value ?? const [],
      ),
      title: context.seriesName(
        coming.of,
        ref.watch(accountsProvider).value ?? const [],
      ),
      subtitle: about.isEmpty ? null : about.join(' · '),
      money: isOut ? -amount : amount,
      withSign: !isOut,
      onTap: () => openDate(context, ref, coming, withSeries: true),
    );
  }
}
