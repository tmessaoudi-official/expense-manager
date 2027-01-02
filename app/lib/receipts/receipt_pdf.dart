import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:expense_manager/receipts/pdf_lines.dart';
import 'package:expense_manager/receipts/receipt_image.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as image;
import 'package:pdfium_flutter/pdfium_flutter.dart';

/// It asks for a password, and the app asks for none: a picture of the screen
/// does as well.
final class PdfLocked implements Exception {
  const new();

  @override
  String toString() => 'PdfLocked';
}

/// Whether [file] begins as a PDF does. Some have a few bytes before that.
bool isPdf(Uint8List file) {
  const word = [0x25, 0x50, 0x44, 0x46, 0x2D];
  for (var at = 0; at + word.length <= min(file.length, 1024); at++) {
    if (word.indexed.every((it) => file[at + it.$1] == it.$2)) return true;
  }
  return false;
}

/// What is done with the PDF of a receipt (`CAP-007` acceptance 12), away from
/// the thread that draws and with no network.
abstract interface class ReceiptPdfs {
  /// The words it holds, line by line. Null when it cannot be opened. Throws
  /// [PdfLocked].
  Future<List<String>?> text(Uint8List file);

  /// Its pages as the reader of photos wants them, for one that holds pictures
  /// only. None when it cannot be opened.
  Future<List<GreyPaper>> forReader(Uint8List file);

  /// Its pages as pictures that are put one under the other. None when it
  /// cannot be opened.
  Future<List<PdfPicture>> pictures(Uint8List file);
}

/// A piece of a page, a JPEG, and its size in points.
typedef PdfPicture = ({Uint8List jpeg, int width, int height});

final receiptPdfsProvider = Provider<ReceiptPdfs>((ref) => const PhonePdfs());

final class PhonePdfs implements ReceiptPdfs {
  const new({this.patience = const Duration(minutes: 1)});

  /// A file can be made so that opening it never ends.
  final Duration patience;

  /// A receipt has one or two. More is a catalogue.
  static const mostPages = 10;

  /// The most pages that are read as photos: each takes seconds.
  static const mostRead = 3;

  /// The width of a page that is looked at: two fingers make it larger.
  static const _drawn = 1300;

  /// A sheet of paper holds smaller letters than a receipt.
  static const _read = 1400;

  /// Of one picture: a phone draws none that is much taller.
  static const tallest = 1600;

  /// Of one page, with all its pictures.
  static const int _longest = 12 * tallest;

  /// Of one page that is read as a photo: the reader holds it whole.
  static const int longestRead = 8 * tallest;

  /// The library can do one thing at a time. False when what was before was
  /// given up: nothing takes its turn behind it.
  static Future<bool> _turn = Future.syncValue(true);

  /// What runs now was given up. Nothing can stop it: what comes meanwhile is
  /// not opened, rather than left to wait behind it.
  static bool _isStuck = false;

  /// Null when it took too long, from the moment its turn came.
  Future<T?> _inTurn<T>(Future<T?> Function() work) async {
    if (_isStuck) return null;
    final (before, mine) = (_turn, Completer<bool>());
    _turn = mine.future;
    if (!await before) {
      mine.complete(false);
      return null;
    }
    final it = work();
    void end(Object? _) {
      if (!mine.isCompleted) return mine.complete(true);
      _isStuck = false;
      _turn = Future.syncValue(true);
    }

    unawaited(it.then(end, onError: end));
    return await it.timeout(
      patience,
      onTimeout: () {
        _isStuck = true;
        mine.complete(false);
        return null;
      },
    );
  }

  @override
  Future<List<String>?> text(Uint8List file) =>
      _inTurn(() => _away(file, _lines));

  @override
  Future<List<GreyPaper>> forReader(Uint8List file) async =>
      await _inTurn(() => _away(file, _greys)) ?? const [];

  @override
  Future<List<PdfPicture>> pictures(Uint8List file) async =>
      await _inTurn(() => _away(file, _pictures)) ?? const [];

  static Future<T?> _away<T>(Uint8List file, T Function(_Pdf) work) =>
      Isolate.run(() => _Pdf.opened(file, work));

  static List<String> _lines(_Pdf pdf) => [
    for (var page = 0; page < min(pdf.pages, mostPages); page++)
      ...linesOf(pdf.glyphs(page)),
  ];

  static List<GreyPaper> _greys(_Pdf pdf) => [
    for (var page = 0; page < min(pdf.pages, mostRead); page++)
      ?pdf.drawn(page, width: _read, longest: longestRead, (
        width,
        height,
        draw,
      ) {
        final grey = Uint8List(width * height);
        var to = 0;
        // A piece at a time: the colours take four times as much.
        for (var top = 0; top < height; top += tallest) {
          final points = draw(top, min(tallest, height - top));
          // Blue, green, red, and one that is not used.
          for (var at = 0; at < points.length; at += 4) {
            grey[to++] =
                (points[at] * 29 +
                    points[at + 1] * 150 +
                    points[at + 2] * 77) >>
                8;
          }
        }
        return (grey: grey, width: width, height: height);
      }),
  ];

