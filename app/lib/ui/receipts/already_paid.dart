import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/receipts/receipt_photo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Asks whether a receipt is one of the payments that are in the ledger
/// [already], so that it is not counted twice (`CAP-007` acceptance 6).
class AlreadyPaid extends ConsumerWidget {
  const new({
    required this.hand,
    required this.already,
    required this.onEntry,
    required this.onOther,
    super.key,
  });

  final ReceiptAtHand hand;
  final List<PaidAlready> already;
  final ValueChanged<PaidAlready> onEntry;

  /// It is another purchase.
  final VoidCallback onOther;

  /// More than these are no help.
  static const _most = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final accounts = {
      for (final AccountBalance(:account)
          in ref.watch(accountsProvider).value ?? const <AccountBalance>[])
        account.id: account,
    };
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hand.photo case final photo?)
                ReceiptStrip(photo, isBeingRead: true),
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: WholeWords(
                  texts.receiptAlreadyAsk(
                    context.money(hand.draft!.total!.abs(), isTyped: true),
                  ),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ],
          ),
        ),
        for (final it in already.take(_most))
          LedgerTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: it.entry.payee ?? it.entry.rawText ?? texts.kindExpense,
            subtitle: [
              context.day(it.entry.day, today: today),
              ?accounts[it.entry.accountId]?.title,
              if (it.part != null) texts.receiptPart,
            ].join(' · '),
            money: it.entry.foreign?.original ?? it.entry.amount,
            onTap: () => onEntry(it),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              onPressed: onOther,
              child: Text(texts.receiptOther),
            ),
          ),
        ),
      ],
    );
  }
}
