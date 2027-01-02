import 'package:expense_manager/platform/file_to_share.dart';
import 'package:expense_manager/receipts/receipt_photos.dart';
import 'package:expense_manager/receipts/receipt_share.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/who_is_there.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/receipts/receipt_parts.dart';
import 'package:expense_manager/ui/receipts/receipt_photo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The way to [ReceiptShareScreen], on each page of a receipt.
class ShareReceipt extends StatelessWidget {
  const new(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.share_outlined),
        label: Text(context.texts.receiptShare),
        onPressed: () =>
            openPage(context, ReceiptShareScreen(id), isForm: true),
      ),
    ),
  );
}

/// What a receipt would be given as, before it goes anywhere (`CAP-007`
/// acceptance 14).
class ReceiptShareScreen extends ConsumerStatefulWidget {
  const new(this.id, {super.key});

  final String id;

  @override
  ConsumerState<ReceiptShareScreen> createState() => _ReceiptShareState();
}

class _ReceiptShareState extends ConsumerState<ReceiptShareScreen> {
  bool _isGiving = false;

  Future<void> _give(SharedReceipt receipt) async {
    if (_isGiving) return;
    setState(() => _isGiving = true);
    final texts = context.texts;
    try {
      // As before any file of the ledger leaves the app.
      if (!await isKnown(context, ref) || !mounted) return;
      await ref
          .read(fileToShareProvider)
          .give(
            'ticket.zip', // not shown: a file name
            zippedReceipt(receipt),
            from: Offset.zero & MediaQuery.sizeOf(context),
          );
      // Whatever the phone answers, nothing more is known than this.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      if (mounted) tell(context, texts.receiptShareFailed);
    } finally {
      if (mounted) setState(() => _isGiving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final held = ref.watch(receiptToShareProvider(widget.id));
    final receipt = held.value;
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: PageTitle(texts.receiptShareTitle),
        actions: const [AmountsEye(), SizedBox(width: 8)],
      ),
      body: held.hasError
          ? Message(
              sentence: held.error is PhotosLocked
                  ? texts.receiptLocked
                  : texts.notRead,
            )
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      children: [
                        if (receipt != null) ..._what(context, receipt),
                      ],
                    ),
                  ),
                  SaveBar(
                    label: texts.receiptShareSend,
                    onSave: receipt == null || _isGiving
                        ? null
                        : () => _give(receipt),
                  ),
                ],
              ),
            ),
    );
  }

  List<Widget> _what(BuildContext context, SharedReceipt receipt) {
    final texts = context.texts;
    final (:pictures, :lines) = receipt;
    return [
      WholeWords(texts.receiptShareWhy),
      const SizedBox(height: 8),
      ReceiptNote(texts.receiptShareLook, isToLookAt: true),
      FormTitle(texts.receiptSharePhoto),
      if (pictures.isEmpty)
        ReceiptNote(texts.receiptPhotoGone)
      else ...[
        for (final picture in pictures)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ReceiptStrip(picture),
          ),
        Text(
          texts.receiptShareSmaller,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
      FormTitle(texts.receiptShareText),
      if (lines.isEmpty)
        ReceiptNote(texts.receiptNoLines)
      // It is all amounts.
      else if (AmountsScope.hides(context))
        ReceiptNote(texts.receiptShareHidden)
      else
        SelectableText(lines.join('\n')),
    ];
  }
}
