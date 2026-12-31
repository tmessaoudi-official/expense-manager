import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/insight_words.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What the user did to pay less, and what the payments say of it
/// (`SCR-017`).
class SavingsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(savingsProvider);
    final all = read.value;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.savingsTitle),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : all == null
            ? const SizedBox.shrink()
            : all.isEmpty
            ? Message(sentence: texts.savingsEmpty)
            : _Savings(all),
      ),
    );
  }
}

class _Savings extends ConsumerWidget {
  const new(this.all);

  final List<Saving> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final totals = confirmed([for (final one in all) one.proof]);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FormTitle(texts.savingsTotal),
        ),
        if (totals.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(texts.savingsNoneYet),
          ),
        for (final total in totals)
          LedgerTile(
            title: context.currencyName(total.currency),
            money: total,
            onTap: null,
          ),
        const Divider(),
        for (final one in all) _Row(one),
      ],
    );
  }
}

class _Row extends ConsumerWidget {
  const new(this.of);

  final Saving of;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final colours = Theme.of(context).colorScheme;
    final proof = of.proof;
    String day(Day day) => context.dayInside(day, today: today);
    final amount = context.money(proof.realised);
    final since = day(proof.startedOn);
    return LedgerTile(
      leading: Icon(switch (proof.state) {
        .pending => Icons.hourglass_empty,
        .verified => Icons.check_circle_outline,
        .notConfirmed => Icons.help_outline,
        .reversed => Icons.replay,
      }, color: proof.state == .verified ? colours.primary : null),
      title: switch (of) {
        Saving(of: final series?) => context.seriesName(series, accounts),
        Saving(:final refund?) => context.entryTitle(ref, refund),
        _ => '',
      },
      subtitle: [
        switch (of.kind) {
          .ended => texts.savingsEnded(since),
          .price => texts.savingsPrice(since),
          .refund => texts.savingsRefund(since),
        },
        switch (proof.state) {
          .pending => switch (of.kind) {
            .ended => texts.savingsPendingUntil(day(proof.checkAfter!)),
            .price => texts.savingsPendingPrice,
            .refund => texts.savingsPendingRefund,
          },
          .verified when of.kind == .refund => texts.savingsRefunded(amount),
          .verified when proof.isAbout => texts.savingsDoneAbout(amount),
          .verified => texts.savingsDone(amount),
          .notConfirmed when of.kind == .price => texts.savingsNotYetLower,
          .notConfirmed => texts.savingsNotConfirmed,
          .reversed => texts.savingsReversed(day(proof.reversedOn!), amount),
        },
        // What came back is known to the cent: nothing was estimated.
        if (of.kind == .ended)
          if (of.estimate case final estimate?)
            texts.savingsEstimate(context.money(estimate)),
      ].join('\n'),
      onTap: () => unawaited(switch (of) {
        Saving(of: final series?) => openPage(context, SeriesScreen(series.id)),
        Saving(:final refund?) => openEntry(context, refund),
        _ => Future.value(),
      }),
    );
  }
}
