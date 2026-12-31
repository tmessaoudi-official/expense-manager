import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:engines/engines.dart';
import 'package:xml/xml.dart';

/// The [rows] as an Excel workbook of one sheet (`ENG-028` rule 4): dates and
/// amounts are cells of their own kind, everything else is text, which Excel
/// never runs.
Uint8List exportedExcel(List<ExportRow> rows) {
  final archive = Archive();
  for (final MapEntry(key: path, value: text) in {
    '[Content_Types].xml': _contentTypes,
    '_rels/.rels': _links,
    'xl/workbook.xml': _workbook,
    'xl/_rels/workbook.xml.rels': _bookLinks,
    'xl/styles.xml': _styles,
    'xl/worksheets/sheet1.xml': _sheet(rows),
  }.entries) {
    archive.addFile(ArchiveFile.bytes(path, utf8.encode(text)));
  }
  return ZipEncoder().encodeBytes(archive);
}

const _start = // not shown: XML
    '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>''';
const _main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _package = 'http://schemas.openxmlformats.org/package/2006';
const _office =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _kind = 'application/vnd.openxmlformats';

const _contentTypes = // not shown: XML
    '''
$_start
<Types xmlns="$_package/content-types">
<Default Extension="rels"
 ContentType="$_kind-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Override PartName="/xl/workbook.xml"
 ContentType="$_kind-officedocument.spreadsheetml.sheet.main+xml"/>
<Override PartName="/xl/styles.xml"
 ContentType="$_kind-officedocument.spreadsheetml.styles+xml"/>
<Override PartName="/xl/worksheets/sheet1.xml"
 ContentType="$_kind-officedocument.spreadsheetml.worksheet+xml"/>
</Types>''';

const _links = // not shown: XML
    '''
$_start
<Relationships xmlns="$_package/relationships">
<Relationship Id="rId1" Type="$_office/officeDocument"
 Target="xl/workbook.xml"/>
</Relationships>''';

/// The name of the sheet is the same in every language, as the columns are.
const _workbook = // not shown: XML
    '''
$_start
<workbook xmlns="$_main" xmlns:r="$_office">
<sheets><sheet name="transactions" sheetId="1" r:id="rId1"/></sheets>
</workbook>''';

const _bookLinks = // not shown: XML
    '''
$_start
<Relationships xmlns="$_package/relationships">
<Relationship Id="rId1" Type="$_office/worksheet"
 Target="worksheets/sheet1.xml"/>
<Relationship Id="rId2" Type="$_office/styles" Target="styles.xml"/>
</Relationships>''';

/// How a day is shown, then an amount by its number of decimals.
const _formats = ['yyyy-mm-dd', '0', '0.0', '0.00', '0.000', '0.0000'];

/// The looks of the cells, by their place in the styles below.
const _text = 0;
const _day = 1;
int _amount(Currency currency) => 2 + currency.storageExponent;

/// The first number that a format of ours may have.
const _firstFormat = 164;
const _plain = 'fontId="0" fillId="0" borderId="0"'; // not shown: XML

String _number(int index, String code) =>
    '<numFmt numFmtId="${_firstFormat + index}" ' // not shown: XML
    'formatCode="$code"/>';

String _look(int index) =>
    '<xf numFmtId="${_firstFormat + index}" $_plain ' // not shown: XML
    'xfId="0" applyNumberFormat="1"/>'; // not shown: XML

final String _numbers = [
  for (final (index, code) in _formats.indexed) _number(index, code),
].join();

final String _looks = [
  for (var index = 0; index < _formats.length; index++) _look(index),
].join();

final String _styles = // not shown: XML
    '''
$_start
<styleSheet xmlns="$_main">
<numFmts count="${_formats.length}">$_numbers</numFmts>
<fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts>
<fills count="2">
<fill><patternFill patternType="none"/></fill>
<fill><patternFill patternType="gray125"/></fill>
</fills>
<borders count="1">
<border><left/><right/><top/><bottom/><diagonal/></border>
</borders>
<cellStyleXfs count="1"><xf numFmtId="0" $_plain/></cellStyleXfs>
<cellXfs count="${_formats.length + 1}">
<xf numFmtId="0" $_plain xfId="0"/>
$_looks
</cellXfs>
<cellStyles count="1">
<cellStyle name="Normal" xfId="0" builtinId="0"/>
</cellStyles>
</styleSheet>''';

String _sheet(List<ExportRow> rows) {
  // The names of the columns stay in sight.
  final text = StringBuffer(
    // not shown: XML
    '''
$_start
<worksheet xmlns="$_main">
<sheetViews><sheetView workbookViewId="0">
<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>
</sheetView></sheetViews>
<sheetData>''',
  );
  _write(text, 1, {
    for (final column in ExportColumn.values)
      column: ExportedText(column.header),
  });
  for (final (index, row) in rows.indexed) {
    _write(text, index + 2, row);
  }
  return '${text..write('</sheetData></worksheet>')}';
}

void _write(StringBuffer text, int line, ExportRow row) {
  text.write('<row r="$line">'); // not shown: XML
  for (final column in ExportColumn.values) {
    final cell = row[column];
    if (cell == null) continue;
    final at = '${String.fromCharCode(0x41 + column.index)}$line';
    text.write(switch (cell) {
      ExportedDay(:final day) =>
        '<c r="$at" s="$_day"><v>${day.daysSince(_dayZero)}</v></c>',
      ExportedAmount(:final money, :final written) =>
        '<c r="$at" s="${_amount(money.currency)}"><v>$written</v></c>',
      ExportedText(text: final said) =>
        '<c r="$at" s="$_text" t="inlineStr"><is><t xml:space="preserve">'
            '${XmlText(_cell(said))}</t></is></c>',
    });
  }
  text.write('</row>');
}

/// The day that Excel counts from.
final Day _dayZero = Day(1899, 12, 30);

/// What no XML may hold: a file with one does not open at all.
final _notXml = RegExp('[\u0000-\u0008\u000b\u000c\u000e-\u001f\ufffe\uffff]');

/// What Excel would read as a character by its number.
final _escape = RegExp('_(?=x[0-9A-Fa-f]{4}_)');

/// With more in a cell, Excel says that the file is damaged.
const _longest = 32767;

/// [text] as a cell can hold it.
String _cell(String text) {
  var said = text.replaceAll(RegExp(r'\r\n?'), '\n').replaceAll(_notXml, '');
  if (said.length > _longest) {
    // Never half of a character.
    final isHalf = said.codeUnitAt(_longest - 2) & 0xfc00 == 0xd800;
    said = '${said.substring(0, _longest - (isHalf ? 2 : 1))}…';
  }
  return said.replaceAll(_escape, '_x005F_');
}
