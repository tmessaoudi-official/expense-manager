import 'dart:math';
import 'dart:typed_data';

import 'package:expense_manager/receipts/level.dart';
import 'package:expense_manager/receipts/paper.dart';
import 'package:flutter_test/flutter_test.dart';

const _width = 480;
const _height = 700;

/// A ticket of twenty articles, the name on the left and the price on the
/// right. Each row of print is [under] lower than on a flat paper, and that is
/// another figure at each place.
Uint8List _ticket(double Function(int x, int y) under) {
  final random = Random(7);
  final marks = <(int, int, int)>[
    for (var line = 0; line < 20; line++)
      for (final (from, to) in [(40, 250), (370, 430)])
        for (var x = from; x < to; x += 9)
          if (random.nextInt(6) > 0) (x, 60 + line * 28, 8 + random.nextInt(4)),
  ];
  final grey = Uint8List(_width * _height)..fillRange(0, _width * _height, 250);
  for (final (left, top, high) in marks) {
    for (var x = left; x < left + 6; x++) {
      for (var y = top; y < top + high; y++) {
        final to = (y + under(x, y)).round();
        if (to >= 0 && to < _height) grey[to * _width + x] = 30;
      }
    }
  }
  return grey;
}

/// The first dark row of the line that begins about [near], between two
/// columns.
int? _topOf(Uint8List grey, int from, int to, int near) {
  for (var y = near - 12; y < near + 14; y++) {
    var dark = 0;
    for (var x = from; x < to; x++) {
      if (grey[y * _width + x] < 140) dark++;
    }
    if (dark > (to - from) ~/ 4) return y;
  }
  return null;
}

/// How much lower the price of a line is than its name, at the most.
int _apart(Uint8List grey) {
  var most = 0;
  for (var line = 1; line < 19; line++) {
    final near = 60 + line * 28;
    final name = _topOf(grey, 40, 100, near);
    final price = _topOf(grey, 370, 430, near);
    if (name == null || price == null) return 99;
    most = max(most, (name - price).abs());
  }
  return most;
}

void main() {
  test('a level ticket stays level', () {
    final flat = _ticket((_, _) => 0);
    expect(_apart(flat), lessThanOrEqualTo(1));
    expect(_apart(levelled(flat, _width, _height)), lessThanOrEqualTo(2));
  });

  test('lines that slope more and more down the paper are made level', () {
    for (final side in [1, -1]) {
      double bent(int x, int y) =>
          side * (x - _width / 2) * (0.02 + 0.08 * y / _height);
      final ticket = _ticket(bent);
      expect(_apart(ticket), greaterThan(6));
      expect(_apart(levelled(ticket, _width, _height)), lessThanOrEqualTo(2));
    }
  });

  test('the prices of a paper that is rolled come beside their names', () {
    double rolled(int x, int y) => x < 300 ? 0 : -5.0;
    final ticket = _ticket(rolled);
    expect(_apart(ticket), greaterThan(3));
    expect(_apart(levelled(ticket, _width, _height)), lessThanOrEqualTo(2));
  });

  test('a picture without print, or too small for it, is given back', () {
    for (final (width, height) in [(1, 1), (30, 4), (40, 9), (480, 700)]) {
      final white = Uint8List(width * height)
        ..fillRange(0, width * height, 255);
      expect(levelled(white, width, height), white, reason: '$width×$height');
      final black = Uint8List(width * height);
      expect(levelled(black, width, height).length, width * height);
    }
  });

  test('the edges of the print are made clearer', () {
    final grey = Uint8List.fromList([
      for (var y = 0; y < 20; y++)
        for (var x = 0; x < 20; x++)
          if (x < 10) 200 else 100,
    ]);
    final sharp = sharpened(grey, 20, 20);
    int at(int x) => sharp[10 * 20 + x];
    expect(at(9), greaterThan(200));
    expect(at(10), lessThan(100));
    // Far from an edge nothing changes.
    expect((at(0), at(19)), (200, 100));
  });
}
