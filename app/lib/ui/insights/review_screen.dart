import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/advice_card.dart';
import 'package:expense_manager/ui/insights/insight_words.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The way to the review, among what is worth knowing, while something in it
/// has no answer.
class ReviewCard extends StatelessWidget {
  const new(this.review, {super.key});

  final WeekReview review;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return AdviceCard(
      picture: Icon(
        Icons.rate_review_outlined,
        color: Theme.of(context).colorScheme.primary,
      ),
      said: (
        title: texts.reviewTitle,
        sentence: texts.reviewWaits(review.left),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: FilledButton.tonal(
            onPressed: () => openPage(context, const ReviewScreen()),
            child: Text(texts.reviewOpen, textAlign: TextAlign.center),
          ),
        ),
      ],
    );
  }
}

/// Was it worth it, and is it used (`SCR-019`).
class ReviewScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(reviewProvider);
    final review = read.value;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.reviewTitle),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : read.isLoading && !read.hasValue
            ? const SizedBox.shrink()
            : review == null || review.isEmpty
            ? Message(sentence: texts.reviewNone)
            : _Review(review),
      ),
    );
  }
}

class _Review extends ConsumerWidget {
  const new(this.review);

  final WeekReview review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final (:from, :to) = weekAsked(review.weekStart);
    final today = ref.watch(todayProvider);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (review.purchases.isNotEmpty) ...[
          _Head(
            texts.reviewPurchases,
            texts.reviewPurchasesOf(
              context.dayInside(from, today: today),
              context.dayInside(to, today: today),
            ),
          ),
          for (final one in review.purchases)
            _PurchaseRow(
              one,
              askedOn: review.weekStart,
              key: ValueKey(one.payment.id),
            ),
        ],
        if (review.uses.isNotEmpty) ...[
          _Head(
            texts.reviewUses,
            texts.reviewUsesOf(context.monthInside(review.month)),
          ),
          for (final one in review.uses)
            _UseRow(one, review.month, key: ValueKey(one.of.id)),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(texts.reviewHelp),
        ),
      ],
    );
  }
}

class _Head extends StatelessWidget {
  const new(this.title, this.more);

  final String title;
  final String more;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [FormTitle(title), Text(more), const SizedBox(height: 8)],
    ),
  );
}

/// The answers under what they are about, and whether one is being kept.
class _Answers extends StatefulWidget {
  const new({required this.about, required this.children});

  final Widget about;

  /// Given what keeps an answer.
  final List<Widget> Function(void Function(Future<void> Function()) keep)
  children;

  @override
  State<_Answers> createState() => _AnswersState();
}

class _AnswersState extends State<_Answers> {
  bool _isKeeping = false;

  /// A second touch, before the first is kept, is no second answer.
  Future<void> _keep(Future<void> Function() answer) async {
    if (_isKeeping) return;
    _isKeeping = true;
    try {
      await tryToSave(context, answer);
    } finally {
      _isKeeping = false;
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      widget.about,
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Chips(
          children: widget.children((answer) => unawaited(_keep(answer))),
        ),
      ),
    ],
  );
}

/// One of the answers.
class _Answer extends StatelessWidget {
  const new(
    this.name, {
    required this.about,
    required this.isGiven,
    required this.onGiven,
  });

  final String name;

  /// The purchase or the subscription: many answers have the same name.
  final String about;
  final bool isGiven;
  final VoidCallback onGiven;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    showCheckmark: false,
    label: ChipText(name, said: context.texts.reviewAnswerOf(about, name)),
    selected: isGiven,
    onSelected: (_) => onGiven(),
  );
}

class _PurchaseRow extends ConsumerWidget {
  const new(this.of, {required this.askedOn, super.key});

