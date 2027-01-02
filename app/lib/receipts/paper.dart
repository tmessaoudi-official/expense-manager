import 'dart:math';
import 'dart:typed_data';

/// A photo as it is in memory: four bytes for each point, red first, row after
/// row.
final class Pixels {
  new(this.width, this.height, this.bytes)
    : assert(bytes.length == width * height * 4, 'RGBA');

  final int width;
  final int height;
  final Uint8List bytes;
}

typedef Spot = Point<double>;

/// The four corners of the paper in a photo, each between 0 and 1 of its width
/// and of its height.
typedef Corners = ({
  Spot topLeft,
  Spot topRight,
  Spot bottomRight,
  Spot bottomLeft,
});

/// All of the photo: a picture of a screen, or no paper that stands out.
const Corners wholePhoto = (
  topLeft: Point(0, 0),
  topRight: Point(1, 0),
  bottomRight: Point(1, 1),
  bottomLeft: Point(0, 1),
);

/// Where the paper is in [photo]: the largest place that is white, for wood is
/// bright and is not white. The user sees it, and moves the corners.
Corners findPaper(Pixels photo) {
  final step = max(1, max(photo.width, photo.height) ~/ 400);
  final width = photo.width ~/ step;
  final height = photo.height ~/ step;
  if (width < 20 || height < 20) return wholePhoto;
  var light = Uint8List(width * height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      light[y * width + x] = _darkest(photo, x * step, y * step, step);
    }
  }
  light = _blurred(light, width, height, 1);
  final paper = _largest(light, width, height, _threshold(light));
  // Of a screen, nearly all is white; of a table, nothing is.
  if (paper.length < light.length ~/ 25) return wholePhoto;

  final left = <int, int>{};
  final right = <int, int>{};
  final top = <int, int>{};
  final bottom = <int, int>{};
  for (final at in paper) {
    final (x, y) = (at % width, at ~/ width);
    left[y] = min(left[y] ?? x, x);
    right[y] = max(right[y] ?? x, x);
    top[x] = min(top[x] ?? y, y);
    bottom[x] = max(bottom[x] ?? y, y);
  }
  // x = a.y + b for the sides, y = a.x + b for the two others.
  final (l, r) = (_line(left), _line(right));
  // Near the corners the end of a column is the side of the paper.
  bool isInside(int x, int y) {
    final (from, to) = (l.slope * y + l.start, r.slope * y + r.start);
    return x > from + (to - from) / 8 && x < to - (to - from) / 8;
  }

  top.removeWhere((x, y) => !isInside(x, y));
  bottom.removeWhere((x, y) => !isInside(x, y));
  // Of a long one that lies on its side, hardly any column is left.
  final found = top.length < 5 || bottom.length < 5
      ? wholePhoto
      : _between(l, r, _line(top), _line(bottom), width, height);
  // Row by row, the sides of a paper that lies on its side are two edges in
  // one, and four around all of it are nearer to what is white. Beside a white
  // seat, they are not.
  double likeness(Corners corners) =>
      isPaper(corners) ? _likeness(corners, left, right, width, height) : 0;
  final outline = _aroundAll(
    [
      for (final MapEntry(key: y, value: x) in left.entries) ...[
        Point(x, y),
        Point(x, y + 1),
        Point(right[y]! + 1, y),
        Point(right[y]! + 1, y + 1),
      ],
    ],
    width,
    height,
  );
  final (ofLines, ofOutline) = (likeness(found), likeness(outline));
  if (max(ofLines, ofOutline) == 0) return wholePhoto;
  return ofLines >= ofOutline ? found : outline;
}

/// Where the four lines meet, in a photo of [width] by [height] points.
Corners _between(
  _Line left,
  _Line right,
  _Line top,
  _Line bottom,
  int width,
  int height,
) {
  Spot corner(_Line side, _Line end, double past, double under) {
    final y =
        (end.slope * side.start + end.start) / (1 - end.slope * side.slope);
    final x = side.slope * y + side.start;
    return Point(
      ((x + past) / width).clamp(0, 1),
      ((y + under) / height).clamp(0, 1),
    );
  }

  return (
    topLeft: corner(left, top, 0, 0),
    topRight: corner(right, top, 1, 0),
    bottomRight: corner(right, bottom, 1, 1),
    bottomLeft: corner(left, bottom, 0, 1),
  );
}

