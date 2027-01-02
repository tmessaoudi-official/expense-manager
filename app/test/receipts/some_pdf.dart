import 'dart:convert';
import 'dart:typed_data';

/// Words at a place of a page, counted from its top left, in points.
typedef Written = ({double x, double y, String words});

/// A PDF of [pages], as a till makes one: each is its size and what is written
/// on it, in letters of ten points. One that [isOnItsSide] is written from its
/// bottom to its top, and says that it is to be turned.
Uint8List somePdf(
  List<({double width, double height, List<Written> words})> pages, {
  bool isLocked = false,
  bool isOnItsSide = false,
}) {
  final parts = <String>[];
  int add(String part) {
    parts.add(part);
    return parts.length;
  }

  final font = add(
    '<</Type/Font/Subtype/Type1/BaseFont/Courier/Encoding/WinAnsiEncoding>>',
  );
  final tree = font + 1 + pages.length * 2;
  final kids = <int>[];
  for (final (:width, :height, :words) in pages) {
    final drawn = StringBuffer();
    for (final (:x, :y, words: written) in words) {
      final at = isOnItsSide ? '0 1 -1 0 $y $x' : '1 0 0 1 $x ${height - y}';
      drawn.writeln('BT /F 10 Tf $at Tm ($written) Tj ET');
    }
    final size = isOnItsSide ? '$height $width' : '$width $height';
    final stream = add('<</Length ${drawn.length}>>stream\n$drawn\nendstream');
    kids.add(
      add(
        '<</Type/Page /Parent $tree 0 R /MediaBox [0 0 $size] '
        '/Rotate ${isOnItsSide ? 90 : 0} /Contents $stream 0 R '
        '/Resources <</Font <</F $font 0 R>>>>>>',
      ),
    );
  }
  add(
    '<</Type/Pages /Count ${kids.length} '
    '/Kids [${kids.map((kid) => '$kid 0 R').join(' ')}]>>',
  );
  final root = add('<</Type/Catalog/Pages $tree 0 R>>');
  // No password opens this one.
  final lock = isLocked
      ? add('<</Filter/Standard/V 1/R 2/P -4/O<${'00' * 32}>/U<${'11' * 32}>>>')
      : null;
  final text = StringBuffer('%PDF-1.4\n');
  final starts = <int>[];
  for (final (at, part) in parts.indexed) {
    starts.add(text.length);
    text.write('${at + 1} 0 obj$part\nendobj\n');
  }
  final table = text.length;
  text
    ..write('xref\n0 ${parts.length + 1}\n0000000000 65535 f \n')
    ..writeAll([
      for (final start in starts) '${'$start'.padLeft(10, '0')} 00000 n \n',
    ])
    ..write('trailer<</Size ${parts.length + 1}/Root $root 0 R')
    ..write(
      lock == null ? '' : '/Encrypt $lock 0 R/ID[<${'00' * 16}><${'00' * 16}>]',
    )
    ..write('>>\nstartxref\n$table\n%%EOF\n');
  return latin1.encode('$text');
}

/// A page as narrow as a receipt, with [lines] one under the other.
Uint8List pdfOf(List<String> lines) => somePdf([
  (
    width: 226,
    height: 40.0 + lines.length * 14,
    words: [
      for (final (at, line) in lines.indexed)
        (x: 10, y: 24.0 + at * 14, words: line),
    ],
  ),
]);
