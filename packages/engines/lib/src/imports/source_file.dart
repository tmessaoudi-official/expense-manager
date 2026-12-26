import 'dart:convert';
import 'dart:typed_data';

import 'package:engines/src/imports/source_cell.dart';

/// What the bytes of a file are, whatever its name says (`ENG-015` rule 1).
enum SourceFormat {
  /// Rows of text: a CSV file, by any delimiter.
  text,

  /// An `.xlsx` file is one. What is inside tells whether it is that.
  zip,

  /// The `.xls` of before 2007.
  oldExcel,

  /// PDF, OFX, QIF, a page of the web, or nothing that is known.
  other,
}

enum TextEncoding {
  utf8('utf-8'),
  windows1252('windows-1252');

  new(this.label);

  /// As `ImportProfile.encoding` keeps it.
  final String label;
}

const _zip = [0x50, 0x4b, 3, 4];
const _compound = [0xd0, 0xcf, 0x11, 0xe0, 0xa1, 0xb1, 0x1a, 0xe1];
final _otherText = RegExp('^(?:%PDF|<|OFXHEADER|!Type:|!Account)');

SourceFormat formatOf(Uint8List bytes) {
  if (_startsWith(bytes, _zip)) return SourceFormat.zip;
  if (_startsWith(bytes, _compound)) return SourceFormat.oldExcel;
  final text = decodeText(bytes)?.text.trimLeft();
  return text == null || text.isEmpty || _otherText.hasMatch(text)
      ? SourceFormat.other
      : SourceFormat.text;
}

bool _startsWith(Uint8List bytes, List<int> start) {
  if (bytes.length < start.length) return false;
  for (var i = 0; i < start.length; i++) {
    if (bytes[i] != start[i]) return false;
  }
  return true;
}

/// Rule 2: UTF-8 when the bytes are, else Windows-1252, which can be anything.
/// Null when it is no text of one of the two: neither ever writes a zero.
({String text, TextEncoding encoding})? decodeText(Uint8List bytes) {
  if (bytes.contains(0)) return null;
  try {
    // The mark of the encoding at the start is left out by the decoder.
    return (text: utf8.decode(bytes), encoding: TextEncoding.utf8);
  } on FormatException {
    return (
      text: String.fromCharCodes([
        for (final byte in bytes)
          if (byte >= 0x80 && byte < 0xa0) _windows1252[byte - 0x80] else byte,
      ]),
      encoding: TextEncoding.windows1252,
    );
  }
}

/// Bytes 80 to 9F, the only ones where Windows-1252 is not Latin 1. The five
/// it leaves empty stay what they are.
/// [Source: https://encoding.spec.whatwg.org/index-windows-1252.txt]
const _windows1252 = [
  0x20ac, 0x81, 0x201a, 0x192, 0x201e, 0x2026, 0x2020, 0x2021, //
  0x2c6, 0x2030, 0x160, 0x2039, 0x152, 0x8d, 0x17d, 0x8f, //
  0x90, 0x2018, 0x2019, 0x201c, 0x201d, 0x2022, 0x2013, 0x2014, //
  0x2dc, 0x2122, 0x161, 0x203a, 0x153, 0x9d, 0x17e, 0x178,
];

const _delimiters = [';', '\t', ','];

/// Enough rows to see how the others are cut.
const _sample = 50;

/// Which of `;`, `,` and tab cuts most rows of [text] in the same number of
/// fields. Null when none gives the three a statement needs.
String? delimiterOf(String text) {
  String? best;
  var most = (rows: 0, cuts: 0);
  for (final delimiter in _delimiters) {
    final counts = <int, int>{};
    for (final cuts in _cuts(text, delimiter).take(_sample)) {
      if (cuts >= 2) counts[cuts] = (counts[cuts] ?? 0) + 1;
    }
    for (final MapEntry(key: cuts, value: rows) in counts.entries) {
      if (rows > most.rows || rows == most.rows && cuts > most.cuts) {
        most = (rows: rows, cuts: cuts);
        best = delimiter;
      }
    }
  }
  return best;
}

/// How often each row that holds something is cut, by [delimiter].
Iterable<int> _cuts(String text, String delimiter) sync* {
  var cuts = 0;
  var start = 0;
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (_isLineEnd(char)) {
      if (i > start) yield cuts;
      cuts = 0;
      start = i + 1;
    } else if (char == delimiter) {
      cuts++;
    } else if (char == '"' &&
        (i == start || _delimiters.contains(text[i - 1]))) {
      // Which one cuts is not known yet, so the field may follow any of them.
      i = _closing(text, i, _delimiters) ?? i;
    }
  }
  if (text.length > start) yield cuts;
}

/// The rows of [text] and their fields, as RFC 4180 writes them. A line that
/// is blank is left out, and the others keep their number.
///
/// A quote that nothing closes is a character like another: the rows behind it
/// would else be lost in one field.
List<SourceRow> splitRows(String text, String delimiter) {
  final rows = <SourceRow>[];
  var cells = <SourceCell>[];
  var line = 1;
  var next = 1;
  var start = 0;
  String? quoted;

  void endCell(int end) {
    cells.add(TextCell(quoted ?? text.substring(start, end)));
    quoted = null;
    start = end + 1;
  }

  void endRow(int end) {
    endCell(end);
    if (cells.length > 1 || cells.single.text.isNotEmpty) {
      rows.add((line: line, cells: cells));
    }
    cells = [];
    line = next;
  }

  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (_isLineEnd(char)) {
      next++;
      endRow(i);
      if (char == '\r' && i + 1 < text.length && text[i + 1] == '\n') {
        start = ++i + 1;
      }
    } else if (char == delimiter) {
      endCell(i);
    } else if (char == '"' && i == start) {
      final end = _closing(text, i, [delimiter]);
      if (end == null) continue;
      final held = text.substring(i + 1, end);
      next += _lineEnds.allMatches(held).length;
      quoted = held.replaceAll('""', '"');
      i = end;
    }
  }
  if (text.length > start || cells.isNotEmpty) endRow(text.length);
  return rows;
}

final _lineEnds = RegExp('\r\n|\r|\n');

bool _isLineEnd(String char) => char == '\n' || char == '\r';

/// The quote that closes the field opened at [open]: the first that is not
/// doubled, when the field ends there.
int? _closing(String text, int open, List<String> delimiters) {
  for (var i = open + 1; i < text.length; i++) {
    if (text[i] != '"') continue;
    if (i + 1 == text.length) return i;
    final next = text[i + 1];
    if (next == '"') {
      i++;
      continue;
    }
    return _isLineEnd(next) || delimiters.contains(next) ? i : null;
  }
  return null;
}
