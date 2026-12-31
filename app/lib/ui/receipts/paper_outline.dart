import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:expense_manager/receipts/paper.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// The photo of a receipt with the four corners of its paper, that the user can
/// move and turn.
class PaperOutline extends StatefulWidget {
  const new({
    required this.photo,
    required this.paper,
    required this.onChanged,
    required this.onRetake,
    required this.onDone,
    super.key,
  });

  final Pixels photo;
  final Corners paper;
  final ValueChanged<Corners> onChanged;
  final VoidCallback onRetake;
  final VoidCallback onDone;

  @override
  State<PaperOutline> createState() => _PaperOutlineState();
}

class _PaperOutlineState extends State<PaperOutline> {
  ui.Image? _picture;

  @override
  void initState() {
    super.initState();
    unawaited(_draw());
  }

  @override
  void dispose() {
    _picture?.dispose();
    super.dispose();
  }

  Future<void> _draw() async {
    final Pixels(:width, :height, :bytes) = widget.photo;
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await ui.ImageDescriptor.raw(
      buffer,
      width: width,
      height: height,
      pixelFormat: ui.PixelFormat.rgba8888,
    ).instantiateCodec();
    final picture = (await codec.getNextFrame()).image;
    codec.dispose();
    if (!mounted) return picture.dispose();
    setState(() => _picture = picture);
  }

  /// The corners from the one at the top left of the text, as a clock turns.
  List<Spot> get _around => [
    widget.paper.topLeft,
    widget.paper.topRight,
    widget.paper.bottomRight,
    widget.paper.bottomLeft,
  ];

  static Corners _of(List<Spot> around) => (
    topLeft: around[0],
    topRight: around[1],
    bottomRight: around[2],
    bottomLeft: around[3],
  );

  /// Moves one corner. It stays where it is rather than cross another side.
  void _move(int corner, Offset by) {
    final around = _around;
    final from = around[corner];
    around[corner] = Point(
      (from.x + by.dx).clamp(0, 1),
      (from.y + by.dy).clamp(0, 1),
    );
    final paper = _of(around);
    if (isPaper(paper)) widget.onChanged(paper);
  }

  /// The text of the paper is read from another side.
  void _turn() {
    final [a, b, c, d] = _around;
    widget.onChanged(_of([d, a, b, c]));
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final Pixels(:width, :height) = widget.photo;
    return Column(
      children: [
        Expanded(
          child: Padding(
            // A corner at the edge is taken by a whole finger.
            padding: const EdgeInsets.all(_Handle.size / 2),
            child: Center(
              child: AspectRatio(
                aspectRatio: width / height,
                child: LayoutBuilder(
                  builder: (context, room) => _photo(context, room.biggest),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(texts.receiptOutlineHint),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                label: Text(texts.receiptRetake),
                onPressed: widget.onRetake,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.rotate_right),
                label: Text(texts.receiptTurn),
                onPressed: _turn,
              ),
              FilledButton.icon(
                icon: const Icon(Icons.check),
                label: Text(texts.receiptRead),
                onPressed: widget.onDone,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _photo(BuildContext context, Size size) {
    final texts = context.texts;
    final names = [
      texts.cornerTopLeft, texts.cornerTopRight, //
      texts.cornerBottomRight, texts.cornerBottomLeft,
    ];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _Outline(
              _picture,
              _around,
              Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        for (final (corner, at) in _around.indexed)
          Positioned(
            left: at.x * size.width - _Handle.size / 2,
            top: at.y * size.height - _Handle.size / 2,
            child: _Handle(
              name: names[corner],
              onMoved: (by) => _move(
                corner,
                Offset(by.dx / size.width, by.dy / size.height),
              ),
            ),
          ),
      ],
    );
  }
}

class _Handle extends StatelessWidget {
  const new({required this.name, required this.onMoved});

  static const double size = 48;

  /// How far one step of a screen reader goes.
  static const double _step = 12;

  final String name;
  final ValueChanged<Offset> onMoved;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final colours = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: name,
      customSemanticsActions: {
        for (final (words, by) in [
          (texts.cornerUp, const Offset(0, -_step)),
          (texts.cornerDown, const Offset(0, _step)),
          (texts.cornerLeft, const Offset(-_step, 0)),
          (texts.cornerRight, const Offset(_step, 0)),
        ])
          CustomSemanticsAction(label: words): () => onMoved(by),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onPanUpdate: (move) => onMoved(move.delta),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colours.surface,
                border: Border.all(color: colours.primary, width: 3),
              ),
              child: const SizedBox.square(dimension: 22),
            ),
          ),
        ),
      ),
    );
  }
}

class _Outline extends CustomPainter {
  const new(this.picture, this.around, this.colour);

  final ui.Image? picture;
  final List<Spot> around;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    if (picture case final picture?) {
      canvas.drawImageRect(
        picture,
        Offset.zero & Size(picture.width * 1, picture.height * 1),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    final corners = [
      for (final spot in around)
        Offset(spot.x * size.width, spot.y * size.height),
    ];
    final paper = Path()..addPolygon(corners, true);
    canvas
      ..drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(Offset.zero & size),
          paper,
        ),
        Paint()..color = const Color(0x80000000),
      )
      ..drawPath(
        paper,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = colour,
      );
  }

  @override
  bool shouldRepaint(_Outline old) =>
      old.picture != picture || old.around != around || old.colour != colour;
}
