import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/loans.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/loans/loan_gifts.dart';
import 'package:expense_manager/ui/loans/loan_start.dart';
import 'package:expense_manager/ui/loans/loan_words.dart';
import 'package:expense_manager/ui/loans/loans_screen.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What one person owes, and all that made it so (`SCR-036`).
class PersonLoansScreen extends ConsumerWidget {
  const new(this.personId, {super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final all = ref.watch(loansProvider);
    final its = [
      for (final one in all.value ?? const <LoansOf>[])
        if (one.personId == personId) one,
    ];
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(its.firstOrNull?.name ?? texts.loansTitle),
        actions: const [AmountsEye(), SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: its.isNotEmpty
            ? ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  for (final one in its) _InOneCurrency(one, of: its.length),
                ],
              )
            : all.hasError
            ? Message(sentence: texts.notRead)
            : all.hasValue
            // Its last entry was deleted from here.
            ? Message(sentence: texts.loanGone)
            : const SizedBox.shrink(),
      ),
    );
  }
}

class _InOneCurrency extends ConsumerWidget {
  const new(this.loans, {required this.of});

  final LoansOf loans;

  /// How many currencies there are with this person.
  final int of;

  Future<void> _settle(BuildContext context, WidgetRef ref) async {
    final texts = context.texts;
    final messenger = undoMessenger(context);
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final LoansOf(:name, :personId, :currency) = loans;
    final now = loans.trail.now;
    final isSure = await ask(
      context,
      title: texts.loanSettleAsk(name),
      body: (context) => context.owed(now, name, say: texts.loanSettleBody),
      yes: texts.loanSettle,
      no: texts.cancel,
    );
    if (isSure != true || !context.mounted) return;
    String? id;
    final isDone = await tryToSave(
      context,
      () async => id = await store.loans.settle(personId, currency, change()),
    );
    if (!isDone) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.loanSettledNow(name),
      onUndo: () => store.loans.takeBack(id!, change()),
    );
  }

  Future<void> _takeBack(BuildContext context, WidgetRef ref, String id) async {
    final texts = context.texts;
    final messenger = undoMessenger(context);
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    if (!await tryToSave(context, () => store.loans.takeBack(id, change()))) {
      return;
    }
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.loanTakenBack,
      onUndo: () => store.loans.bringBack(id, change()),
    );
  }

  /// A part of what was lent since nothing was owed is owed no more: it came
  /// back, or the user owed it before.
  bool get _isOwedInPart {
    final LoanTrail(:now, :lines, :gifts, :coming) = loans.trail;
    if (now.isZero || now.isNegative || gifts.isNotEmpty || coming != null) {
      return false;
    }
    return lines.reversed
        .takeWhile((line) => !line.isSettled)
        .any((line) => line.way == LoanWay.lent && line.pair == null);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final LoansOf(:name, :trail, :currency) = loans;
    final last = trail.lastSaid;
    void write({required bool isGiven}) => unawaited(
      openLoan(
        context,
        ref,
        person: name,
        currency: currency,
        isGiven: isGiven,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (of > 1)
                FormTitle(context.currencyName(currency))
              else
                const SizedBox(height: 8),
              WholeWords(
                context.owed(trail.now, name),
                style: theme.textTheme.titleLarge,
              ),
              if (trail.coming case final coming?) ...[
                const SizedBox(height: 4),
                WholeWords(
                  context.owed(
                    trail.now + trail.expected,
                    name,
                    say: texts.loanExpected,
                  ),
                ),
                if (!trail.now.isZero)
                  Text(
                    texts.loanComing(
                      context.dayInside(coming.day, today: today),
                    ),
                  ),
              ],
              const SizedBox(height: 8),
              Chips(
                children: [
                  for (final (isGiven, text) in [
                    (true, texts.loanGive),
                    (false, texts.loanReceive),
                  ])
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: ChipText(text),
                      onPressed: () => write(isGiven: isGiven),
                    ),
                  if (trail.canSettle)
                    ActionChip(
                      avatar: const Icon(Icons.done_all, size: 18),
                      label: ChipText(texts.loanSettle),
                      onPressed: () => _settle(context, ref),
                    ),
                  if (trail.gifts.isNotEmpty)
                    ActionChip(
                      avatar: const Icon(Icons.card_giftcard, size: 18),
                      label: ChipText(texts.loanWasGift),
                      onPressed: () => unawaited(
                        openPage(context, LoanGiftsForm(loans), isForm: true),
                      ),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.history, size: 18),
                    label: ChipText(texts.loanStart),
                    onPressed: () => openLoanStart(
                      context,
                      person: name,
                      currency: currency,
                    ),
                  ),
                ],
              ),
              if (_isOwedInPart) ...[
                const SizedBox(height: 8),
                Text(texts.loanNoGift),
              ],
              if (trail.lines.isNotEmpty) FormTitle(texts.loanTrail),
            ],
          ),
        ),
        for (final line in trail.lines.reversed)
          if (line.move.id == last?.id)
            Row(
              children: [
                Expanded(child: _line(context, ref, line, today: today)),
                IconButton(
                  tooltip: texts.loanTakeBack(texts.loanLine(line.way.name)),
                  icon: const Icon(Icons.undo),
                  onPressed: () => _takeBack(context, ref, line.move.id),
                ),
              ],
            )
          else
            _line(context, ref, line, today: today),
        if (loans.gifts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FormTitle(texts.loanGifts),
          ),
        for (final (:entryId, :day, :amount) in loans.gifts)
          LedgerTile(
            title: context.dayInside(day, today: today),
            money: amount,
            onTap: () => openPayment(context, ref, entryId),
          ),
      ],
    );
  }

  Widget _line(
    BuildContext context,
    WidgetRef ref,
    LoanLine line, {
    required Day today,
  }) {
    final texts = context.texts;
    final move = line.move;
    String day(Day day) => context.dayInside(day, today: today);
    final isBack =
        line.way == LoanWay.cameBack || line.way == LoanWay.givenBack;
    return LedgerTile(
      title: texts.loanLine(line.way.name),
      subtitle: [
        day(move.day),
        if (line.pair case final pair?)
          texts.loanPair('$isBack', day(pair.day)),
        ?loans.notes[move.id],
        [
          texts.loanSide(sideOf(line.after)),
          if (!line.isSettled) context.money(line.after.abs()),
        ].join(' '),
      ].join(' · '),
      money: move.amount.abs(),
      onTap: move.from == LoanFrom.entry
          ? () => openPayment(context, ref, move.id)
          : null,
    );
  }
}
