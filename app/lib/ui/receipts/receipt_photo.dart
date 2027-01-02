import 'dart:typed_data';

import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/receipts/receipt_pdf.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The photo of a receipt, or its PDF, at the top of what was read of it. A tap
/// shows all of it. While amounts are hidden, it is covered (`TRU-004`), but
/// for the one that is being read: it is compared to the paper.
class ReceiptStrip extends StatelessWidget {
  const new(this.photo, {this.isBeingRead = false, super.key});

  final Uint8List photo;
  final bool isBeingRead;

  static const double height = 170;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    if (!isBeingRead && AmountsScope.hides(context)) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: height),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AmountsCover(texts.receiptPhotoHidden),
        ),
      );
    }
    void open() => openPhoto(context, photo, isBeingRead: isBeingRead);
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (isPdf(photo)) _FirstPage(photo) else _top(context, photo),
            Material(
              type: MaterialType.transparency,
              child: InkWell(excludeFromSemantics: true, onTap: open),
            ),
            PositionedDirectional(
              end: 8,
              bottom: 8,
              child: Chips(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.zoom_in, size: 18),
                    label: ChipText(texts.receiptEnlarge),
                    onPressed: open,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The top of [picture], as wide as the page.
Widget _top(BuildContext context, Uint8List picture) => Image.memory(
  picture,
  fit: BoxFit.cover,
  alignment: Alignment.topCenter,
  // It is drawn at the width of the phone, not of the photo.
  cacheWidth:
      (MediaQuery.widthOf(context) * MediaQuery.devicePixelRatioOf(context))
          .round(),
  excludeFromSemantics: true,
  errorBuilder: (_, _, _) => const SizedBox.shrink(),
);

class _FirstPage extends ConsumerWidget {
  const new(this.file);

  final Uint8List file;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(pdfPicturesProvider(file)).value?.firstOrNull) {
        final picture? => _top(context, picture.jpeg),
        null => ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          child: const Icon(Icons.picture_as_pdf_outlined, size: 40),
        ),
      };
}

Future<void> openPhoto(
  BuildContext context,
  Uint8List photo, {
  required bool isBeingRead,
}) => openPage(
  context,
  PhotoScreen(photo, isBeingRead: isBeingRead),
  isForm: true,
);

/// The whole photo, or all the pages of the PDF, that two fingers make larger.
class PhotoScreen extends StatelessWidget {
  const new(this.photo, {required this.isBeingRead, super.key});

  final Uint8List photo;
  final bool isBeingRead;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    // The app was left while it was open.
    if (!isBeingRead && AmountsScope.hides(context)) {
      return Scaffold(
        appBar: AppBar(
          title: PageTitle(
            isPdf(photo) ? texts.receiptPdf : texts.receiptPhoto,
          ),
        ),
        body: SafeArea(
          child: SizedBox.expand(child: AmountsCover(texts.receiptPhotoHidden)),
        ),
      );
    }
    if (isPdf(photo)) return _PdfScreen(photo);
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.receiptPhoto)),
      body: SafeArea(
        child: InteractiveViewer(
          maxScale: 8,
          child: Center(
            child: Image.memory(
              photo,
              semanticLabel: texts.receiptPhoto,
              errorBuilder: (_, _, _) => Text(texts.receiptNotOpened),
            ),
          ),
        ),
      ),
    );
  }
}

class _PdfScreen extends ConsumerWidget {
  const new(this.file);

  final Uint8List file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final pictures = ref.watch(pdfPicturesProvider(file));
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.receiptPdf)),
      body: SafeArea(
        child: switch (pictures.value) {
          null when !pictures.hasError => const Center(
            child: CircularProgressIndicator(),
          ),
          final pictures? when pictures.isNotEmpty => LayoutBuilder(
            // It is as long as it needs to be, and is pushed up to be read.
            builder: (context, space) => InteractiveViewer.builder(
              minScale: 1,
              maxScale: 8,
              builder: (context, seen) => Semantics(
                image: true,
                label: texts.receiptPdf,
                // Never shorter than the page of the app: two fingers would
                // make it larger until it is not, and never smaller again.
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: space.maxHeight),
                  child: _Pages(
                    pictures,
                    width: space.maxWidth,
                    from: seen.point0.y - space.maxHeight,
                    to: seen.point2.y + space.maxHeight,
                  ),
                ),
              ),
            ),
          ),
          _ => Message(sentence: texts.receiptPdfNotShown),
        },
      ),
    );
  }
}

/// The pages one under the other, and only the pictures between [from] and
/// [to]: ten long pages would fill the memory of the phone.
class _Pages extends StatelessWidget {
  const new(
    this.pictures, {
    required this.width,
    required this.from,
    required this.to,
  });

  final List<PdfPicture> pictures;
  final double width;
  final double from;
  final double to;

  @override
  Widget build(BuildContext context) {
    final all = <Widget>[];
    var top = 0.0;
    for (final one in pictures) {
      final tall = width * one.height / one.width;
      all.add(
        SizedBox(
          width: width,
          height: tall,
          child: top < to && top + tall > from
              ? Image.memory(
                  one.jpeg,
                  fit: BoxFit.fill,
                  excludeFromSemantics: true,
                )
              : null,
        ),
      );
      top += tall;
    }
    return Column(mainAxisSize: MainAxisSize.min, children: all);
  }
}
