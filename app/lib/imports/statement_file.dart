import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:engines/engines.dart';
import 'package:xml/xml.dart';

/// Ten years of one account take a few megabytes.
const int largestFile = 20 * 1024 * 1024;

/// The most one part of an Excel file may take once unpacked. A small file can
/// say it holds gigabytes.
const int largestPart = 32 * 1024 * 1024;

/// What a file the user picked turned out to be.
sealed class StatementFile {
  const new();
}

typedef SourceSheet = ({String name, List<SourceRow> rows});

final class FileRows extends StatementFile {
  const new(this.sheets, {this.encoding, this.delimiter});

  /// One for a text file. For Excel, the sheets the user can see.
  final List<SourceSheet> sheets;

  /// Both are null for Excel.
  final TextEncoding? encoding;
  final String? delimiter;
}

enum FileRefusal {
  /// An `.xls`, or an `.xlsx` behind a password: both are written alike.
  oldExcel,

  /// Neither CSV nor Excel.
  unknown,
  damaged,
  tooLarge,
}

final class FileRefused extends StatementFile {
  const new(this.reason);

  final FileRefusal reason;
}

/// Opens a file by its content, whatever its name says (`ENG-015` rule 1).
StatementFile openStatement(Uint8List bytes) {
  if (bytes.length > largestFile) {
    return const FileRefused(FileRefusal.tooLarge);
  }
  switch (formatOf(bytes)) {
    case SourceFormat.oldExcel:
      return const FileRefused(FileRefusal.oldExcel);
    case SourceFormat.other:
      return const FileRefused(FileRefusal.unknown);
    case SourceFormat.text:
      final (:text, :encoding) = decodeText(bytes)!;
      final delimiter = delimiterOf(text);
      if (delimiter == null) return const FileRefused(FileRefusal.unknown);
      return FileRows(
        [(name: '', rows: splitRows(text, delimiter))],
        encoding: encoding,
        delimiter: delimiter,
      );
    case SourceFormat.zip:
      try {
        return FileRows(_Workbook(_Parts(bytes)).sheets());
      } on _Refusal catch (refusal) {
        return FileRefused(refusal.reason);
      } on FormatException {
        // What `archive` and `xml` throw at bytes they cannot read.
        return const FileRefused(FileRefusal.damaged);
      }
  }
}

final class _Refusal implements Exception {
  const new(this.reason);

  final FileRefusal reason;
}

/// The files inside the file.
final class _Parts {
  /// Every part is checked against its sum: a damaged amount is still a number.
  new(Uint8List bytes)
    : _files = {
        for (final file in ZipDecoder().decodeBytes(bytes, verify: true))
          file.name: file,
      };

  final Map<String, ArchiveFile> _files;

  XmlElement? read(String path) {
    final file = _files[path];
    if (file == null) return null;
    // No more than this size is ever unpacked, even when it is a lie.
    if (file.size > largestPart) throw const _Refusal(FileRefusal.tooLarge);
    return XmlDocument.parse(utf8.decode(file.content)).rootElement;
  }

  /// A part that another one names. The names have no sum of their own.
  XmlElement linked(String path) =>
      read(path) ?? (throw const _Refusal(FileRefusal.damaged));

  /// The targets of the links of [path], by identifier and by kind.
  ({Map<String, String> byId, Map<String, String> byKind}) links(String path) {
    final cut = path.lastIndexOf('/') + 1;
    final folder = path.substring(0, cut);
    final root = read('${folder}_rels/${path.substring(cut)}.rels');
    final byId = <String, String>{};
    final byKind = <String, String>{};
    for (final link in root?.childElements ?? const <XmlElement>[]) {
      final id = link.getAttribute('Id');
      final target = link.getAttribute('Target');
      final kind = link.getAttribute('Type')?.split('/').last;
      if (id == null || target == null || kind == null) continue;
      final full = Uri.parse('/$folder').resolve(target).path.substring(1);
      byId[id] = full;
      byKind[kind] = full;
    }
    return (byId: byId, byKind: byKind);
  }
}

/// An Excel workbook (ECMA-376 part 1, chapter 18): what a statement needs of
/// it, and nothing else.
final class _Workbook {
  new(this._parts);

  final _Parts _parts;
  List<String> _texts = const [];
  List<bool> _isDate = const [];
  bool _from1904 = false;

  List<SourceSheet> sheets() {
    final path = _parts.links('').byKind['officeDocument'];
    if (path == null) throw const _Refusal(FileRefusal.unknown);
    final book = _parts.linked(path);
    final links = _parts.links(path);
    _from1904 = _isTrue(book.child('workbookPr')?.getAttribute('date1904'));
    if (links.byKind['sharedStrings'] case final path?) {
      _texts = [for (final item in _parts.linked(path).all('si')) _text(item)];
    }
    if (links.byKind['styles'] case final path?) {
      _isDate = _dateStyles(_parts.linked(path));
    }
    final sheets = <SourceSheet>[
      for (final sheet in book.child('sheets')?.all('sheet') ?? _none)
        if ((sheet.getAttribute('state') ?? 'visible') == 'visible')
          if (_parts.linked(links.byId[_linkOf(sheet)] ?? '') case final root
              when root.localName == 'worksheet')
            (name: sheet.getAttribute('name') ?? '', rows: _rows(root)),
    ];
    // A document of Word is a zip too, and a workbook may hold only charts.
    if (sheets.isEmpty) throw const _Refusal(FileRefusal.unknown);
    return sheets;
  }

