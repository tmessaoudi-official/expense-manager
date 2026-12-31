import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:engines/engines.dart';
import 'package:expense_manager/export/excel_file.dart';
import 'package:expense_manager/imports/statement_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

/// The sheet as the app reads any workbook, without the names of its columns.
List<SourceRow> _read(List<ExportRow> rows) {
  final file = openStatement(exportedExcel(rows)) as FileRows;
  expect(file.sheets.single.name, 'transactions');
  final read = file.sheets.single.rows;
  expect(
    [for (final cell in read.first.cells) cell.text],
    [for (final column in ExportColumn.values) column.header],
  );
  return read.sublist(1);
}

ExportRow _row(Money amount, {String note = 'pain'}) => {
  ExportColumn.date: ExportedDay(Day(2026, 3, 13)),
  ExportColumn.amount: ExportedAmount(amount),
  ExportColumn.currency: ExportedText(amount.currency.code),
  ExportColumn.note: ExportedText(note),
};

void main() {
  test('a day, a number and a text are cells of their own kind', () {
    final cells = _read([_row(Money(-14500, Currency.of('TND')))]).single.cells;
    final day = cells[ExportColumn.date.index];
    expect(day, isA<DayCell>());
    expect((day as DayCell).day, Day(2026, 3, 13));
    final amount = cells[ExportColumn.amount.index];
    expect(amount, isA<NumberCell>());
    expect(amount.text, '-14.500');
    expect(cells[ExportColumn.currency.index], isA<TextCell>());
  });

  test('no text is a formula, and none loses anything', () {
    const notes = [
      '=SUM(A1)', '+33', "'=1", ' a  b ', 'du pain, "complet"\net du lait', //
      'R&D <b>', '😀 é',
    ];
    final euro = Money(100, Currency.of('EUR'));
    final read = _read([for (final note in notes) _row(euro, note: note)]);
    expect([
      for (final row in read) row.cells[ExportColumn.note.index].text,
    ], notes);
  });

  test('what no Excel file may hold is left out of it', () {
    final euro = Money(100, Currency.of('EUR'));
    final row = _row(euro, note: 'a\u0000b\u000bc\ufffed\r\ne');
    expect(_read([row]).single.cells[ExportColumn.note.index].text, 'abcd\ne');
  });

  test('a text that looks like a character by its number stays a text', () {
    final euro = Money(100, Currency.of('EUR'));
    const notes = ['_x0041_', '_x005F_x0041_', '_x41_', '_x0041'];
    final read = _read([for (final note in notes) _row(euro, note: note)]);
    expect([
      for (final row in read) row.cells[ExportColumn.note.index].text,
    ], notes);
    final file = ZipDecoder().decodeBytes(
      exportedExcel([_row(euro, note: '_x0041_')]),
    );
    final sheet = utf8.decode(
      file.findFile('xl/worksheets/sheet1.xml')!.content,
    );
    expect(sheet, contains('_x005F_x0041_'));
  });

  test('a text is cut where a cell of Excel ends', () {
    String cut(String note) =>
        _read([_row(Money(100, Currency.of('EUR')), note: note)])
            .single
            .cells[ExportColumn.note.index]
            .text;
    expect(cut('a' * 32767), 'a' * 32767);
    expect(cut('a' * 32768), '${'a' * 32766}…');
    // Never in the middle of a character.
    expect(cut('${'a' * 32765}😀b'), '${'a' * 32765}…');
  });

  test('an amount has the decimals of its currency', () {
    final file = ZipDecoder().decodeBytes(
      exportedExcel([
        for (final code in ['JPY', 'EUR', 'TND'])
          _row(Money(1000, Currency.of(code))),
      ]),
    );
    final [styles, sheet] = [
      for (final name in ['xl/styles.xml', 'xl/worksheets/sheet1.xml'])
        XmlDocument.parse(utf8.decode(file.findFile(name)!.content)),
    ];
    final codes = {
      for (final one in styles.findAllElements('numFmt'))
        one.getAttribute('numFmtId'): one.getAttribute('formatCode'),
    };
    final looks = styles
        .findAllElements('cellXfs')
        .single
        .findElements('xf')
        .toList();
    expect(
      [
        for (final cell in sheet.findAllElements('c'))
          if (cell.getAttribute('r')!.startsWith('E') &&
              cell.getAttribute('r') != 'E1')
            codes[looks[int.parse(cell.getAttribute('s')!)].getAttribute(
              'numFmtId',
            )],
      ],
      ['0', '0.00', '0.000'],
    );
  });

  test('a file of nothing opens too', () => expect(_read([]), isEmpty));

  test('ten years are written in a moment', () {
    final row = _row(Money(100, Currency.of('EUR')));
    final watch = Stopwatch()..start();
    final file = exportedExcel(List.filled(30000, row));
    expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
    expect(file.length, lessThan(5 * 1024 * 1024));
  });
}
