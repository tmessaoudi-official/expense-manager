import 'dart:async';

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// What the user just did by hand: the words that say it, and how to take it
/// back. Both are null when there is nothing to take back.
typedef Gesture = ({
  String Function(BuildContext)? done,
  Future<void> Function()? undo,
});

/// After the user put a payee in a category by hand: asks once whether it is
/// always so (`ENG-005` rule 9, `RUL-002`), then offers one undo for all of
/// it. The question comes first: the time of an undo does not run under it.
final class AlwaysAsker {
  new(BuildContext context, WidgetRef ref)
    : _navigator = Navigator.of(context, rootNavigator: true),
      _store = ref.read(storeProvider),
      _change = ref.read(changeProvider),
      _categories = ref.read(categoriesProvider).value ?? const [];

  // Read at once: what was tapped is gone when the answer comes.
  final NavigatorState _navigator;
  final Store _store;
  final Change Function() _change;
  final List<Category> _categories;

  /// [crossed] says the limit that the gesture crossed (`BUD-009`): the message
  /// is then a warning, with the way to the budget.
  Future<void> after(
    Gesture gesture, {
    required String? payeeId,
    required String categoryId,
    String? entryId,
    String Function(BuildContext)? crossed,
  }) async {
    final said = payeeId == null ? null : await _ask(payeeId, categoryId);
    if (!_navigator.mounted) return;
    final texts = _navigator.context.texts;
    final (:done, :undo) = gesture;
    final canUndo = undo != null || said != null;
    if (!canUndo && crossed == null) return;
    offerUndo(
      undoMessenger(_navigator.context),
      texts,
      done: (context) => [
        // Without an undo, what was crossed is all there is to say.
        ?(done ?? crossed)?.call(context),
        if (said != null) texts.alwaysSet(_name(categoryId)),
      ].join(' · '),
      entryId: entryId,
      onUndo: canUndo
          ? () => _store.together(() async {
              if (said != null) await _store.guesses.undo(said, _change());
              await undo?.call();
            })
          : null,
      onSeeBudget: crossed == null
          ? null
          : () => unawaited(openPage(_navigator.context, const BudgetScreen())),
    );
  }

  String _name(String categoryId) =>
      _categories
          .where((category) => category.id == categoryId)
          .firstOrNull
          ?.nameIn(_navigator.context.language) ??
      '';

  /// What a yes changed.
  Future<Categorisation?> _ask(String payeeId, String categoryId) async {
    final Payee? payee;
    try {
      if (!await _store.guesses.asksAlways(payeeId, categoryId)) return null;
      payee = (await _store.payees.watch().first)
          .where((payee) => payee.id == payeeId)
          .firstOrNull;
    } on StoreFailure {
      // What the user did is done: this was only an offer.
      return null;
    }
    final context = _navigator.context;
    if (payee == null || !context.mounted) return null;
    final texts = context.texts;
    final answer = await ask(
      context,
      title: texts.alwaysAsk(_name(categoryId), payee.name),
      body: (context) => texts.alwaysAskBody,
      yes: texts.alwaysYes,
      no: texts.alwaysNo,
    );
    if (answer == null || !context.mounted) return null;
    if (!answer) {
      await tryToSave(
        context,
        () => _store.guesses.decline(payeeId, categoryId, _change()),
      );
      return null;
    }
    return await sayOfCategories(
      context,
      ({required evenReconciled}) => _store.guesses.always(
        payeeId,
        categoryId,
        _change(),
        evenReconciled: evenReconciled,
      ),
    );
  }
}