  static const _none = <XmlElement>[];

  /// `r:id`, whatever the letter before it.
  static String? _linkOf(XmlElement sheet) => sheet.attributes
      .where((it) => it.name.prefix != null && it.localName == 'id')
      .firstOrNull
      ?.value;

  List<SourceRow> _rows(XmlElement sheet) {
    final rows = <SourceRow>[];
    var line = 0;
    for (final row in sheet.child('sheetData')?.all('row') ?? _none) {
      line = int.tryParse(row.getAttribute('r') ?? '') ?? line + 1;
      final cells = <SourceCell>[];
      var column = 0;
      for (final cell in row.all('c')) {
        column = _columnOf(cell.getAttribute('r')) ?? column;
        if (column >= _widest) break;
        while (cells.length < column) {
          cells.add(const TextCell(''));
        }
        cells.add(_cell(cell));
        column++;
      }
      rows.add((line: line, cells: cells));
    }
    return rows;
  }

  /// Excel has 16,384 columns: a cell in the last one would make as many here.
  static const _widest = 256;

  SourceCell _cell(XmlElement cell) {
    final value = cell.child('v')?.innerText ?? '';
    switch (cell.getAttribute('t') ?? 'n') {
      case 's':
        final text = _at(_texts, int.parse(value));
        if (text == null) throw const _Refusal(FileRefusal.damaged);
        return TextCell(text);
      case 'inlineStr':
        return TextCell(switch (cell.child('is')) {
          final held? => _text(held),
          null => '',
        });
      case 'n' when value.isNotEmpty:
        final style = int.tryParse(cell.getAttribute('s') ?? '') ?? 0;
        final day = _at(_isDate, style) ?? false
            ? dayOfExcel(value, from1904: _from1904)
            : null;
        return day == null ? NumberCell(value) : DayCell(day);
      default:
        // The text of a formula, a date in letters, an error such as "#N/A".
        return TextCell(value);
    }
  }
}

/// `elementAtOrNull` throws at an index below zero, which a file may hold.
T? _at<T>(List<T> list, int index) =>
    index < 0 ? null : list.elementAtOrNull(index);

final _letters = RegExp('^[A-Z]{1,3}');

/// "C7" is column 2. Null when the cell does not say where it is.
int? _columnOf(String? cell) {
  final letters = _letters.stringMatch(cell ?? '');
  if (letters == null) return null;
  return letters.codeUnits.fold(0, (at, unit) => at * 26 + unit - 0x40) - 1;
}

/// A text may be cut in runs of one look each. How it is pronounced (`rPh`) is
/// no part of it.
String _text(XmlElement holder) => _said(
  [
    for (final child in holder.childElements)
      if (child.localName == 't')
        child.innerText
      else if (child.localName == 'r')
        child.child('t')?.innerText ?? '',
  ].join(),
);

/// Excel writes some characters by their number: `_x000D_`.
String _said(String text) => text.replaceAllMapped(
  RegExp('_x([0-9A-Fa-f]{4})_'),
  (found) => String.fromCharCode(int.parse(found[1]!, radix: 16)),
);

bool _isTrue(String? value) => value == '1' || value == 'true';

/// The formats of dates that Excel knows by number alone.
const _knownDates = {14, 15, 16, 17, 22};

/// Text, a letter shown as it is, and what is in brackets: no part of a date.
final _shownAsIs = RegExp(r'"[^"]*"|\\.|_.|\*.|\[[^\]]*\]');

/// For each style of a cell, whether it shows a number as a date.
List<bool> _dateStyles(XmlElement styles) {
  final dates = {..._knownDates};
  for (final format in styles.child('numFmts')?.all('numFmt') ?? _noStyles) {
    final id = int.tryParse(format.getAttribute('numFmtId') ?? '');
    final code = format.getAttribute('formatCode') ?? '';
    // "mm:ss" is no date: the day or the year is what tells one.
    if (id != null && code.replaceAll(_shownAsIs, '').contains(_dayOrYear)) {
      dates.add(id);
    }
  }
  return [
    for (final style in styles.child('cellXfs')?.all('xf') ?? _noStyles)
      dates.contains(int.tryParse(style.getAttribute('numFmtId') ?? '')),
  ];
}

const _noStyles = <XmlElement>[];
final _dayOrYear = RegExp('[dyDY]');

/// By local name: the two editions of the standard name their space otherwise.
extension on XmlElement {
  Iterable<XmlElement> all(String name) =>
      childElements.where((child) => child.localName == name);

  XmlElement? child(String name) => all(name).firstOrNull;
}
