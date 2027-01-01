import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/receipts/receipt_pdf.dart';
import 'package:expense_manager/receipts/receipt_photos.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What goes to whoever looks at why a receipt was misread: its pictures, and
/// the lines as the reader gave them.
typedef SharedReceipt = ({List<Uint8List> pictures, List<String> lines});

/// The receipt of an identifier, to share. Null when it is not there any more.
/// Throws [PhotosLocked].
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final receiptToShareProvider = FutureProvider.autoDispose
    .family<SharedReceipt?, String>((ref, id) async {
      final kept = await ref.watch(storeProvider).receipts.read(id);
      if (kept == null) return null;
      final photo = switch (kept.photo) {
        final photo? => await ref.watch(receiptPhotoProvider(photo).future),
        null => null,
      };
      return (
        pictures: [
          // Its pages as they are drawn: a PDF holds more than it shows.
          if (photo != null && isPdf(photo))
            for (final page in await ref.watch(
              pdfPicturesProvider(photo).future,
            ))
              page.jpeg
          else
            ?photo,
        ],
        lines: kept.lines,
      );
    }, retry: (_, _) => null);

/// The one file that holds [receipt] (`CAP-007` acceptance 14).
Uint8List zippedReceipt(SharedReceipt receipt) {
  final archive = Archive();
  for (final (at, picture) in receipt.pictures.indexed) {
    archive.addFile(ArchiveFile.bytes('photo-${at + 1}.jpg', picture));
  }
  archive.addFile(
    ArchiveFile.bytes('texte.txt', utf8.encode(receipt.lines.join('\n'))),
  );
  return ZipEncoder().encodeBytes(archive);
}
