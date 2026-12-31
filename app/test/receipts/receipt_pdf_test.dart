import 'dart:convert';
import 'dart:typed_data';

import 'package:expense_manager/receipts/pdf_lines.dart';
import 'package:expense_manager/receipts/receipt_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import 'fake_receipts.dart';
import 'some_pdf.dart';

/// A PDF that a shop gives is read from the words it holds (`CAP-007`
/// acceptance 12).
void main() {
  const pdfs = PhonePdfs();

  test('its words are its lines, exactly', () async {
    expect(await pdfs.text(pdfOf(someReceipt)), someReceipt);
  });

  test('a price that is written apart comes back to its article', () async {
    // All the names first, then all the prices, as some tills write them.
    final file = somePdf([
      (
        width: 226,
        height: 200,
        words: const [
          (x: 10, y: 20, words: 'PAIN'),
          (x: 10, y: 34, words: 'VIN ROUGE'),
          (x: 10, y: 48, words: 'TOTAL'),
          (x: 170, y: 48.5, words: '20,00'),
          (x: 176, y: 20.5, words: '5,00'),
          (x: 170, y: 34, words: '15,00'),
        ],
      ),
    ]);
    expect(await pdfs.text(file), [
      'PAIN  5,00',
      'VIN ROUGE  15,00',
      'TOTAL  20,00',
    ]);
  });

  test('a page that lies on its side is read upright', () async {
    final file = somePdf(isOnItsSide: true, [
      (
        width: 226,
        height: 100,
        words: const [
          (x: 10, y: 20, words: 'PAIN'),
          (x: 170, y: 20, words: '5,00'),
          (x: 10, y: 34, words: 'VIN'),
        ],
      ),
    ]);
    expect(await pdfs.text(file), ['PAIN  5,00', 'VIN']);
    final picture = image.decodeJpg((await pdfs.pictures(file)).single.jpeg)!;
    expect(picture.width / picture.height, closeTo(2.26, 0.01));
  });

  test('its pages follow each other, up to ten', () async {
    ({double width, double height, List<Written> words}) page(int number) => (
      width: 226,
      height: 200,
      words: [(x: 10, y: 20, words: 'PAGE $number')],
    );
    final file = somePdf([for (var at = 1; at <= 12; at++) page(at)]);
    expect(await pdfs.text(file), [
      for (var at = 1; at <= 10; at++) 'PAGE $at',
    ]);
    expect(await pdfs.pictures(file), hasLength(10));
  });

  test('accents and the euro sign are kept', () async {
    expect(
      await pdfs.text(
        Uint8List.fromList(
          latin1.encode(
            latin1
                .decode(pdfOf(const ['CREME BRULEE 2,50 E']))
                .replaceFirst(
                  'CREME BRULEE 2,50 E',
                  'CR\xC8ME BR\xDBL\xC9E 2,50 \x80',
                ),
          ),
        ),
      ),
      ['CRÈME BRÛLÉE 2,50 €'],
    );
  });

  test('a long one is drawn in pieces, all of them as wide', () async {
    final file = pdfOf([for (var at = 0; at < 100; at++) 'ARTICLE $at']);
    final pictures = [
      for (final (:jpeg, :width, :height) in await pdfs.pictures(file))
        if (image.decodeJpg(jpeg) case final one?)
          if (one.width == width && one.height == height) one,
    ];
    expect(pictures.length, greaterThan(3));
    expect({for (final one in pictures) one.width}, hasLength(1));
    expect(pictures.every((one) => one.height <= PhonePdfs.tallest), isTrue);
    // The page is there to its end: nothing is cut off, nothing is twice.
    final height = pictures.fold(0, (sum, one) => sum + one.height);
    expect(height / pictures.first.width, closeTo((40 + 100 * 14) / 226, 0.01));
    // Dark letters on white.
    final first = pictures.first;
    expect(first.getPixel(2, 2).r, greaterThan(240));
    expect(first.any((point) => point.r < 80), isTrue);
  });

  test('it is given to the reader as grey, one for each page', () async {
    final pages = await pdfs.forReader(pdfOf(someReceipt));
    final (:grey, :width, :height) = pages.single;
    expect(grey.length, width * height);
    expect(grey.any((point) => point < 80), isTrue);
    expect(grey.where((point) => point > 200).length, greaterThan(9999));
  });

  test('one that asks for a password says so', () async {
    final file = somePdf(isLocked: true, [
      (width: 226, height: 200, words: const [(x: 10, y: 20, words: 'PAIN')]),
    ]);
    await expectLater(pdfs.text(file), throwsA(isA<PdfLocked>()));
  });

  test('a file that is none, or is broken off, cannot be opened', () async {
    expect(await pdfs.text(Uint8List.fromList('%PDF-1.4 no'.codeUnits)), null);
    expect(await pdfs.pictures(Uint8List(12)), isEmpty);
    expect(await pdfs.forReader(Uint8List(12)), isEmpty);
    expect(isPdf(Uint8List(0)), isFalse);
    expect(isPdf(somePhoto), isFalse);
    // Some have a few bytes before their first line.
    expect(isPdf(Uint8List.fromList('\n\n%PDF-1.7'.codeUnits)), isTrue);
  });

  test('a page that no paper is as thin as is not drawn', () async {
    // It would be a hundred thousand lines long, and could be a million.
    final file = somePdf([
      (width: 1, height: 100000, words: const []),
      (width: 226, height: 200, words: const []),
    ]);
    expect(await pdfs.forReader(file), hasLength(1));
    expect(await pdfs.pictures(file), hasLength(1));
    // One that is as long as a receipt can be has all its lines.
    final long = somePdf([(width: 226, height: 9000, words: const [])]);
    final (:grey, :width, :height) = (await pdfs.forReader(long)).single;
    expect(grey, hasLength(width * height));
    expect(height, lessThanOrEqualTo(PhonePdfs.longestRead));
    expect(width, greaterThan(300));
  });

  test('a page that is missing takes no other with it', () async {
    final file = Uint8List.fromList(
      latin1.encode(
        latin1
            .decode(pdfOf(const ['PAIN 5,00']))
            .replaceFirst('/Count 1', '/Count 2'),
      ),
    );
    expect(await pdfs.text(file), ['PAIN 5,00']);
    expect(await pdfs.forReader(file), hasLength(1));
    expect(await pdfs.pictures(file), hasLength(1));
  });

  test('one that never ends is given up, and so is what follows', () async {
    const hurried = PhonePdfs(patience: Duration.zero);
    final file = pdfOf(const ['PAIN 5,00']);
    final slow = hurried.text(file);
    expect(await slow, isNull);
    // The first one still runs: nothing waits behind it.
    expect(await pdfs.text(file), isNull);
    expect(await pdfs.pictures(file), isEmpty);
    // Once it ended, the next one is read.
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(await pdfs.text(file), ['PAIN 5,00']);
  });

  test('the time it waits for its turn is not counted', () async {
    // Each takes less than the time that is given, and all of them more.
    final file = pdfOf([for (var at = 0; at < 40; at++) 'PAIN $at,00']);
    final clock = Stopwatch()..start();
    await pdfs.pictures(file);
    final one = clock.elapsed;
    final patient = PhonePdfs(patience: one * 4);
    final all = await Future.wait([
      for (var at = 0; at < 12; at++) patient.pictures(file),
    ]);
    expect(all, everyElement(isNotEmpty));
  });

  test('those that wait behind one that is given up are not opened', () async {
    final file = pdfOf(const ['PAIN 5,00']);
    final slow = const PhonePdfs(patience: Duration.zero).text(file);
    final behind = [pdfs.text(file), pdfs.text(file)];
    expect(await slow, isNull);
    expect(await Future.wait(behind), [null, null]);
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(await pdfs.text(file), ['PAIN 5,00']);
  });

  test('two at the same time wait for each other', () async {
    final both = await Future.wait([
      pdfs.text(pdfOf(const ['PAIN 5,00'])),
      pdfs.text(pdfOf(const ['VIN 9,00'])),
      pdfs.pictures(pdfOf(const ['VIN 9,00'])),
    ]);
    expect(both.take(2), [
      ['PAIN 5,00'],
      ['VIN 9,00'],
    ]);
    expect(both.last, hasLength(1));
  });

  group('the letters of a page', () {
    Glyph at(String letter, double left, {double base = 10, double wide = 6}) =>
        (
          code: letter.codeUnitAt(0),
          left: left,
          right: left + wide,
          base: base,
          size: 10,
        );

    test('that are drawn twice to look bold are one', () {
      expect(linesOf([at('A', 0), at('B', 6), at('A', 0.4), at('B', 6.4)]), [
        'AB',
      ]);
    });

    test('two of the same beside each other are two', () {
      expect(linesOf([at('1', 0), at('1', 6)]), ['11']);
    });

    test('that are written from right to left are read so', () {
      expect(
        linesOf([
          at('ز', 0),
          at('ب', 6),
          at('خ', 12),
          at('1', 60),
          at('2', 66),
        ]),
        ['خبز  12'],
      );
    });

    test('a sign that is no letter is passed over', () {
      expect(linesOf([at('A', 0), at('\u0000', 6), at('B', 12)]), ['A B']);
      expect(linesOf([]), isEmpty);
    });
  });
}
