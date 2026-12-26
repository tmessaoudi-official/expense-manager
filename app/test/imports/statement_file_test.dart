import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:engines/engines.dart';
import 'package:expense_manager/imports/statement_file.dart';
import 'package:flutter_test/flutter_test.dart';

/// Written by LibreOffice 26.8, not by the author of the reader: a flat `.fods`
/// with the sheets "Notes" and "Opérations", saved with `soffice --headless
/// --convert-to xlsx` (and `xls:"MS Excel 97"`). The one of 1904 has
/// `table:null-date` set to 1904-01-01.
Uint8List _saved(String name) => File('test/fixtures/$name').readAsBytesSync();

/// [name] with the text of some of its parts changed.
Uint8List _changed(String name, Map<String, String Function(String)> changes) {
  final archive = Archive();
  for (final part in ZipDecoder().decodeBytes(_saved(name))) {
    final change = changes[part.name];
    archive.add(
      change == null
          ? ArchiveFile.bytes(part.name, part.content)
          : ArchiveFile.string(part.name, change(utf8.decode(part.content))),
    );
  }
  return ZipEncoder().encodeBytes(archive);
}

const _sheet = 'xl/worksheets/sheet2.xml';
const _workbook = 'xl/workbook.xml';

/// The rows of the second sheet, each with what its cells are.
List<String> _second(Uint8List bytes) => [
  for (final row in (openStatement(bytes) as FileRows).sheets[1].rows)
    '${row.line} ${[for (final cell in row.cells) _shown(cell)].join('|')}',
];

String _shown(SourceCell cell) => switch (cell) {
  TextCell(:final text) => text,
  NumberCell(:final text) => '#$text',
  DayCell(:final day) => '@$day',
};

Matcher _refused(FileRefusal reason) =>
    isA<FileRefused>().having((file) => file.reason, 'reason', reason);

/// The same sheet with [data] for its rows.
Uint8List _rows(String data) => _changed('statement_1900.xlsx', {
  _sheet: (xml) => xml.replaceFirst(
    RegExp('<sheetData>.*</sheetData>', dotAll: true),
    '<sheetData>$data</sheetData>',
  ),
});