/// How much of what [corners] stand around is between [left] and [right] too,
/// row by row: 1 when the two are the same.
double _likeness(
  Corners corners,
  Map<int, int> left,
  Map<int, int> right,
  int width,
  int height,
) {
  final (:topLeft, :topRight, :bottomRight, :bottomLeft) = corners;
  final around = [topLeft, topRight, bottomRight, bottomLeft];
  var (both, either) = (0, 0);
  for (var row = 0; row < height; row++) {
    final y = (row + 0.5) / height;
    // Where the four sides cross this row.
    final crossings = [
      for (var i = 0; i < 4; i++)
        if ((around[i], around[(i + 1) % 4]) case (final a, final b)
            when (a.y <= y) != (b.y <= y))
          ((a.x + (y - a.y) * (b.x - a.x) / (b.y - a.y)) * width).round(),
    ]..sort();
    final (from, to) = crossings.length == 2
        ? (crossings.first, crossings.last)
        : (0, 0);
    final start = left[row] ?? 0;
    final end = left.containsKey(row) ? right[row]! + 1 : 0;
    final shared = max<int>(0, min(to, end) - max(from, start));
    both += shared;
    either += to - from + end - start - shared;
  }
  return both / either;
}

/// Four sides around [points], however they lie: those that hold the least
/// beside them. Its top is what is up in the photo. [wholePhoto] when there are
/// no four.
Corners _aroundAll(List<Point<int>> points, int width, int height) {
  final around = _hull(points);
  while (around.length > 4) {
    var least = double.infinity;
    var at = -1;
    var meeting = around.first;
    final many = around.length;
    for (var i = 0; i < many; i++) {
      // The side from b to c goes, and the two beside it go on until they meet.
      final (a, b) = (around[(i - 1) % many], around[i]);
      final (c, d) = (around[(i + 1) % many], around[(i + 2) % many]);
      final (before, after) = (b - a, c - d);
      final turn = after.x * before.y - after.y * before.x;
      if (turn <= 0) continue;
      final gap = c - b;
      final far = (after.x * gap.y - after.y * gap.x) / turn;
      if (far < 0) continue;
      final it = b + before * far;
      final more = ((it.x - b.x) * gap.y - (it.y - b.y) * gap.x).abs();
      if (more < least) (least, at, meeting) = (more, i, it);
    }
    if (at < 0) return wholePhoto;
    around[at] = meeting;
    around.removeAt((at + 1) % many);
  }
  if (around.length < 4) return wholePhoto;
  // The side nearest to one that goes to the right is the top.
  double lean(int i) {
    final side = around[(i + 1) % 4] - around[i];
    return atan2(side.y, side.x).abs();
  }

  final top = [0, 1, 2, 3].reduce((a, b) => lean(a) <= lean(b) ? a : b);
  Spot corner(int i) {
    final it = around[(top + i) % 4];
    return Point((it.x / width).clamp(0, 1), (it.y / height).clamp(0, 1));
  }

  return (
    topLeft: corner(0),
    topRight: corner(1),
    bottomRight: corner(2),
    bottomLeft: corner(3),
  );
}

/// The outermost of [points], turning as a clock does (Andrew, 1979).
List<Spot> _hull(List<Point<int>> points) {
  final sorted = [...points]
    ..sort((a, b) => a.x != b.x ? a.x - b.x : a.y - b.y);
  List<Point<int>> half(Iterable<Point<int>> some) {
    final kept = <Point<int>>[];
    for (final it in some) {
      while (kept.length > 1) {
        final (a, b) = (kept[kept.length - 2], kept.last);
        if ((b.x - a.x) * (it.y - b.y) - (b.y - a.y) * (it.x - b.x) > 0) break;
        kept.removeLast();
      }
      kept.add(it);
    }
    return kept..removeLast();
  }

  return [
    for (final it in half(sorted).followedBy(half(sorted.reversed)))
      Point(it.x * 1.0, it.y * 1.0),
  ];
}

/// Whether the corners stand around something, each in its place: a cross or a
/// line cannot be made straight.
bool isPaper(Corners corners) {
  final (:topLeft, :topRight, :bottomRight, :bottomLeft) = corners;
  final around = [topLeft, topRight, bottomRight, bottomLeft];
  for (var i = 0; i < 4; i++) {
    final (a, b, c) = (around[i], around[(i + 1) % 4], around[(i + 2) % 4]);
    final turn = (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x);
    if (turn <= 0) return false;
  }
  return _areaOf(corners) > 0.02;
}

