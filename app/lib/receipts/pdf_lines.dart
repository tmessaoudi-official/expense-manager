import 'dart:math';

/// A letter of a page: where it begins and ends, the height of the line it
/// stands on, counted from the top, and how large it is.
typedef Glyph = ({
  int code,
  double left,
  double right,
  double base,
  double size,
});

/// The lines of a page, from its top, each from its left. A till may write all
/// the names first and all the prices after: only their places say what stands
/// beside what.
List<String> linesOf(Iterable<Glyph> glyphs) {
  final rows = <List<Glyph>>[];
  final letters = [
    for (final one in glyphs)
      if (one.code >= 32 && one.size > 0) one,
  ]..sort((a, b) => a.base.compareTo(b.base));
  for (final one in letters) {
    final row = rows.lastOrNull;
    final isBeside =
        row != null &&
        one.base - row.first.base <= _slope * min(one.size, row.first.size);
    if (isBeside) {
      row.add(one);
    } else {
      rows.add([one]);
    }
  }
  return [
    for (final row in rows)
      if (_written(row) case final line when line.isNotEmpty) line,
  ];
}

/// How far from its line a letter may stand, in letters. Two lines are at least
/// one letter apart.
const _slope = 0.4;

/// A hole of so many letters is a space, and a column when it is wide.
const _space = 0.25;
const _column = 2.0;

/// So near to the same letter, it is the same one, drawn twice to look bold.
const _bold = 0.15;

String _written(List<Glyph> row) {
  row.sort((a, b) => a.left.compareTo(b.left));
  final line = <int>[];
  Glyph? last;
  for (final one in row) {
    final before = last;
    if (before != null) {
      if (one.code == before.code &&
          one.left - before.left < _bold * one.size) {
        continue;
      }
      final hole = (one.left - before.right) / one.size;
      if (hole > _space && !_isSpace(before.code) && !_isSpace(one.code)) {
        line.addAll([32, if (hole > _column) 32]);
      }
    }
    line.add(_isSpace(one.code) ? 32 : one.code);
    last = one;
  }
  return String.fromCharCodes(_turned(line)).trim();
}

bool _isSpace(int code) => code == 32 || code == 0xA0;

bool _isRightToLeft(int code) =>
    code >= 0x590 && code <= 0x8FF && !(code >= 0x660 && code <= 0x669) ||
    code >= 0xFB1D && code <= 0xFEFC;

/// Words of Arabic were met from their end: each run of them is turned round.
List<int> _turned(List<int> line) {
  final turned = <int>[];
  for (var at = 0; at < line.length;) {
    if (!_isRightToLeft(line[at])) {
      turned.add(line[at++]);
      continue;
    }
    var end = at + 1;
    for (var next = end; next < line.length; next++) {
      if (_isRightToLeft(line[next])) end = next + 1;
      if (!_isRightToLeft(line[next]) && line[next] != 32) break;
    }
    turned.addAll(line.sublist(at, end).reversed);
    at = end;
  }
  return turned;
}