void main() {
  const rows = [
    '1 Compte courant',
    '3 Date|Libellé|Réf|Montant|Solde',
    '4 @2026-03-12|Café & crème||#-12.5|#87.5',
    '5 @2026-03-13|Café & crème|00042|#1234.56',
  ];

  test('a text file gives its rows, with accents (ENG-015 vector 1)', () {
    final file = openStatement(
      latin1.encode('Date;Libellé;Montant\r\n13/03/2026;Café;-1,20\r\n'),
    ) as FileRows;
    expect((file.encoding, file.delimiter), (TextEncoding.windows1252, ';'));
    expect(file.sheets.single.rows[1].cells[1].text, 'Café');
  });

  test('an Excel file gives the rows of each sheet, in its order', () {
    final file = openStatement(_saved('statement_1900.xlsx')) as FileRows;
    expect((file.encoding, file.delimiter), (null, null));
    expect(
      [for (final sheet in file.sheets) sheet.name],
      ['Notes', 'Opérations'],
    );
    expect(_second(_saved('statement_1900.xlsx')), rows);
  });

  test('dates are the same days in the system of 1904', () {
    expect(_second(_saved('statement_1904.xlsx')), rows);
  });

  test('what Excel writes otherwise is read too', () {
    expect(
      _second(
        _rows('''
<row><c t="inlineStr"><is><r><t>Pa</t></r><r><t>in</t></r><rPh sb="0" eb="1"><t>kana</t></rPh></is></c><c><v>1.5</v></c></row>
<row r="4"><c r="B4" t="str"><f>A1</f><v>x</v></c><c><v>2</v></c><c t="e"><v>#N/A</v></c><c t="b"><v>1</v></c></row>
<row><c s="1"/><c t="d"><v>2026-03-12T00:00:00</v></c></row>
<row><c r="ZZZ6"><v>1</v></c></row>'''),
      ),
      ['1 Pain|#1.5', '4 |x|#2|#N/A|1', '5 |2026-03-12T00:00:00', '6 '],
    );
  });

  test('a number is a date by its format alone', () {
    String shown(String code) => _second(
      _changed('statement_1900.xlsx', {
        'xl/styles.xml': (xml) => xml.replaceFirst('dd/mm/yyyy', code),
      }),
    )[2].split('|').first;

    for (final code in [r'yyyy\-mm\-dd', 'd-mmm', r'[$-40C]d mmmm yyyy;@']) {
      expect(shown(code), '4 @2026-03-12', reason: code);
    }
    for (final code in [
      '0.00',
      '#,##0.00 &quot;dt&quot;',
      r'#,##0.00\d',
      '[Red]0.00',
      r'[$USD] 0.00',
      'mm:ss',
    ]) {
      expect(shown(code), '4 #46093', reason: code);
    }
    // The numbers below 164 are known without a code.
    expect(
      _second(
        _changed('statement_1900.xlsx', {
          'xl/styles.xml': (xml) => xml.replaceFirst(
            '<xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0"',
            '<xf numFmtId="14" fontId="0" fillId="0" borderId="0" xfId="0"',
          ),
        }),
      )[2],
      startsWith('4 @2026-03-12'),
    );
  });

  test('a part that is whole and makes no sense is refused or read', () {
    for (final (data, isRead) in [
      ('<row r="1"><c t="s"><v>-1</v></c></row>', false),
      ('<row r="1"><c t="s"><v>x</v></c></row>', false),
      ('<row r="1"><c t="s"/></row>', false),
      ('<row r="1"><c s="-1"><v>1</v></c></row>', true),
      ('<row r="-5"><c r="1"><v>1</v></c></row>', true),
      ('<row r="1"><c r="B1"/><c r="A1"><v>1</v></c></row>', true),
      ('<row r="99999999999999999999"><c><v>1e999</v></c></row>', true),
      ('<row r="1"><c s="1"><v>not a day</v></c></row>', true),
      ('<row/><c/>', true),
    ]) {
      expect(
        openStatement(_rows(data)),
        isRead ? isA<FileRows>() : _refused(FileRefusal.damaged),
        reason: data,
      );
    }
    for (final (part, from, to) in [
      ('xl/_rels/workbook.xml.rels', 'worksheets/sheet2.xml', ''),
      ('xl/_rels/workbook.xml.rels', 'worksheets/sheet2.xml', '../../../x'),
      ('xl/_rels/workbook.xml.rels', 'worksheets/sheet2.xml', 'http://[x'),
      (_workbook, 'r:id="rId4"', ''),
      ('_rels/.rels', 'xl/workbook.xml', '/'),
    ]) {
      expect(
        openStatement(
          _changed('statement_1900.xlsx', {
            part: (xml) => xml.replaceFirst(from, to),
          }),
        ),
        _refused(FileRefusal.damaged),
        reason: '$part $to',
      );
    }
  });

  test('a date that cannot be one stays a number', () {
    expect(_second(_rows('<row><c s="1"><v>60</v></c></row>')), ['1 #60']);
  });

  test('the links between the parts may be written in full', () {
    final file = _changed('statement_1900.xlsx', {
      '_rels/.rels': (xml) => xml.replaceFirst('"xl/', '"/xl/'),
      'xl/_rels/workbook.xml.rels': (xml) =>
          xml.replaceAll('Target="', 'Target="/xl/'),
    });
    expect(_second(file), rows);
  });

  test('a hidden sheet is left out', () {
    final file = _changed('statement_1900.xlsx', {
      _workbook: (xml) => xml.replaceFirst('state="visible"', 'state="hidden"'),
    });
    expect((openStatement(file) as FileRows).sheets.single.name, 'Opérations');
  });

  test('a file that is something else is refused by its content', () {
    expect(
      openStatement(_saved('statement_old.xls')),
      _refused(FileRefusal.oldExcel),
    );
    final word = ZipEncoder().encodeBytes(
      Archive()..add(ArchiveFile.string('word/document.xml', '<a/>')),
    );
    final realWord = _changed('statement_1900.xlsx', {
      _workbook: (_) => '<w:document xmlns:w="w"><w:body/></w:document>',
    });
    for (final bytes in [
      word,
      realWord,
      utf8.encode('%PDF-1.7'),
      utf8.encode('one line, no table'),
      Uint8List(0),
    ]) {
      expect(openStatement(bytes), _refused(FileRefusal.unknown));
    }
  });

  test('a damaged Excel file is refused, and never half read', () {
    final whole = _saved('statement_1900.xlsx');
    for (var length = 4; length < whole.length; length += 97) {
      expect(
        openStatement(whole.sublist(0, length)),
        _refused(FileRefusal.damaged),
        reason: '$length',
      );
    }
    expect(
      openStatement(
        _changed('statement_1900.xlsx', {
          _sheet: (xml) => xml.substring(0, 900),
        }),
      ),
      _refused(FileRefusal.damaged),
    );
    expect(
      openStatement(_rows('<row r="1"><c t="s"><v>999</v></c></row>')),
      _refused(FileRefusal.damaged),
    );
  });

  test('a changed byte never changes an amount', () {
    final whole = _saved('statement_1900.xlsx');
    var refused = 0;
    for (var at = 0; at < whole.length; at += 13) {
      final bytes = Uint8List.fromList(whole);
      bytes[at] ^= 1;
      // It may sit where nothing is read, such as the look of the sheet.
      if (openStatement(bytes) is FileRefused) {
        refused++;
      } else {
        expect(_second(bytes), rows, reason: '$at');
      }
    }
    expect(refused, greaterThan(100));
  });

  test('what would fill the memory is refused before it is unpacked', () {
    expect(
      openStatement(Uint8List(largestFile + 1)),
      _refused(FileRefusal.tooLarge),
    );
    final bomb = _changed('statement_1900.xlsx', {
      _sheet: (xml) => xml + ' ' * largestPart,
    });
    expect(bomb.length, lessThan(200000));
    expect(openStatement(bomb), _refused(FileRefusal.tooLarge));

    // The same, saying it is small.
    final size = ZipDecoder()
        .decodeBytes(bomb)
        .firstWhere((part) => part.name == _sheet)
        .size;
    final data = ByteData.sublistView(bomb);
    var changed = 0;
    for (var i = 0; i + 4 <= bomb.length; i++) {
      if (data.getUint32(i, Endian.little) != size) continue;
      data.setUint32(i, 5000, Endian.little);
      changed++;
    }
    expect(changed, greaterThanOrEqualTo(2));
    expect(openStatement(bomb), _refused(FileRefusal.damaged));
  });
}
