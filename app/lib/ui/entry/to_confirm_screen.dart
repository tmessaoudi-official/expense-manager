import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/always.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/entry/why.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What waits for a word of the user (`SCR-008`): the entries that may be one
/// transfer, then the categories that the app found by itself, one block for
/// each payee or text of the bank.
class ToConfirmScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ToConfirmScreen> createState() => _ToConfirmScreenState();
}

/// Writes an answer, when it is the time for one.
typedef _Answer = Future<void> Function(Future<void> Function() write);

class _ToConfirmScreenState extends ConsumerState<ToConfirmScreen> {
  /// Once one block is answered the next takes its place, under the finger. A
  /// tap this soon was meant for the first.
  static const _sameTap = Duration(milliseconds: 600);

  var _isAnswering = false;
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    super.dispose();
  }

  Future<void> _answer(Future<void> Function() write) async {
    if (_isAnswering) return;
    _isAnswering = true;
    try {
      await write();
    } finally {
      if (mounted) _pause = Timer(_sameTap, () => _isAnswering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final (pairs, guesses, categories) = (
      ref.watch(pairsProvider),
      ref.watch(guessesProvider),
      ref.watch(categoriesProvider),
    );
    final byId = {
      for (final category in categories.value ?? const <Category>[])
        category.id: category,
    };
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.toConfirm),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: switch ((pairs.value, guesses.value)) {
          _ when pairs.hasError || guesses.hasError || categories.hasError =>
            Message(sentence: texts.notRead),
          (null, _) || (_, null) => const SizedBox.shrink(),
          ([], []) => Message(sentence: texts.allConfirmed),
          (final pairs?, final guesses?) => () {
            final rows = [
              if (pairs.isNotEmpty) ...[
                FormTitle(texts.pairsTitle),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(texts.pairsHint),
                ),
                for (final pair in pairs)
                  _PairCard(
                    pair,
                    answer: _answer,
                    key: ValueKey((pair.outgoing.id, pair.incoming.id)),
                  ),
                if (guesses.isNotEmpty) FormTitle(texts.guessesTitle),
              ],
              for (final guess in guesses)
                if (byId[guess.categoryId] case final category?)
                  _GuessCard(guess, category, answer: _answer),
            ];
            return ListView.builder(
              // The undo does not cover the last buttons.
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: rows.length,
              itemBuilder: (context, index) => rows[index],
            );
          }(),
        },
      ),
    );
  }
}

/// Two entries, and whether they are one transfer (`ENG-006` rule 8).
class _PairCard extends ConsumerStatefulWidget {
  const new(this.pair, {required this.answer, super.key});

  final ProposedTransfer pair;
  final _Answer answer;

  @override
  ConsumerState<_PairCard> createState() => _PairCardState();
}

