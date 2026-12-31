import 'dart:async';

import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/foresight/shortfall_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/advice_card.dart';
import 'package:expense_manager/ui/insights/insight_open.dart';
import 'package:expense_manager/ui/insights/suggestion_actions.dart';
import 'package:expense_manager/ui/insights/suggestion_words.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/leaving_link.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The picture of a suggestion. The words say the same.
Widget pictureOfProposal(BuildContext context, Proposal of) =>
    Icon(switch (of) {
      TrialProposal() => Icons.hourglass_bottom,
      CancelByProposal() => Icons.event_busy_outlined,
      UnusedProposal() => Icons.do_not_disturb_on_outlined,
      PriceProposal() => Icons.sell_outlined,
      PutOffProposal() => Icons.savings_outlined,
      DoubledProposal() => Icons.content_copy,
      AwaitedProposal() => Icons.assignment_return_outlined,
      YearlyProposal() => Icons.calendar_month_outlined,
      UsualProposal() => Icons.balance,
    }, color: Theme.of(context).colorScheme.primary);

enum _More { why, link, notThisKind }

/// Something the user could do now, with the one thing it does (`SCR-016`).
class SuggestionCard extends ConsumerStatefulWidget {
  const new(this.of, {super.key});

  final Proposal of;

  @override
  ConsumerState<SuggestionCard> createState() => _SuggestionCardState();
}

class _SuggestionCardState extends ConsumerState<SuggestionCard> {
  /// A second touch, before the card is gone, is no second answer.
  bool _isAnswering = false;

  Future<void> _do(Future<bool> Function() act) async {
    if (_isAnswering) return;
    _isAnswering = true;
    var isDone = false;
    try {
      isDone = await act();
    } finally {
      if (!isDone) _isAnswering = false;
    }
  }

  String? get _link => switch (widget.of) {
    TrialProposal(:final of) ||
    CancelByProposal(:final of) ||
    UnusedProposal(:final of) ||
    PriceProposal(:final of) => of.cancelUrl,
    _ => null,
  };

  Future<void> _choose(_More more) async {
    final of = widget.of;
    switch (more) {
      case .why:
        final sees = await showSheet<bool>(context, _Why(of));
        if (sees ?? false) {
          if (mounted) _openEvidence();
        }
      case .link:
        await copyLeavingLink(context, _link!);
      case .notThisKind:
        await switchOff(context, ref, of);
    }
  }

  void _openEvidence() => unawaited(switch (widget.of) {
    TrialProposal(:final of) ||
    CancelByProposal(:final of) ||
    UnusedProposal(:final of) ||
    PriceProposal(:final of) ||
    UsualProposal(:final of) => openPage(context, SeriesScreen(of.id)),
    YearlyProposal(:final coming) => openPage(
      context,
      SeriesScreen(coming.of.id),
    ),
    PutOffProposal(:final pocket) => openPage(context, ShortfallScreen(pocket)),
    DoubledProposal(:final odd) => openPage(
      context,
      InsightEntriesScreen(OddInsight(odd)),
    ),
    AwaitedProposal(:final purchase) => openEntry(context, purchase),
  });

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final actions = actionsOf(context, ref, widget.of);
    return AdviceCard(
      picture: pictureOfProposal(context, widget.of),
      said: proposedWords(context, ref, widget.of),
      menu: PopupMenuButton<_More>(
        tooltip: texts.suggestMore,
        onSelected: (more) => unawaited(_choose(more)),
        itemBuilder: (context) => [
          PopupMenuItem(value: .why, child: Text(texts.suggestWhy)),
          if (_link != null)
            PopupMenuItem(value: .link, child: Text(texts.suggestCopyLink)),
          PopupMenuItem(
            value: .notThisKind,
            child: Text(texts.suggestNotThisKind),
          ),
        ],
      ),
      actions: [
        for (final (:label, :act) in actions)
          if (act == actions.last.act)
            FilledButton.tonal(
              onPressed: () => unawaited(_do(act)),
              child: Text(label, textAlign: TextAlign.center),
            )
          else
            TextButton(
              onPressed: () => unawaited(_do(act)),
              child: Text(label, textAlign: TextAlign.center),
            ),
      ],
    );
  }
}

/// Why it is proposed, with the way to what it rests on. True when that is
/// asked for.
class _Why extends ConsumerWidget {
  const new(this.of);

  final Proposal of;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final said = proposedWords(context, ref, of);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(texts.suggestWhy, more: said.title, hasAmounts: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(whyOf(context, of)),
              const SizedBox(height: 12),
              Text(said.sentence),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(switch (of) {
                  TrialProposal() ||
                  CancelByProposal() ||
                  UnusedProposal() ||
                  PriceProposal() ||
                  UsualProposal() ||
                  YearlyProposal() => texts.suggestSeeSeries,
                  PutOffProposal() => texts.suggestSeeShortfall,
                  DoubledProposal() => texts.insightSee,
                  AwaitedProposal() => texts.suggestSeeEntry,
                }, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