  final Purchase of;
  final Day askedOn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final payment = of.payment;
    final said = of.judged;
    final title = context.entryTitle(ref, payment);
    return _Answers(
      about: LedgerTile(
        title: title,
        subtitle: [
          context.dayInside(payment.day, today: ref.watch(todayProvider)),
          if (of.cost == null) texts.reviewCostUnknown,
        ].join(' · '),
        money: of.cost,
        onTap: () => unawaited(openEntry(context, payment)),
      ),
      children: (keep) => [
        for (final (judgement, name) in [
          (Judgement.worthIt, texts.worthIt),
          (Judgement.okay, texts.worthOkay),
          (Judgement.regret, texts.worthRegret),
          (null, texts.reviewPass),
        ])
          _Answer(
            name,
            about: title,
            isGiven: said != null && said.judgement == judgement,
            onGiven: () => keep(
              () => ref
                  .read(storeProvider)
                  .ratings
                  .judge(
                    payment.id!,
                    judgement,
                    ref.read(changeProvider)(),
                    askedOn: askedOn,
                  ),
            ),
          ),
      ],
    );
  }
}

class _UseRow extends ConsumerWidget {
  const new(this.asked, this.month, {super.key});

  final AskedUse asked;
  final Month month;

  /// The page may be gone when the user changes their mind.
  Future<void> _stopAsking(BuildContext context, WidgetRef ref) async {
    final (messenger, texts) = (undoMessenger(context), context.texts);
    final (series, change) = (
      ref.read(storeProvider).series,
      ref.read(changeProvider),
    );
    SeriesUndo? undo;
    if (!await tryToSave(
      context,
      () async =>
          undo = await series.askUse(asked.of.id, change(), isOn: false),
    )) {
      return;
    }
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.reviewNotAsked,
      onUndo: () => series.undo(undo!, change()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final (:of, :used) = asked;
    final use = used?.use;
    final cost = costIn(month, of);
    final each = use?.costEach(cost);
    final title = context.seriesName(
      of,
      ref.watch(accountsProvider).value ?? const [],
    );
    Future<void> tell(Use? use) => ref
        .read(storeProvider)
        .ratings
        .tellUse(of.id, month, use, ref.read(changeProvider)());
    return _Answers(
      about: LedgerTile(
        title: title,
        subtitle: [
          texts.reviewAMonth(context.money(cost)),
          if (each != null) texts.reviewEach(use!.times!, context.money(each)),
        ].join('\n'),
        onTap: () => openPage(context, SeriesScreen(of.id)),
      ),
      children: (keep) => [
        for (final (level, name) in [
          (UseLevel.often, texts.useOften),
          (UseLevel.sometimes, texts.useSometimes),
          (UseLevel.never, texts.useNever),
        ])
          _Answer(
            name,
            about: title,
            isGiven: use?.level == level,
            onGiven: () => keep(() => tell(Use.level(level))),
          ),
        _Answer(
          switch (use?.times) {
            final times? => texts.useTimes(times),
            null => texts.useCount,
          },
          about: title,
          isGiven: use?.times != null,
          onGiven: () async {
            final times = await showSheet<int>(
              context,
              _Times(start: use?.times),
            );
            if (times != null) keep(() => tell(Use.times(times)));
          },
        ),
        _Answer(
          texts.reviewPass,
          about: title,
          isGiven: used != null && use == null,
          onGiven: () => keep(() => tell(null)),
        ),
        TextButton(
          onPressed: () => unawaited(_stopAsking(context, ref)),
          child: Text(
            texts.reviewStop,
            semanticsLabel: texts.reviewAnswerOf(title, texts.reviewStop),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

/// How many times it was used.
class _Times extends StatefulWidget {
  const new({required this.start});

  final int? start;

  @override
  State<_Times> createState() => _TimesState();
}

class _TimesState extends State<_Times> {
  late final _typed = TextEditingController(
    text: widget.start?.toString() ?? '',
  );

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final times = int.tryParse(_typed.text);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(texts.useCountTitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: TextField(
            controller: _typed,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            decoration: InputDecoration(labelText: texts.useCountField),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FilledButton(
            onPressed: times == null
                ? null
                : () => Navigator.of(context).pop(times),
            child: Text(texts.done),
          ),
        ),
      ],
    );
  }
}