double _areaOf(Corners corners) {
  final (:topLeft, :topRight, :bottomRight, :bottomLeft) = corners;
  final (across, down) = (bottomRight - topLeft, bottomLeft - topRight);
  return (across.x * down.y - down.x * across.y) / 2;
}

/// The paper of [photo] seen from above, [width] points wide or less, so that
/// it is not higher than [highest].
Pixels straightened(
  Pixels photo,
  Corners corners, {
  required int width,
  int highest = 6000,
}) {
  Spot at(Spot corner) =>
      Point(corner.x * photo.width, corner.y * photo.height);
  final (a, b) = (at(corners.topLeft), at(corners.topRight));
  final (c, d) = (at(corners.bottomRight), at(corners.bottomLeft));
  final wide = (a.distanceTo(b) + d.distanceTo(c)) / 2;
  final high = (a.distanceTo(d) + b.distanceTo(c)) / 2;
  final scale = min(width / wide, highest / high);
  final (w, h) = (
    max(1, (wide * scale).round()),
    max(1, (high * scale).round()),
  );
  // The square of 1 by 1 onto the four corners (Heckbert, 1989).
  final (ex, ey) = (a.x - b.x + c.x - d.x, a.y - b.y + c.y - d.y);
  final (bx, by) = (b.x - c.x, b.y - c.y);
  final (dx, dy) = (d.x - c.x, d.y - c.y);
  final det = bx * dy - dx * by;
  final g = (ex * dy - dx * ey) / det;
  final k = (bx * ey - ex * by) / det;
  final (m0, m1) = (b.x - a.x + g * b.x, d.x - a.x + k * d.x);
  final (m3, m4) = (b.y - a.y + g * b.y, d.y - a.y + k * d.y);
  final to = Uint8List(w * h * 4);
  final from = photo.bytes;
  final (lastX, lastY) = (photo.width - 1, photo.height - 1);
  final (lastEdgeX, lastEdgeY) = (lastX * 1.0, lastY * 1.0);
  var out = 0;
  for (var row = 0; row < h; row++) {
    final v = (row + 0.5) / h;
    for (var column = 0; column < w; column++) {
      final u = (column + 0.5) / w;
      final z = g * u + k * v + 1;
      final x = min(
        max<double>((m0 * u + m1 * v + a.x) / z - 0.5, 0),
        lastEdgeX,
      );
      final y = min(
        max<double>((m3 * u + m4 * v + a.y) / z - 0.5, 0),
        lastEdgeY,
      );
      final (x0, y0) = (x.toInt(), y.toInt());
      final (x1, y1) = (min(x0 + 1, lastX), min(y0 + 1, lastY));
      final (fx, fy) = (x - x0, y - y0);
      final p = (y0 * photo.width + x0) * 4;
      final q = (y0 * photo.width + x1) * 4;
      final r = (y1 * photo.width + x0) * 4;
      final s = (y1 * photo.width + x1) * 4;
      for (var c = 0; c < 3; c++) {
        final up = from[p + c] * (1 - fx) + from[q + c] * fx;
        final down = from[r + c] * (1 - fx) + from[s + c] * fx;
        to[out++] = (up * (1 - fy) + down * fy).round();
      }
      to[out++] = 255;
    }
  }
  return Pixels(w, h, to);
}

/// [paper] in grey as the reader likes it, one byte a point: every shade and
/// fold of the paper is made white, and nothing is made black. A picture in
/// black and white only is read far worse.
Uint8List forReader(Pixels paper) {
  final Pixels(:width, :height, :bytes) = paper;
  final grey = Uint8List(width * height);
  for (var at = 0; at < grey.length; at++) {
    final p = at * 4;
    grey[at] =
        (bytes[p] * 299 + bytes[p + 1] * 587 + bytes[p + 2] * 114) ~/ 1000;
  }
  final around = _blurred(grey, width, height, max(2, width ~/ 18));
  for (var at = 0; at < grey.length; at++) {
    grey[at] = min(255, grey[at] * 235 ~/ max(1, around[at]));
  }
  return _blurred(grey, width, height, 1);
}

