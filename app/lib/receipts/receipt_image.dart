import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:expense_manager/receipts/paper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as image;

/// A photo that was opened, and where its paper is.
typedef OpenedPhoto = ({Pixels pixels, Corners paper});

/// What the reader is given: one byte a point.
typedef GreyPaper = ({Uint8List grey, int width, int height});

/// The paper of a photo, made straight: the copy that is kept, a JPEG, and what
/// the reader is given.
typedef CutPaper = ({Uint8List kept, GreyPaper forReader});

/// It would fill the memory of the phone once open, and the app would be closed
/// without a word.
final class PictureTooLarge implements Exception {
  const new();

  @override
  String toString() => 'PictureTooLarge';
}

/// What is done to the photo of a receipt before it is read. All of it is away
/// from the thread that draws.
abstract interface class ReceiptImages {
  /// Null when [photo] is no picture that the phone can open. Throws
  /// [PictureTooLarge].
  Future<OpenedPhoto?> open(Uint8List photo);

  Future<CutPaper> cut(Pixels photo, Corners paper);

  /// Again from the copy that was [kept], when the app was closed before it was
  /// read. Null when it cannot be opened.
  Future<GreyPaper?> again(Uint8List kept);
}

final receiptImagesProvider = Provider<ReceiptImages>(
  (ref) => const PhoneImages(),
);

final class PhoneImages implements ReceiptImages {
  const new();

  /// The long side of what is opened: enough for a paper that fills half of the
  /// photo, and what a phone can hold.
  static const _opened = 2400;

  /// The most points of a picture that the phone opens whole before it makes it
  /// smaller, twice at four bytes each. A JPEG is opened small at once.
  static const _whole = 40000000;

  /// The long side of the copy that is kept (`CAP-007` acceptance 8).
  static const _kept = 1600;

  /// The reader reads small letters badly, and large ones no better.
  static const _read = 900;

  @override
  Future<OpenedPhoto?> open(Uint8List photo) async {
    final pixels = await _decoded(photo, _opened);
    if (pixels == null) return null;
    return (pixels: pixels, paper: await _found(pixels));
  }

  static Future<Corners> _found(Pixels pixels) =>
      Isolate.run(() => findPaper(pixels));

  @override
  Future<CutPaper> cut(Pixels photo, Corners paper) => _cut(photo, paper);

  static Future<CutPaper> _cut(Pixels photo, Corners paper) => Isolate.run(() {
    final kept = straightened(photo, paper, width: _kept, highest: _kept);
    return (
      kept: image.encodeJpg(
        image.Image.fromBytes(
          width: kept.width,
          height: kept.height,
          bytes: kept.bytes.buffer,
          numChannels: 4,
        ),
        quality: 82,
      ),
      forReader: _grey(straightened(photo, paper, width: _read)),
    );
  });

  @override
  Future<GreyPaper?> again(Uint8List kept) async {
    final pixels = await _decoded(kept, _kept);
    return pixels == null ? null : await _again(pixels);
  }

  static Future<GreyPaper> _again(Pixels pixels) =>
      Isolate.run(() => _grey(straightened(pixels, wholePhoto, width: _read)));

  static GreyPaper _grey(Pixels paper) =>
      (grey: forReader(paper), width: paper.width, height: paper.height);

  static bool _isJpeg(Uint8List file) =>
      file.length > 2 && file[0] == 0xFF && file[1] == 0xD8;

  /// How many points a picture of the HEIF family says that it has. Android
  /// opens one whole before anybody can ask how large it is. Zero for another.
  static int _pointsOf(Uint8List file) {
    if (file.length < 12 || !_isAt(file, 4, _heif)) return 0;
    final bytes = ByteData.sublistView(file);
    var points = 0;
    // The size of the whole, and of each tile and thumbnail, in the head.
    for (var at = 12; at + 16 <= min(file.length, _head); at++) {
      if (!_isAt(file, at, _size)) continue;
      points = max(points, bytes.getUint32(at + 8) * bytes.getUint32(at + 12));
    }
    return points;
  }

  static const _heif = 'ftyp';
  static const _size = 'ispe';
  static const _head = 1048576;

  static bool _isAt(Uint8List file, int at, String word) {
    for (var one = 0; one < word.length; one++) {
      if (file[at + one] != word.codeUnitAt(one)) return false;
    }
    return true;
  }

  /// Upright, as the camera was held, and at most [longest] on its long side.
  static Future<Pixels?> _decoded(Uint8List photo, int longest) async {
    ui.Image? picture;
    if (_pointsOf(photo) > _whole) throw const PictureTooLarge();
    try {
      final codec = await ui.instantiateImageCodecWithSize(
        await ui.ImmutableBuffer.fromUint8List(photo),
        getTargetSize: (width, height) {
          if (width * height > _whole && !_isJpeg(photo)) {
            throw const PictureTooLarge();
          }
          final long = max(width, height);
          return long <= longest
              ? const ui.TargetImageSize()
              : ui.TargetImageSize(
                  width: max(1, width * longest ~/ long),
                  height: max(1, height * longest ~/ long),
                );
        },
      );
      try {
        picture = (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
      final bytes = await picture.toByteData();
      if (bytes == null) return null;
      return Pixels(picture.width, picture.height, bytes.buffer.asUint8List());
    } on PictureTooLarge {
      rethrow;
      // What the phone says of a file it cannot open is not always the same.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      return null;
    } finally {
      picture?.dispose();
    }
  }
}
