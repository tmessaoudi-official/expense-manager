import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/entry/always.dart';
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

/// The categories that the app found by itself, one block for each payee or
/// text of the bank (`SCR-008`).
class ToConfirmScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final (guesses, categories) = (
      ref.watch(guessesProvider),
      ref.watch(categoriesProvider),
    );
    final byId = {
      for (final category in categories.value ?? const <Category>[])
        category.id: category,
    };
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.toConfirm)),
      body: SafeArea(
        child: switch (guesses.value) {
          _ when guesses.hasError || categories.hasError => Message(
            sentence: texts.notRead,
          ),
          null => const SizedBox.shrink(),
          [] => Message(sentence: texts.allConfirmed),
          final list => ListView.builder(
            // The undo does not cover the last buttons.
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: list.length,
            itemBuilder: (context, index) =>
                switch (byId[list[index].categoryId]) {
                  final category? => _GuessCard(list[index], category),
                  null => const SizedBox.shrink(),
                },
          ),
        },
      ),
    );
  }
}

class _GuessCard extends ConsumerWidget {
  const new(this.guess, this.category);

  final Guess guess;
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
                  onPressed: () => _confirm(context, ref),
                  child: Text(
                    texts.guessConfirm,
                    semanticsLabel: texts.guessConfirmOf(chosen, title),
                  ),
                ),
                TextButton(
                  onPressed: () => _change(context, ref),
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
      done: texts.guessConfirmed(said.count),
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
        done: texts.guessChanged(said.count),
        undo: () => guesses.undo(said, change()),
      ),
      payeeId: guess.payeeId,
      categoryId: picked,
    );
  }
}