/// The edges of the print made clearer: what each point has more than those
/// around it counts twice. Two figures that touch are told apart.
Uint8List sharpened(Uint8List grey, int width, int height) {
  final around = _blurred(grey, width, height, 2);
  return Uint8List.fromList([
    for (final (at, one) in grey.indexed)
      (one + one - around[at]).clamp(0, 255),
  ]);
}

/// Of the three colours of a point the weakest, over a square of [step].
int _darkest(Pixels photo, int left, int top, int step) {
  var (sum, count) = (0, 0);
  final every = max(1, step ~/ 3);
  for (var y = top; y < top + step; y += every) {
    for (var x = left; x < left + step; x += every) {
      final p = (y * photo.width + x) * 4;
      final bytes = photo.bytes;
      sum += min(bytes[p], min(bytes[p + 1], bytes[p + 2]));
      count++;
    }
  }
  return sum ~/ count;
}

/// Close to a Gaussian of deviation [radius]: three means one after another.
Uint8List _blurred(Uint8List from, int width, int height, int radius) {
  var one = from;
  for (var time = 0; time < 3; time++) {
    one = _means(_means(one, width, height, radius), height, width, radius);
  }
  return one;
}

/// The mean along each row, given with rows and columns exchanged.
Uint8List _means(Uint8List from, int width, int height, int radius) {
  final to = Uint8List(from.length);
  final reach = min(radius, width - 1);
  for (var y = 0; y < height; y++) {
    final row = y * width;
    var sum = 0;
    var count = 0;
    for (var x = 0; x < reach; x++) {
      sum += from[row + x];
      count++;
    }
    for (var x = 0; x < width; x++) {
      if (x + reach < width) {
        sum += from[row + x + reach];
        count++;
      }
      if (x > reach) {
        sum -= from[row + x - reach - 1];
        count--;
      }
      to[x * height + y] = sum ~/ count;
    }
  }
  return to;
}

/// What tells the bright points from the others best (Otsu, 1979).
int _threshold(Uint8List light) {
  final many = List.filled(256, 0);
  for (final one in light) {
    many[one]++;
  }
  var total = 0;
  for (var i = 0; i < 256; i++) {
    total += i * many[i];
  }
  var (dark, sum, best, at) = (0, 0, 0.0, 0);
  for (var i = 0; i < 256; i++) {
    dark += many[i];
    sum += i * many[i];
    final bright = light.length - dark;
    if (dark == 0 || bright == 0) continue;
    final gap = sum / dark - (total - sum) / bright;
    final apart = dark * bright * gap * gap;
    if (apart > best) (best, at) = (apart, i);
  }
  return at;
}

/// The points of the largest place that is above [threshold].
List<int> _largest(Uint8List light, int width, int height, int threshold) {
  final seen = Uint8List(light.length);
  var largest = <int>[];
  for (var first = 0; first < light.length; first++) {
    if (seen[first] == 1 || light[first] <= threshold) continue;
    seen[first] = 1;
    final place = [first];
    for (var next = 0; next < place.length; next++) {
      final at = place[next];
      final x = at % width;
      for (final beside in [
        if (x > 0) at - 1,
        if (x < width - 1) at + 1,
        if (at >= width) at - width,
        if (at + width < light.length) at + width,
      ]) {
        if (seen[beside] == 1 || light[beside] <= threshold) continue;
        seen[beside] = 1;
        place.add(beside);
      }
    }
    if (place.length > largest.length) largest = place;
  }
  return largest;
}

typedef _Line = ({double slope, double start});

/// The line through most of [points], whatever the others do (Theil and Sen):
/// a torn corner, a fold, a finger. The two ends are left out.
_Line _line(Map<int, int> points) {
  final keys = points.keys.toList()..sort();
  final cut = keys.length ~/ 12;
  final some = keys.sublist(cut, keys.length - cut);
  double middle(List<double> all) => (all..sort())[all.length ~/ 2];
  final every = max(1, some.length ~/ 120);
  final apart = max(1, some.length ~/ 8);
  final slopes = <double>[];
  for (var i = 0; i < some.length; i += every) {
    for (var j = i + apart; j < some.length; j += every) {
      final gap = points[some[j]]! - points[some[i]]!;
      slopes.add(gap / (some[j] - some[i]));
    }
  }
  final slope = slopes.isEmpty ? 0.0 : middle(slopes);
  return (
    slope: slope,
    start: middle([for (final at in some) points[at]! - slope * at]),
  );
}