  static List<PdfPicture> _pictures(_Pdf pdf) => [
    for (var page = 0; page < min(pdf.pages, mostPages); page++)
      ...?pdf.drawn(
        page,
        width: _drawn,
        longest: _longest,
        (width, height, draw) => [
          for (var top = 0; top < height; top += tallest)
            if (min(tallest, height - top) case final tall)
              (
                jpeg: image.encodeJpg(
                  image.Image.fromBytes(
                    width: width,
                    height: tall,
                    bytes: draw(top, tall).buffer,
                    numChannels: 4,
                    order: image.ChannelOrder.bgra,
                  ),
                  quality: 85,
                ),
                width: width,
                height: tall,
              ),
        ],
      ),
  ];
}

/// The points of [tall] lines of a page, from the line [top].
typedef _Draw = Uint8List Function(int top, int tall);

/// A PDF while it is open, in an isolate of its own.
final class _Pdf {
  const new _(this._library, this._document);

  final PDFium _library;
  final FPDF_DOCUMENT _document;

  /// What it says of a file that asks for a password.
  static const _password = 4;

  /// Null when [file] cannot be opened. Throws [PdfLocked].
  static T? opened<T>(Uint8List file, T Function(_Pdf) work) => using((arena) {
    final library = getPdfium()..FPDF_InitLibrary();
    try {
      // The library reads from it until the file is closed.
      final bytes = arena<Uint8>(max(1, file.length))
        ..asTypedList(max(1, file.length)).setAll(0, file);
      final document = library.FPDF_LoadMemDocument(
        bytes.cast(),
        file.length,
        nullptr,
      );
      if (document == nullptr) {
        if (library.FPDF_GetLastError() == _password) throw const PdfLocked();
        return null;
      }
      try {
        return work(_Pdf._(library, document));
      } finally {
        library.FPDF_CloseDocument(document);
      }
    } finally {
      library.FPDF_DestroyLibrary();
    }
  });

  int get pages => _library.FPDF_GetPageCount(_document);

  T? _page<T>(int number, T? Function(FPDF_PAGE) work) {
    final page = _library.FPDF_LoadPage(_document, number);
    if (page == nullptr) return null;
    try {
      return work(page);
    } finally {
      _library.FPDF_ClosePage(page);
    }
  }

  List<Glyph> glyphs(int number) =>
      _page(number, (page) {
        final text = _library.FPDFText_LoadPage(page);
        if (text == nullptr) return const <Glyph>[];
        try {
          return _glyphs(page, text);
        } finally {
          _library.FPDFText_ClosePage(text);
        }
      }) ??
      const [];

  List<Glyph> _glyphs(FPDF_PAGE page, FPDF_TEXTPAGE text) => using((arena) {
    // With the white that belongs to a letter: a comma is as wide as another.
    final box = arena<FS_RECTF>();
    final (x, y) = (arena<Double>(), arena<Double>());
    final turned = _library.FPDFPage_GetRotation(page);
    // Of the page as it is looked at.
    final (width, height) = (
      _library.FPDF_GetPageWidthF(page),
      _library.FPDF_GetPageHeightF(page),
    );
    (double, double) place(double x, double y) => switch (turned) {
      1 => (y, x),
      2 => (width - x, y),
      3 => (width - y, height - x),
      _ => (x, height - y),
    };
    return [
      for (var at = 0; at < _library.FPDFText_CountChars(text); at++)
        // A space and an end of line that nobody wrote: [linesOf] finds them.
        if (_library.FPDFText_IsGenerated(text, at) != 1 &&
            _library.FPDFText_GetLooseCharBox(text, at, box) != 0 &&
            _library.FPDFText_GetCharOrigin(text, at, x, y) != 0)
          if ((
                place(box.ref.left, box.ref.bottom),
                place(box.ref.right, box.ref.top),
              )
              case ((final from, _), (final to, _)))
            (
              code: _library.FPDFText_GetUnicode(text, at),
              left: min(from, to),
              right: max(from, to),
              base: place(x.value, y.value).$2,
              size: _library.FPDFText_GetFontSize(text, at),
            ),
    ];
  });

  /// No paper is so thin once it is [drawn]. A file can say any size.
  static const _thinnest = 100;

  /// The page [number], [width] points wide unless it would be too long. Null
  /// when it is not there, or is no paper.
  T? drawn<T>(
    int number,
    T Function(int width, int height, _Draw draw) work, {
    required int width,
    required int longest,
  }) => _page(number, (page) {
    final long =
        _library.FPDF_GetPageHeightF(page) / _library.FPDF_GetPageWidthF(page);
    if (!long.isFinite || long <= 0 || longest / long < _thinnest) return null;
    final wide = min(width, longest ~/ long);
    final tall = (wide * long).round().clamp(1, longest);
    return work(
      wide,
      tall,
      (top, height) => _draw(page, wide, tall, top, height),
    );
  });

  /// Blue, green, red, and one byte that is not used.
  static const _points = 3;
  static const _white = 0xFFFFFFFF;

  /// With what was written over the page.
  static const _all = 1;

  Uint8List _draw(FPDF_PAGE page, int width, int height, int top, int tall) =>
      using((arena) {
        final size = width * tall * 4;
        final points = arena<Uint8>(size);
        final bitmap = _library.FPDFBitmap_CreateEx(
          width,
          tall,
          _points,
          points.cast(),
          width * 4,
        );
        try {
          _library
            ..FPDFBitmap_FillRect(bitmap, 0, 0, width, tall, _white)
            ..FPDF_RenderPageBitmap(
              bitmap,
              page,
              0,
              -top,
              width,
              height,
              0,
              _all,
            );
        } finally {
          _library.FPDFBitmap_Destroy(bitmap);
        }
        return Uint8List.fromList(points.asTypedList(size));
      });
}
