import 'dart:typed_data';

import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:material_ui/material_ui.dart';

/// The photo of a receipt at the top of what was read of it. A tap shows all of
/// it.
class ReceiptStrip extends StatelessWidget {
  const new(this.photo, {super.key});

  final Uint8List photo;

  static const double height = 170;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    void open() => openPhoto(context, photo);
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(
              photo,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              // It is drawn at the width of the phone, not of the photo.
              cacheWidth:
                  (MediaQuery.widthOf(context) *
                          MediaQuery.devicePixelRatioOf(context))
                      .round(),
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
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

Future<void> openPhoto(BuildContext context, Uint8List photo) =>
    openPage(context, PhotoScreen(photo), isForm: true);

/// The whole photo, that two fingers make larger.
class PhotoScreen extends StatelessWidget {
  const new(this.photo, {super.key});

  final Uint8List photo;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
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
