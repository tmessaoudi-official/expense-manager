import 'dart:math';
import 'dart:typed_data';

import 'package:expense_manager/receipts/paper.dart';
import 'package:flutter_test/flutter_test.dart';

/// A photo whose points [colour] gives, as red, green and blue.
Pixels _photo(
  int width,
  int height,
  (int, int, int) Function(int, int) colour,
) {
  final bytes = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final (red, green, blue) = colour(x, y);
      bytes.setAll((y * width + x) * 4, [red, green, blue, 255]);
    }
  }
  return Pixels(width, height, bytes);
}

/// Oak, which is as bright as paper and is not white.
(int, int, int) _wood(int x, int y) => (225 - y % 9, 180 - y % 9, 110);

/// Whether (x, y) is inside the four [corners], which turn as a clock does.
bool _isIn(List<Point<int>> corners, int x, int y) {
  for (var i = 0; i < 4; i++) {
    final (a, b) = (corners[i], corners[(i + 1) % 4]);
    if ((b.x - a.x) * (y - a.y) - (b.y - a.y) * (x - a.x) < 0) return false;
  }
  return true;
}

void main() {
  void near(Spot found, Point<int> real, Pixels photo) {
    expect(found.x * photo.width, closeTo(real.x, 12), reason: '$found $real');
    expect(found.y * photo.height, closeTo(real.y, 12), reason: '$found $real');
  }

  for (final (name, corners) in [
    (
      'held straight',
      const [
        Point(200, 90),
        Point(600, 90),
        Point(600, 1100),
        Point(200, 1100),
      ],
    ),
    (
      'turned a little',
      const [
        Point(260, 90),
        Point(640, 160),
        Point(470, 1100),
        Point(90, 1030),
      ],
    ),
    (
      'from below',
      const [
        Point(300, 100),
        Point(560, 100),
        Point(700, 1100),
        Point(160, 1100),
      ],
    ),
  ]) {
    test('the paper is found, $name', () {
      final random = Random(3);
      final photo = _photo(800, 1200, (x, y) {
        if (!_isIn(corners, x, y)) return _wood(x, y);
        // A shade across it, and print.
        final light = 250 - y ~/ 20 - random.nextInt(6);
        final isInk = y % 24 < 8 && x % 14 < 7;
        return isInk ? (50, 50, 55) : (light, light, light - 5);
      });
      final found = findPaper(photo);
      near(found.topLeft, corners[0], photo);
      near(found.topRight, corners[1], photo);
      near(found.bottomRight, corners[2], photo);
      near(found.bottomLeft, corners[3], photo);
    });
  }

  for (final (wide, high, degrees) in [
    (240, 860, 65),
    (240, 860, 80),
    (240, 860, 100),
    (240, 860, 30),
    (600, 400, 20),
    (600, 400, 30),
  ]) {
    test('a paper of $wide by $high is found, turned by $degrees', () {
      final angle = degrees * pi / 180;
      final corners = [
        for (final (x, y) in [(-1, -1), (1, -1), (1, 1), (-1, 1)])
          Point(
            (450 + (x * wide * cos(angle) - y * high * sin(angle)) / 2).round(),
            (600 + (x * wide * sin(angle) + y * high * cos(angle)) / 2).round(),
          ),
      ];
      final photo = _photo(
        900,
        1200,
        (x, y) => _isIn(corners, x, y) ? (240, 240, 238) : _wood(x, y),
      );
      final found = findPaper(photo);
      final all = [
        found.topLeft,
        found.topRight,
        found.bottomRight,
        found.bottomLeft,
      ];
      for (final real in corners) {
        final gaps = [
          for (final one in all)
            Point(
              one.x * 900,
              one.y * 1200,
            ).distanceTo(Point(real.x * 1.0, real.y * 1.0)),
        ];
        expect(gaps.reduce(min), lessThan(16), reason: '$real $found');
      }
      expect(isPaper(found), isTrue);
    });
  }

  // Flat, or seen from one end: 200 points wide there, 300 at the other.
  for (final (near, far, high) in [
    (400, 400, 700),
    (500, 500, 500),
    (600, 600, 400),
    (200, 300, 800),
    (300, 200, 800),
    // A long receipt.
    (80, 80, 1200),
  ]) {
    test('a paper of $near to $far by $high is found, however it lies', () {
      final step = near < 100 ? 6 : 15;
      for (var degrees = 0; degrees < 180; degrees += step) {
        final angle = degrees * pi / 180;
        final corners = [
          for (final (x, y) in [
            (-near, -high),
            (near, -high),
            (far, high),
            (-far, high),
          ])
            Point(
              (700 + (x * cos(angle) - y * sin(angle)) / 2).round(),
              (700 + (x * sin(angle) + y * cos(angle)) / 2).round(),
            ),
        ];
        final photo = _photo(
          1400,
          1400,
          (x, y) => _isIn(corners, x, y) ? (240, 240, 238) : _wood(x, y),
        );
        final found = findPaper(photo);
        expect(isPaper(found), isTrue);
        final all = [
          found.topLeft,
          found.topRight,
          found.bottomRight,
          found.bottomLeft,
        ];
        for (final real in corners) {
          final gaps = [
            for (final one in all)
              Point(
                one.x * 1400,
                one.y * 1400,
              ).distanceTo(Point(real.x * 1.0, real.y * 1.0)),
          ];
          expect(gaps.reduce(min), lessThan(20), reason: '$degrees $real');
        }
      }
    });
  }

  test('a finger on its side moves no corner', () {
    const corners = [
      Point(200, 90),
      Point(600, 90),
      Point(600, 1100),
      Point(200, 1100),
    ];
    final photo = _photo(800, 1200, (x, y) {
      final isFinger = x < 290 && y > 700 && y < 860;
      return isFinger
          ? (190, 130, 110)
          : _isIn(corners, x, y)
          ? (240, 240, 238)
          : _wood(x, y);
    });
    final found = findPaper(photo);
    near(found.topLeft, corners[0], photo);
    near(found.bottomLeft, corners[3], photo);
  });

  test('of the picture of a screen, all is taken', () {
    final screen = _photo(400, 900, (x, y) {
      final isInk = y % 30 < 10 && x > 30 && x < 300 && x % 12 < 6;
      return isInk ? (20, 20, 20) : (255, 255, 255);
    });
    final found = findPaper(screen);
    for (final (one, whole) in [
      (found.topLeft, wholePhoto.topLeft),
      (found.bottomRight, wholePhoto.bottomRight),
    ]) {
      expect(one.distanceTo(whole), lessThan(0.03));
    }
  });

  test('without a paper, and of a picture of nothing, all is taken', () {
    expect(findPaper(_photo(600, 800, _wood)), isNotNull);
    expect(findPaper(_photo(600, 800, (_, _) => (0, 0, 0))), wholePhoto);
    expect(findPaper(_photo(600, 800, (_, _) => (255, 255, 255))), wholePhoto);
    expect(findPaper(_photo(10, 10, (_, _) => (9, 9, 9))), wholePhoto);
    expect(findPaper(_photo(1, 1, (_, _) => (9, 9, 9))), wholePhoto);
    expect(findPaper(_photo(3000, 30, _wood)), wholePhoto);
  });

  test('what is seen from the side is made straight', () {
    // Four quarters of four colours, on a paper seen from below.
    const corners = [
      Point(300, 100),
      Point(560, 100),
      Point(700, 1100),
      Point(160, 1100),
    ];
    final photo = _photo(800, 1200, (x, y) {
      if (!_isIn(corners, x, y)) return (0, 0, 0);
      return x < 430 ? (255, 0, 0) : (0, 255, 0);
    });
    Spot at(Point<int> it) => Point(it.x / 800, it.y / 1200);
    final paper = straightened(photo, (
      topLeft: at(corners[0]),
      topRight: at(corners[1]),
      bottomRight: at(corners[2]),
      bottomLeft: at(corners[3]),
    ), width: 200);
    expect(paper.width, 200);
    (int, int, int) of(int x, int y) {
      final p = (y * paper.width + x) * 4;
      return (paper.bytes[p], paper.bytes[p + 1], paper.bytes[p + 2]);
    }

    for (final y in [4, paper.height ~/ 2, paper.height - 5]) {
      expect(of(5, y), (255, 0, 0), reason: '$y');
      expect(of(90, y), (255, 0, 0), reason: '$y');
      expect(of(110, y), (0, 255, 0), reason: '$y');
      expect(of(194, y), (0, 255, 0), reason: '$y');
    }
  });

  test('a long paper is not made higher than asked', () {
    final long = _photo(100, 2000, (_, _) => (255, 255, 255));
    final paper = straightened(long, wholePhoto, width: 900, highest: 1600);
    expect((paper.width, paper.height), (80, 1600));
  });

  test('corners that cross, or that hold nothing, are no paper', () {
    expect(isPaper(wholePhoto), isTrue);
    expect(
      isPaper((
        topLeft: wholePhoto.topRight,
        topRight: wholePhoto.topLeft,
        bottomRight: wholePhoto.bottomRight,
        bottomLeft: wholePhoto.bottomLeft,
      )),
      isFalse,
    );
    expect(
      isPaper((
        topLeft: const Point(0, 0),
        topRight: const Point(1, 0),
        bottomRight: const Point(1, 0.001),
        bottomLeft: const Point(0, 0.001),
      )),
      isFalse,
    );
  });

  test('a shade is made white, and print stays dark', () {
    final paper = _photo(300, 300, (x, y) {
      final light = 250 - y ~/ 3;
      return y % 30 < 6 && x % 20 < 4 ? (30, 30, 30) : (light, light, light);
    });
    final grey = forReader(paper);
    expect(grey, hasLength(300 * 300));
    int at(int x, int y) => grey[y * 300 + x];
    expect(at(12, 18), greaterThan(225));
    expect(at(12, 288), greaterThan(225));
    expect(at(2, 3), lessThan(140));
    expect(at(2, 273), lessThan(140));
  });
}