class _PairCardState extends ConsumerState<_PairCard> {
  ProposedTransfer get pair => widget.pair;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final names = {
      for (final held
          in ref.watch(accountsProvider).value ?? const <AccountBalance>[])
        held.account.id: held.account.title,
    };
    final (:outgoing, :incoming) = pair;
    final (amount, from, to) = (
      context.money(incoming.amount),
      names[outgoing.accountId] ?? '',
      names[incoming.accountId] ?? '',
    );
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final side in [outgoing, incoming])
            EntryTile(
              side,
              first: [
                context.shortDay(side.day, today: today),
                // Without a name, the text of the bank is what tells it.
                if (side.payee == null) ?side.rawText,
              ],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: () => widget.answer(_join),
                  child: Text(
                    texts.pairJoin,
                    semanticsLabel: texts.pairJoinOf(amount, from, to),
                  ),
                ),
                TextButton(
                  onPressed: () => widget.answer(_decline),
                  child: Text(
                    texts.pairDecline,
                    semanticsLabel: texts.pairDeclineOf(amount, from, to),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _join() async {
    // Read now: this block is gone once it is answered.
    final pair = widget.pair;
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final (transfers, change) = (
      ref.read(storeProvider).transfers,
      ref.read(changeProvider),
    );
    final agreed = await agreeToChange(
      context,
      ref.read(storeProvider).entries,
      [pair.outgoing.id!, pair.incoming.id!],
    );
    if (!agreed.isGiven || !mounted) return;
    var isJoined = false;
    await tryToSave(
      context,
      () async => isJoined = await transfers.join(
        pair,
        change(),
        evenReconciled: agreed.evenReconciled,
      ),
    );
    // A second tap finds nothing left to say, and leaves the undo of the first.
    if (!isJoined) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.pairJoined,
      entryId: pair.outgoing.id,
      onUndo: () async {
        final parted = await transfers.part(
          pair.outgoing.id!,
          change(),
          isUndo: true,
        );
        if (parted == null) throw const UndoTooLate();
      },
    );
  }

  Future<void> _decline() async {
    // Read now: this block is gone once it is answered.
    final pair = widget.pair;
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final (transfers, change) = (
      ref.read(storeProvider).transfers,
      ref.read(changeProvider),
    );
    final isSaid = await tryToSave(
      context,
      () => transfers.decline(pair, change()),
    );
    if (!isSaid) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.pairDeclined,
      onUndo: () async {
        if (!await transfers.forget(pair, change())) throw const UndoTooLate();
      },
    );
  }
}

class _GuessCard extends ConsumerWidget {
  const new(this.guess, this.category, {required this.answer});

  final Guess guess;
  final _Answer answer;
  final Category category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final name = guess.payee ?? guess.label;
    final title = name.isEmpty ? texts.noLabel : name;
    final chosen = category.nameIn(context.language);
    final why = whyWords(context, (source: guess.source, words: guess.words));
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LookBadge(
                    icon: LookIcon.of(category.icon),
                    colour: LookColour.of(category.colour),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WholeWords(title, style: theme.textTheme.titleMedium),
                        WholeWords(
                          [chosen, texts.foundCount(guess.count)].join(' · '),
                        ),
                        if (why != null)
                          WholeWords(
                            why,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: () => answer(() => _confirm(context, ref)),
                  child: Text(
                    texts.guessConfirm,
                    semanticsLabel: texts.guessConfirmOf(chosen, title),
                  ),
                ),
                TextButton(
                  onPressed: () => answer(() => _change(context, ref)),
                  child: Text(
                    texts.guessChange,
                    semanticsLabel: texts.guessChangeOf(title),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    // Read now: this block is gone once it is answered.
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final (guesses, change) = (
      ref.read(storeProvider).guesses,
      ref.read(changeProvider),
    );
    final said = await sayOfCategories(
      context,
      ({required evenReconciled}) => guesses.confirm(guess, change()),
    );
    // A second tap finds nothing left to say, and leaves the undo of the first.
    if (said == null || said.count == 0) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.guessConfirmed(said.count),
      onUndo: () => guesses.undo(said, change()),
    );
  }

  Future<void> _change(BuildContext context, WidgetRef ref) async {
    final asker = AlwaysAsker(context, ref);
    final texts = context.texts;
    final (guesses, change) = (
      ref.read(storeProvider).guesses,
      ref.read(changeProvider),
    );
    final picked = await pickCategory(
      context,
      kinds: category.kind == CategoryKind.income
          // Money back for an expense goes to its category (LED-002).
          ? const [CategoryKind.income, CategoryKind.expense]
          : const [CategoryKind.expense],
      selected: guess.categoryId,
    );
    if (picked == null || !context.mounted) return;
    if (picked == guess.categoryId) return await _confirm(context, ref);
    final said = await sayOfCategories(
      context,
      ({required evenReconciled}) => guesses.correct(
        guess,
        picked,
        change(),
        evenReconciled: evenReconciled,
      ),
    );
    if (said == null || said.count == 0) return;
    await asker.after(
      (
        done: (_) => texts.guessChanged(said.count),
        undo: () => guesses.undo(said, change()),
      ),
      payeeId: guess.payeeId,
      categoryId: picked,
    );
  }
}
