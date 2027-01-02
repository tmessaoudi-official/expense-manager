import 'dart:math';
import 'dart:typed_data';

/// Makes the lines of print level in the [grey] picture of a paper, dark on
/// white. A paper that is bent is not flat when its corners are: its lines
/// slope, each its own way, and a reader takes the price of one article with
/// the name of another.
///
/// First each place down the paper is turned as a whole, then what is left is
/// moved strip by strip. What is level already is given back as it is.
Uint8List levelled(Uint8List grey, int width, int height) {
  // Too narrow to be cut in strips, it holds nothing that can be read.
  if (width < 120) return grey;
  final page = _Page(grey, width, height);
  if (page.tops.length < 2) return grey;
  page
    ..turn()
    ..settle()
    ..settle()
    ..settle();
  return page.drawn();
}

final class _Page {
  new(this.grey, this.width, this.height)
    : band = width ~/ 5,
      every = max(1, width ~/ 15),
      strip = width / _strips {
    tops = [for (var top = 0; top + band <= height; top += every) top];
    ink = [for (var at = 0; at < _strips; at++) _inkOf(at)];
    moves = [for (final _ in tops) Float64List(_strips)];
  }

  /// The paper is looked at in so many strips, from left to right.
  static const _strips = 24;

  /// The steepest slope, in steps of one in a hundred.
  static const _steepest = 24;

  /// What one step more, from one place to the next, has to bring: the slope of
  /// a paper changes little by little.
  static const _stiffDown = 0.35;

  /// The same from one strip to the next, for each step more, twice over.
  static const _stiffAcross = 0.008;

  /// A strip that is no darker than this has dust on it, not print.
  static const _speck = 400;

  final Uint8List grey;
  final int width;
  final int height;

  /// How high a place is: some lines of print.
  final int band;

  /// How far it is from one place to the next.
  final int every;
  final double strip;

  /// Where each place begins.
  late final List<int> tops;

  /// How dark each row of each strip is.
  late final List<Int32List> ink;

  /// How far under its own row each place has its print, strip by strip.
  late List<Float64List> moves;

  Int32List _inkOf(int at) {
    final (from, to) = ((at * strip).floor(), ((at + 1) * strip).floor());
    final rows = Int32List(height);
    for (var y = 0; y < height; y++) {
      for (var x = from; x < to; x++) {
        rows[y] += max(0, 200 - grey[y * width + x]);
      }
    }
    // What is dark over more rows than a letter is the table, or a thumb.
    final full = (to - from) * 90;
    for (var y = 0; y < height; y++) {
      final begin = y;
      while (y < height && rows[y] > full) {
        y++;
      }
      if (y - begin > width ~/ 15) rows.fillRange(begin, y, 0);
    }
    return rows;
  }

  double _middleOf(int at) => (at + 0.5) * strip - width / 2;

  /// Of print that is level, the rows are dark and white in turn: the slope
  /// where they differ most is the one of the lines.
  void turn() {
    final steps = [
      for (final top in tops)
        _even([
          for (var slope = -_steepest; slope <= _steepest; slope++)
            _sharpness(top, slope / 100),
        ]),
    ];
    final best = _way(steps, (from, to) => _stiffDown * (from - to).abs());
    for (final (place, step) in best.indexed) {
      for (var at = 0; at < _strips; at++) {
        moves[place][at] = _middleOf(at) * (step - _steepest) / 100;
      }
    }
  }

  double _sharpness(int top, double slope) {
    final by = [
      for (var at = 0; at < _strips; at++) (_middleOf(at) * slope).round(),
    ];
    var (score, before) = (0.0, 0);
    for (var y = top; y < top + band; y++) {
      var sum = 0;
      for (var at = 0; at < _strips; at++) {
        sum += _inkAt(at, y + by[at]);
      }
      if (y > top) score += (sum - before) * (sum - before);
      before = sum;
    }
    return score;
  }

  int _inkAt(int at, int y) => y < 0 || y >= height ? 0 : ink[at][y];

  static List<double> _even(List<double> scores) {
    final mean = scores.reduce((a, b) => a + b) / scores.length;
    return [for (final one in scores) one / max(1, mean)];
  }

