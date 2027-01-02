import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What the [account] still needs this month, among other short facts about it
/// (`LED-018`).
String cardToUseWords(BuildContext context, Account account) {
  final texts = context.texts;
  final what = switch (account.monthlyUse) {
    .purchaseOrWithdrawal => texts.cardToUseOr,
    _ => texts.cardToUse,
  };
  return switch (account.monthlyFee) {
    final fee? => texts.cardToUseCost(what, context.money(fee)),
    null => what,
  };
}

String _nameOf(BuildContext context, Entry entry) => switch (entry) {
  Payment(:final payee, :final rawText) =>
    payee ?? rawText ?? context.texts.kindExpense,
  Transfer() => context.texts.kindTransfer,
};

/// On the page of an account whose card must be used each month: whether it
/// was, by what, and what the app does not know.
class CardUseView extends ConsumerWidget {
  const new(this.used, {super.key});

  final UsedCard used;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final UsedCard(:account, :use, :by, :unknown) = used;
    final today = ref.watch(todayProvider);
    String dayOf(Entry entry) => context.dayInside(entry.day, today: today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(switch (by) {
          Payment(:final rawText) when isWithdrawal(rawText ?? '') =>
            texts.cardUsedCash(dayOf(by)),
          Payment() => texts.cardUsedBy(_nameOf(context, by), dayOf(by)),
          Transfer() => texts.cardUsedCash(dayOf(by)),
          null when use.isDone => texts.cardUsedSaid,
          null => toBeginningOfSentenceCase(cardToUseWords(context, account)),
        }),
        if (by == null)
          TextButton.icon(
            icon: Icon(use.isDone ? Icons.undo : Icons.check),
            label: Text(use.isDone ? texts.cardUsedNot : texts.cardUsedAlready),
            onPressed: () => unawaited(
              _say(
                context,
                ref,
                done: use.isDone ? null : texts.cardSaidDone,
                write: (store, change) => store.accounts.sayUsed(
                  account.id!,
                  use.isDone ? null : today,
                  change,
                ),
                undo: (store, change) =>
                    store.accounts.sayUsed(account.id!, null, change),
              ),
            ),
          ),
        if (!use.isDone && unknown.isNotEmpty) ...[
          FormTitle(texts.cardAsk),
          for (final entry in unknown)
            _AskOne(entry, key: ValueKey(entry.id), day: dayOf(entry)),
        ],
      ],
    );
  }
}

/// Writes what was said, and offers to take it back when it is [done].
Future<void> _say(
  BuildContext context,
  WidgetRef ref, {
  required String? done,
  required Future<void> Function(Store store, Change change) write,
  required Future<void> Function(Store store, Change change) undo,
  String? entryId,
}) async {
  final (messenger, texts) = (undoMessenger(context), context.texts);
  final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
  final isSaid = await tryToSave(context, () => write(store, change()));
  if (!isSaid || done == null) return;
  offerUndo(
    messenger,
    texts,
    done: (_) => done,
    onUndo: () => undo(store, change()),
    entryId: entryId,
  );
}

/// One payment of which nobody said how it was made.
class _AskOne extends ConsumerWidget {
  const new(this.entry, {required this.day, super.key});

  final Entry entry;
  final String day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final name = _nameOf(context, entry);
    final money = switch (entry) {
      Payment(:final amount) => amount,
      Transfer(:final sent) => -sent,
    };
    final amount = context.money(money.abs());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LedgerTile(
          title: name,
          subtitle: day,
          money: money,
          onTap: () => unawaited(openEntry(context, entry)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Chips(
            children: [
              for (final (isByCard, words, said, done) in [
                (
                  true,
                  texts.cardYes,
                  texts.cardYesOf(name, amount),
                  texts.cardSaidYes,
                ),
                (
                  false,
                  texts.cardNo,
                  texts.cardNoOf(name, amount),
                  texts.cardSaidNo,
                ),
              ])
                ActionChip(
                  label: ChipText(words, said: said),
                  onPressed: () => unawaited(
                    _say(
                      context,
                      ref,
                      done: done,
                      write: (store, change) => store.cards.answer(
                        entry.id!,
                        change,
                        isByCard: isByCard,
                      ),
                      undo: (store, change) =>
                          store.cards.answer(entry.id!, change, isByCard: null),
                      entryId: entry.id,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// In the form of an account: what it asks for each month, and what a month
/// without it costs.
class CardUseFields extends StatelessWidget {
  const new({
    required this.use,
    required this.fee,
    required this.currency,
    required this.onUse,
    required this.onFee,
    super.key,
  });

  /// Null when it asks for nothing.
  final MonthlyUse? use;
  final TypedAmount fee;
  final Currency currency;
  final ValueChanged<MonthlyUse?> onUse;
  final ValueChanged<TypedAmount> onFee;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final money = fee.money(currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(texts.accountCardUse),
          subtitle: Text(texts.accountCardUseHelp),
          value: use != null,
          onChanged: (isOn) => onUse(isOn ? .purchase : null),
        ),
        if (use != null) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(texts.accountCashCounts),
            value: use == .purchaseOrWithdrawal,
            onChanged: (isOn) =>
                onUse(isOn ? .purchaseOrWithdrawal : .purchase),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(texts.accountCardFee),
            subtitle: Text(
              money.isZero
                  ? texts.accountCardFeeUnknown
                  : context.money(money, isTyped: !fee.isKept),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final typed = await askAmount(
                context,
                title: texts.accountCardFee,
                currency: currency,
                start: fee,
              );
              if (typed != null) onFee(typed);
            },
          ),
        ],
      ],
    );
  }
}
