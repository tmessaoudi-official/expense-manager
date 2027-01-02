import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/receipts/receipt_photos.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/receipts/add_receipt.dart';
import 'package:expense_manager/ui/receipts/receipt_counted.dart';
import 'package:expense_manager/ui/receipts/receipt_line_form.dart';
import 'package:expense_manager/ui/receipts/receipt_parts.dart';
import 'package:expense_manager/ui/receipts/receipt_photo.dart';
import 'package:expense_manager/ui/receipts/receipt_share_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The receipt of an [entry] that is saved, or the way to give it one
/// (`SCR-007`).
class EntryReceipt extends ConsumerWidget {
  const new(this.entry, {this.canAdd = true, super.key});

  final Payment entry;

  /// Whether one without a receipt can be given one.
  final bool canAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final held = ref.watch(receiptOfProvider(entry.id!));
    if (!held.hasValue) return const SizedBox.shrink();
    if (held.value case final kept?) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.receipt_long_outlined),
        title: Text(texts.receiptOne),
        subtitle: Text(
          kept.photo == null ? texts.receiptPhotoGone : texts.receiptSee,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openPage(context, KeptReceiptScreen(entry.id!)),
      );
    }
    if (!canAdd || !entry.amount.isNegative) return const SizedBox.shrink();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        icon: const Icon(Icons.photo_camera_outlined),
        label: Text(texts.receiptAdd),
        onPressed: () => addReceipt(
          context,
          of: (
            entry: entry,
            // Here, for the page under this one is not seen.
            told: (sentence) {
              if (context.mounted) tell(context, sentence);
            },
          ),
        ),
      ),
    );
  }
}

/// The photo of a receipt and what was read of it, once it is saved.
class KeptReceiptScreen extends ConsumerWidget {
  const new(this.entryId, {super.key});

  final String entryId;

  Future<void> _detach(BuildContext context, WidgetRef ref, String id) async {
    final texts = context.texts;
    final navigator = Navigator.of(context);
    final isSure = await confirm(
      context,
      title: texts.receiptDetachTitle,
      body: texts.receiptDetachBody,
      action: texts.receiptDetach,
    );
    if (!isSure || !context.mounted) return;
    final isDone = await tryToSave(
      context,
      () => ref.read(receiptDeskProvider).detach(id),
    );
    if (isDone && navigator.mounted) navigator.pop();
  }

  /// What it was made of, then where it went. Null when neither is known.
  String? _under(BuildContext context, KeptLine line, Category? category) {
    final said = [
      ?countedSaid(
        context,
        quantityMilli: line.quantityMilli,
        unit: line.unit,
        unitPrice: line.unitPrice,
        currency: line.amount.currency,
      ),
      ?category?.nameIn(context.language),
    ];
    return said.isEmpty ? null : said.join('\n');
  }

  Future<void> _fix(
    BuildContext context,
    WidgetRef ref,
    String id,
    int order,
    KeptLine line,
  ) => fixLine(
    context,
    (
      printed: line.printed,
      name: line.read,
      amount: line.amountRead ?? line.amount,
      said: (
        name: line.label == line.read ? null : line.label,
        amount: line.amountRead == null ? null : line.amount,
      ),
      known: null,
      isInEntry: line.categoryId != null,
      isSaved: true,
    ),
    canCost: (amount) => amount.isNegative == line.amount.isNegative,
    onSaid: (said) async {
      await ref.read(receiptDeskProvider).say(id, order, said);
      if (context.mounted) ref.invalidate(receiptLinesProvider(id));
    },
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final held = ref.watch(receiptOfProvider(entryId));
    final kept = held.value;
    final lines = kept == null
        ? null
        : ref.watch(receiptLinesProvider(kept.id)).value;
    final categories = {
      for (final one
          in ref.watch(categoriesProvider).value ?? const <Category>[])
        one.id: one,
    };
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.receiptOne),
        actions: [
          if (lines != null && lines.isNotEmpty) const AmountsEye(),
          if (kept != null)
            IconButton(
              tooltip: texts.receiptDetach,
              icon: const Icon(Icons.link_off),
              onPressed: () => _detach(context, ref, kept.id),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: held.hasError
          ? Message(sentence: texts.notRead)
          : ListView(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (kept != null) _photo(context, ref, kept.photo),
                      if (lines != null && lines.isEmpty)
                        ReceiptNote(texts.receiptNoLines)
                      else if (lines != null)
                        ReceiptNote(texts.receiptFixHint),
                    ],
                  ),
                ),
                for (final (order, line)
                    in (lines ?? const <KeptLine>[]).indexed)
                  LedgerTile(
                    title: line.label,
                    subtitle: _under(
                      context,
                      line,
                      categories[line.categoryId],
                    ),
                    money: line.amount,
                    onTap: () => _fix(context, ref, kept!.id, order, line),
                  ),
                if (kept != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ShareReceipt(kept.id),
                  ),
              ],
            ),
    );
  }

  Widget _photo(BuildContext context, WidgetRef ref, ReceiptPhoto? photo) {
    final texts = context.texts;
    if (photo == null) return ReceiptNote(texts.receiptPhotoGone);
    final held = ref.watch(receiptPhotoProvider(photo));
    if (held.isLoading) return const SizedBox(height: ReceiptStrip.height);
    if (held.hasError) {
      return ReceiptNote(
        held.error is PhotosLocked ? texts.receiptLocked : texts.notRead,
      );
    }
    return switch (held.value) {
      final bytes? => ReceiptStrip(bytes),
      null => ReceiptNote(
        photo.mime == pdfType ? texts.receiptPdfAway : texts.receiptPhotoAway,
      ),
    };
  }
}