  /// Moves each strip where its print goes best with that of the others.
  void settle() {
    final reach = max(1, width ~/ 100);
    final now = [
      for (var at = 0; at < _strips; at++)
        Int32List.fromList([
          for (var y = 0; y < height; y++)
            _inkAt(at, (y + _moveOf(at, _placeOf(y))).round()),
        ]),
    ];
    final next = [
      for (final (place, top) in tops.indexed)
        _settled(now, top, reach, moves[place]),
    ];
    // One place that is wrong alone follows those around it.
    moves = [
      for (var place = 0; place < next.length; place++)
        Float64List.fromList([
          for (var at = 0; at < _strips; at++)
            _median([
              for (
                var near = max(0, place - 2);
                near <= min(next.length - 1, place + 2);
                near++
              )
                next[near][at],
            ]),
        ]),
    ];
  }

  Float64List _settled(
    List<Int32List> now,
    int top,
    int reach,
    Float64List from,
  ) {
    final all = Int32List(band);
    for (final one in now) {
      for (var y = 0; y < band; y++) {
        all[y] += one[top + y];
      }
    }
    final best = _way([
      for (final one in now) _likeness(one, all, top, reach),
    ], (from, to) => _stiffAcross * (from - to) * (from - to));
    return Float64List.fromList([
      for (final (at, step) in best.indexed) from[at] + step - reach,
    ]);
  }

  /// How well [one] strip goes with the others, moved by each of the steps:
  /// one is the same print, nothing is another. What counts is that the rows
  /// are dark at the same places, not how dark they are: the few figures of a
  /// price weigh as much as its name.
  static List<double> _likeness(
    Int32List one,
    Int32List all,
    int top,
    int reach,
  ) {
    final many = all.length - 2 * reach;
    final others = _about([
      for (var y = reach; y < reach + many; y++) all[y] - one[top + y],
    ]);
    final print = sqrt(_square(others)) + 1;
    return [
      for (var by = 0; by <= 2 * reach; by++)
        () {
          final own = _about([
            for (var y = 0; y < many; y++) one[top + by + y],
          ]);
          var both = 0.0;
          for (var y = 0; y < many; y++) {
            both += own[y] * others[y];
          }
          final dark = sqrt(_square(own) + many * _speck * _speck);
          return both / (dark * print);
        }(),
    ];
  }

  /// Each of [rows] less their mean.
  static Float64List _about(List<int> rows) {
    final mean = rows.reduce((a, b) => a + b) / rows.length;
    return Float64List.fromList([for (final one in rows) one - mean]);
  }

  static double _square(Float64List some) =>
      some.fold(0, (sum, one) => sum + one * one);

  static double _median(List<double> some) => (some..sort())[some.length ~/ 2];

  /// One step for each of [rows], for the most of what they are worth in all,
  /// less what it [costs] to go from one to another.
  static List<int> _way(
    List<List<double>> rows,
    double Function(int from, int to) costs,
  ) {
    var worth = rows.first;
    final came = <List<int>>[];
    for (final row in rows.skip(1)) {
      final (next, from) = (<double>[], <int>[]);
      for (var to = 0; to < row.length; to++) {
        var (best, at) = (double.negativeInfinity, 0);
        for (var one = 0; one < worth.length; one++) {
          final sum = worth[one] - costs(one, to);
          if (sum > best) (best, at) = (sum, one);
        }
        next.add(best + row[to]);
        from.add(at);
      }
      worth = next;
      came.add(from);
    }
    var at = worth.indexOf(worth.reduce(max));
    final way = [at];
    for (final from in came.reversed) {
      at = from[at];
      way.add(at);
    }
    return way.reversed.toList();
  }

  /// Between which two places the row [y] is, and how near to the second.
  (int, int, double) _placeOf(int y) {
    final at = max<double>(0, min((y - band / 2) / every, tops.length - 1.0));
    final before = min(at.floor(), tops.length - 2);
    return (before, before + 1, at - before);
  }

  double _moveOf(int at, (int, int, double) place) {
    final (before, after, near) = place;
    final (one, two) = (moves[before][at], moves[after][at]);
    return one + (two - one) * near;
  }

  Uint8List drawn() {
    final to = Uint8List(grey.length)..fillRange(0, grey.length, 255);
    for (var y = 0; y < height; y++) {
      final place = _placeOf(y);
      final row = [for (var at = 0; at < _strips; at++) _moveOf(at, place)];
      for (var x = 0; x < width; x++) {
        final across = max<double>(0, min(x / strip - 0.5, _strips - 1.0));
        final left = min(across.floor(), _strips - 2);
        final from =
            y + row[left] + (row[left + 1] - row[left]) * (across - left);
        final above = from.floor();
        if (above < 0 || above >= height) continue;
        final under = min(above + 1, height - 1);
        final near = from - above;
        to[y * width + x] =
            (grey[above * width + x] * (1 - near) +
                    grey[under * width + x] * near)
                .round();
      }
    }
    return to;
  }
}
