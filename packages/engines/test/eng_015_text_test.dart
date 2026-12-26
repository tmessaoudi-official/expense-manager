import 'dart:convert';
import 'dart:typed_data';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

Uint8List _bytes(List<int> bytes) => Uint8List.fromList(bytes);

void main() {
  group('the encoding', () {
    test('is UTF-8 when the bytes are, with or without its mark', () {
      final text = utf8.encode('Libellé;œuvre;12,50 €');
      expect(decodeText(_bytes(text)), (
        text: 'Libellé;œuvre;12,50 €',
        encoding: TextEncoding.utf8,
      ));
      expect(
        decodeText(_bytes([0xef, 0xbb, 0xbf, ...text]))?.text,
        'Libellé;œuvre;12,50 €',
      );
    });

    test('is Windows-1252 otherwise, and not its neighbour Latin 1', () {
      // é, €, œ and ’: the last three are elsewhere in Latin 1.
      final read = decodeText(
        _bytes([0x43, 0xe9, 0x20, 0x80, 0x20, 0x9c, 0x20, 0x92]),
      );
      expect(read, (text: 'Cé € œ ’', encoding: TextEncoding.windows1252));
    });

    test('is none when the file is not a text', () {
      expect(decodeText(_bytes([0x44, 0, 0x61, 0, 0x74, 0])), isNull);
    });
  });

  group('the format, by content', () {
    test('ENG-015 vector 8: an old .xls is told from an .xlsx', () {
      const old = [0xd0, 0xcf, 0x11, 0xe0, 0xa1, 0xb1, 0x1a, 0xe1, 0, 0];
      expect(formatOf(_bytes(old)), SourceFormat.oldExcel);
      expect(formatOf(_bytes([0x50, 0x4b, 3, 4, 20])), SourceFormat.zip);
    });

    test('a text is one, and what looks like another format is not', () {
      SourceFormat of(String text) => formatOf(_bytes(utf8.encode(text)));
      expect(of('Date;Libellé;Montant'), SourceFormat.text);
      expect(of('%PDF-1.7 ...'), SourceFormat.other);
      expect(of('OFXHEADER:100\nDATA:OFXSGML'), SourceFormat.other);
      expect(of('<?xml version="1.0"?><OFX>'), SourceFormat.other);
      expect(of('  <html><table>'), SourceFormat.other);
      expect(of('!Type:Bank\nD12/03/2026'), SourceFormat.other);
      expect(of(' \n '), SourceFormat.other);
      expect(formatOf(_bytes([])), SourceFormat.other);
      expect(formatOf(_bytes([0x44, 0, 0x61, 0])), SourceFormat.other);
    });
  });

  group('the delimiter', () {
    test('is the one that cuts the rows alike', () {
      expect(delimiterOf('Date;Libellé;Montant\n12/03;Pain, lait;1,20\n'), ';');
      expect(delimiterOf('Date,Label,Amount\n3/12,Bread; milk,1.20\n'), ',');
      expect(delimiterOf('Date\tLabel\tAmount\n3/12\tBread\t1.20'), '\t');
    });

    test('is not misled by decimal commas, a preamble or quotes', () {
      expect(
        delimiterOf(
          'Compte 123, agence de Lyon, France\n\n'
          'Date;Libellé;Débit;Crédit\n'
          '12/03/2026;"Pain; lait, ""bio""\nligne 2";1,20;\n'
          '13/03/2026;Loyer;1.200,00;\n',
        ),
        ';',
      );
    });

    test('what a quoted field holds cuts nothing', () {
      expect(delimiterOf('1;"a,b,c,d";2\n3;"e,f,g,h";4'), ';');
      expect(delimiterOf('1;"a ""b,c,d,e"" f";2\n3;"""g,h,i,j""";4'), ';');
    });

    test('a quote inside a field opens nothing', () {
      expect(delimiterOf('1;5" de vis;3\n2;x;3'), ';');
      expect(delimiterOf('1;5"" de vis;3\n2;x;3'), ';');
      expect(delimiterOf('a;b;c\n1;5" de vis;3\n2;x;3\n3;y,z,t;4\n'), ';');
    });

    test('is not lost in a file with one quote that opens nothing', () {
      expect(delimiterOf('a;b;c\n1;"x, y;3\n2;z;3\n3;z;3\n'), ';');
    });

    test('is none when no row has three fields', () {
      expect(delimiterOf('Bonjour\nvoici un texte, sans colonne\n'), isNull);
    });
  });

  group('the rows', () {
    List<(int, List<String>)> split(String text) => [
      for (final row in splitRows(text, ';'))
        (row.line, [for (final cell in row.cells) cell.text]),
    ];

    test('keep their number in the file, whatever ends a line', () {
      const rows = [
        (1, ['a', 'b']),
        (3, ['', 'c']),
        (4, ['d', '']),
      ];
      expect(split('a;b\n\n;c\nd;').toString(), rows.toString());
      expect(split('a;b\r\n\r\n;c\r\nd;\r\n').toString(), rows.toString());
      expect(split('a;b\r\r;c\rd;\r').toString(), rows.toString());
    });

    test('hold what is between quotes, line ends too', () {
      expect(
        split('1;"Pain; ""bio""\r\nligne 2";3\n4;"";""""').toString(),
        [
          (1, ['1', 'Pain; "bio"\r\nligne 2', '3']),
          (3, ['4', '', '"']),
        ].toString(),
      );
    });

    test('are never lost behind a quote that nothing closes', () {
      expect(
        split('1;"OFFRE" SPECIALE;2\n3;"SEUL;4\n5;"X";6\n7;5" vis;8')
            .toString(),
        [
          (1, ['1', '"OFFRE" SPECIALE', '2']),
          (2, ['3', '"SEUL', '4']),
          (3, ['5', 'X', '6']),
          (4, ['7', '5" vis', '8']),
        ].toString(),
      );
    });

    test('are cut in no time, even from a hostile text', () {
      final watch = Stopwatch()..start();
      for (final part in [';"x', ';"""', ';""x', '"', ';"a""']) {
        splitRows(part * 100000, ';').length;
        delimiterOf(part * 100000);
      }
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    });
  });
}
