import 'dart:typed_data';

import 'package:expense_manager/receipts/level.dart';
import 'package:expense_manager/receipts/paper.dart';
import 'package:expense_manager/receipts/receipt_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

/// A white paper on a dark table, upright in a photo that is held so.
Uint8List _photo({int width = 900, int height = 1200, int? turned}) {
  final photo = image.Image(width: width, height: height)
    ..clear(image.ColorRgb8(90, 60, 40));
  image.fillRect(
    photo,
    x1: width ~/ 4,
    y1: height ~/ 10,
    x2: width * 3 ~/ 4,
    y2: height * 9 ~/ 10,
    color: image.ColorRgb8(245, 245, 240),
  );
  if (turned != null) photo.exif.imageIfd.orientation = turned;
  return image.encodeJpg(photo);
}

/// What is done to a real picture before it is read and kept (`CAP-007`
/// acceptance 8).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const images = PhoneImages();

  test('its paper is found, cut, and kept small', () async {
    final opened = (await images.open(_photo(width: 2700, height: 3600)))!;
    // It is made smaller when it is opened.
    expect((opened.pixels.width, opened.pixels.height), (1800, 2400));
    expect(opened.paper.topLeft.x, closeTo(0.25, 0.02));
    expect(opened.paper.bottomRight.y, closeTo(0.9, 0.02));
    final (:kept, forReader: (:grey, :width, :height)) = await images.cut(
      opened.pixels,
      opened.paper,
    );
    final copy = image.decodeJpg(kept)!;
    expect(copy.height, lessThanOrEqualTo(1600));
    expect(copy.width / copy.height, closeTo(1350 / 2880, 0.02));
    // The table is gone.
    expect(copy.getPixel(4, copy.height ~/ 2).r, greaterThan(220));
    expect((grey.length, width), (width * height, 900));
    final again = (await images.again(kept))!;
    expect((again.grey.length, again.width), (again.width * again.height, 900));
  });

  test('its print is made level and clear for the reader', () async {
    // The lines slope, and more so down the paper.
    final photo = image.Image(width: 900, height: 1200)
      ..clear(image.ColorRgb8(245, 245, 240));
    for (var line = 0; line < 24; line++) {
      for (var mark = 0; mark < 60; mark++) {
        if ((mark * 7 + line * 5) % 6 == 0) continue;
        final x = 60 + mark * 13;
        final y = 80 + line * 42 + x * line ~/ 300;
        image.fillRect(
          photo,
          x1: x,
          y1: y,
          x2: x + 7,
          y2: y + 12,
          color: image.ColorRgb8(110, 110, 110),
        );
      }
    }
    final opened = (await images.open(image.encodePng(photo)))!;
    final cut = await images.cut(opened.pixels, wholePhoto);
    // So is that of the copy that was kept, when it is read again.
    final kept = (await images.open(cut.kept))!.pixels;
    for (final (pixels, read) in [
      (opened.pixels, cut.forReader),
      (kept, (await images.again(cut.kept))!),
    ]) {
      final paper = straightened(pixels, wholePhoto, width: 900);
      final (:width, :height) = (width: paper.width, height: paper.height);
      final grey = forReader(paper);
      final level = levelled(grey, width, height);
      expect(level, isNot(grey));
      expect(sharpened(level, width, height), isNot(level));
      expect(read.grey, sharpened(level, width, height));
    }
  });

  test('it is upright, as the camera was held', () async {
    // The camera wrote that the picture is to be turned by a quarter.
    final opened = (await images.open(_photo(turned: 6)))!;
    expect((opened.pixels.width, opened.pixels.height), (1200, 900));
  });

  test('one that would fill the memory is refused before it is opened', () {
    // One bit a point: a small file, 192 MB once open.
    final huge = image.encodePng(
      image.Image(
        width: 8000,
        height: 6000,
        numChannels: 1,
        format: image.Format.uint1,
      ),
    );
    expect(images.open(huge), throwsA(isA<PictureTooLarge>()));
  });

  test('so is one of a kind that the phone opens whole at once', () async {
    // The head of an HEIC file: its size, and those of its tiles.
    Uint8List heic(int width, int height) => Uint8List.fromList([
      0, 0, 0, 24, ...'ftypheic'.codeUnits, 0, 0, 0, 0, //
      ...'mif1heic'.codeUnits,
      for (final (width, height) in [
        (512, 512),
        (width, height),
        (320, 240),
      ]) ...[
        0, 0, 0, 20, ...'ispe'.codeUnits, 0, 0, 0, 0, //
        for (final side in [width, height])
          for (final at in [24, 16, 8, 0]) side >> at & 0xFF,
      ],
    ]);
    await expectLater(
      images.open(heic(12240, 16320)),
      throwsA(isA<PictureTooLarge>()),
    );
    await expectLater(
      images.open(heic(0xFFFFFFFF, 0xFFFFFFFF)),
      throwsA(isA<PictureTooLarge>()),
    );
    // It is no picture beyond its head.
    expect(await images.open(heic(4032, 3024)), isNull);
    // The same letters among the points say nothing.
    final points = [...'....ispe'.codeUnits, for (var i = 0; i < 12; i++) 255];
    expect(
      await images.open(Uint8List.fromList([...heic(4032, 3024), ...points])),
      isNull,
    );
  });

  test(
    'a photo made of several passes is held whole, one of one is not',
    () async {
      // Up to the size, after a part that says something else.
      Uint8List jpeg(int kind, int side) => Uint8List.fromList([
        0xFF, 0xD8, 0xFF, 0xE1, 0, 6, 0xFF, 0xC2, 1, 1, //
        0xFF, kind, 0, 17, 8, side >> 8, side & 0xFF, side >> 8, side & 0xFF, 3,
        1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1,
      ]);
      await expectLater(
        images.open(jpeg(0xC2, 12000)),
        throwsA(isA<PictureTooLarge>()),
      );
      expect(await images.open(jpeg(0xC2, 6000)), isNull);
      expect(await images.open(jpeg(0xC0, 12000)), isNull);
    },
  );

  test('a file that is no picture is not opened', () async {
    final words = Uint8List.fromList('not a picture'.codeUnits);
    expect(await images.open(words), isNull);
    expect(await images.again(words), isNull);
  });

  test('nothing of where it was taken is kept', () async {
    final photo = image.decodeJpg(_photo())!;
    photo.exif.gpsIfd.gpsLatitude = 48.85;
    final opened = (await images.open(image.encodeJpg(photo)))!;
    final cut = await images.cut(opened.pixels, wholePhoto);
    expect(image.decodeJpg(cut.kept)!.exif.gpsIfd.isEmpty, isTrue);
  });
}
