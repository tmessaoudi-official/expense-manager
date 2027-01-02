import 'dart:typed_data';

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/receipt_pictures.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/receipts/receipt_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Asks where the photo of a receipt comes from, and shows it (`CAP-007`). In
/// the place of the page of [context] when it is one [isInstead], and of the
/// drafts [instead] when there is one. It is the receipt [of] an entry that is
/// there, or of a new one.
Future<void> addReceipt(
  BuildContext context, {
  bool isInstead = false,
  Set<String> instead = const {},
  ReceiptOf? of,
}) async {
  final way = await showSheet<_Way>(
    context,
    _Ways(offersDrafts: instead.isEmpty),
  );
  if (way == null || !context.mounted) return;
  final page = switch (way) {
    _Again(:final id) => ReceiptScreen.again(id, of: of),
    _Photo(:final bytes) => ReceiptScreen(bytes, instead: instead, of: of),
  };
  await (isInstead
      ? replaceForm(context, page)
      : openPage(context, page, isForm: true));
}

sealed class _Way {
  const new();
}

final class _Photo extends _Way {
  const new(this.bytes);

  final Uint8List bytes;
}

/// One that waits already.
final class _Again extends _Way {
  const new(this.id);

  final String id;
}

enum _From { camera, pictures, files }

class _Ways extends ConsumerStatefulWidget {
  const new({required this.offersDrafts});

  /// Not in the place of one of them.
  final bool offersDrafts;

  @override
  ConsumerState<_Ways> createState() => _WaysState();
}

class _WaysState extends ConsumerState<_Ways> {
  bool _isAsking = false;
  bool _hasNoCamera = false;

  /// The way that gave a photo that could not be read.
  _From? _unread;
  bool _isTooLarge = false;

  Future<void> _ask(_From way, Future<Uint8List?> Function() from) async {
    if (_isAsking) return;
    final navigator = Navigator.of(context);
    setState(() {
      _isAsking = true;
      _hasNoCamera = false;
      _isTooLarge = false;
      _unread = null;
    });
    try {
      final photo = await from();
      if (!mounted) return;
      if (photo != null) return navigator.pop(_Photo(photo));
    } on NoCamera {
      if (mounted) setState(() => _hasNoCamera = true);
    } on FileTooLarge {
      if (mounted) setState(() => _isTooLarge = true);
    } on PhotoNotRead {
      if (mounted) setState(() => _unread = way);
    } finally {
      if (mounted) setState(() => _isAsking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final pictures = ref.watch(receiptPicturesProvider);
    final drafts = widget.offersDrafts
        ? ref.watch(receiptDraftsProvider).value ?? const <KeptReceipt>[]
        : const <KeptReceipt>[];
    final today = ref.watch(todayProvider);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        _padded(FormTitle(texts.receiptAdd)),
        LedgerTile(
          leading: const Icon(Icons.photo_camera_outlined),
          title: texts.receiptTake,
          subtitle: _hasNoCamera
              ? texts.receiptNoCamera
              : _unread == _From.camera
              ? texts.receiptNotOpened
              : texts.receiptTakeHint,
          onTap: () => _ask(.camera, pictures.take),
        ),
        LedgerTile(
          leading: const Icon(Icons.image_outlined),
          title: texts.receiptPick,
          subtitle: _unread == _From.pictures
              ? texts.receiptNotOpened
              : texts.receiptPickHint,
          onTap: () => _ask(.pictures, pictures.pick),
        ),
        LedgerTile(
          leading: const Icon(Icons.picture_as_pdf_outlined),
          title: texts.receiptFile,
          subtitle: _isTooLarge
              ? texts.receiptFileTooLarge
              : _unread == _From.files
              ? texts.receiptFileNotOpened
              : texts.receiptFileHint,
          onTap: () => _ask(.files, pictures.file),
        ),
        _padded(Text(texts.receiptPrivate)),
        if (drafts.isNotEmpty) _padded(FormTitle(texts.receiptWaiting)),
        for (final KeptReceipt(:id, :begunAt) in drafts)
          LedgerTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: texts.receiptOf(
              context.shortDay(dayOf(begunAt.toLocal()), today: today),
            ),
            onTap: () => Navigator.of(context).pop(_Again(id)),
          ),
      ],
    );
  }
}

Widget _padded(Widget child) =>
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);
