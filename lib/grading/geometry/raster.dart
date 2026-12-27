import 'dart:math' as math;
import 'dart:typed_data';

import '../input.dart';
import 'point.dart';

/// Side of the square grading grid.
const int kGridSize = 64;

/// A binary raster (1 = ink), row-major.
class Mask {
  Mask(this.width, this.height) : data = Uint8List(width * height);
  Mask.fromData(this.width, this.height, this.data) : assert(data.length == width * height);

  final int width;
  final int height;
  final Uint8List data;

  bool get(int x, int y) => x >= 0 && y >= 0 && x < width && y < height && data[y * width + x] != 0;
  void set(int x, int y, [bool v = true]) {
    if (x >= 0 && y >= 0 && x < width && y < height) data[y * width + x] = v ? 1 : 0;
  }

  int get count {
    var c = 0;
    for (final v in data) {
      if (v != 0) c++;
    }
    return c;
  }

  bool get isEmpty => count == 0;

  /// Ink pixel centres.
  List<P2> get points => [
    for (var y = 0; y < height; y++)
      for (var x = 0; x < width; x++)
        if (data[y * width + x] != 0) P2(x + 0.5, y + 0.5),
  ];

  /// Bounds of the ink in pixel units (inclusive cells), or null when empty.
  Bounds? get bounds {
    int? x0, y0, x1, y1;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (data[y * width + x] == 0) continue;
        x0 = x0 == null ? x : math.min(x0, x);
        x1 = x1 == null ? x : math.max(x1, x);
        y0 ??= y;
        y1 = y;
      }
    }
    if (x0 == null) return null;
    return Bounds(x0.toDouble(), y0!.toDouble(), x1! + 1.0, y1! + 1.0);
  }

  Mask copy() => Mask.fromData(width, height, Uint8List.fromList(data));

  /// Debug rendering ('#' ink, '.' empty).
  String toAscii() {
    final sb = StringBuffer();
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        sb.write(data[y * width + x] != 0 ? '#' : '.');
      }
      sb.writeln();
    }
    return sb.toString();
  }
}

/// Maps lesson-frame canvas coordinates into the [kGridSize]² grid: uniform
/// scale by the larger box side, box centred in the grid.
class GridMapping {
  GridMapping(GradingFrame frame, {this.size = kGridSize})
    : scale = size / math.max(frame.box.width, frame.box.height),
      _cx = frame.box.centerX,
      _cy = frame.box.centerY;

  final int size;
  final double scale;
  final double _cx, _cy;

  /// Canvas x → grid x.
  double gx(double x) => size / 2 + (x - _cx) * scale;

  /// Canvas y → grid y.
  double gy(double y) => size / 2 + (y - _cy) * scale;

  P2 toGrid(double x, double y) => P2(gx(x), gy(y));

  /// Canvas offset of the grid origin (for rendering): grid = (canvas - origin) * scale.
  double get originX => _cx - size / 2 / scale;
  double get originY => _cy - size / 2 / scale;

  List<List<P2>> strokes(List<GradingStroke> strokes) => [
    for (final s in strokes) [for (final p in s.points) toGrid(p.x, p.y)],
  ];
}

/// Rasterises polylines (grid coordinates) into a mask with a round pen of
/// diameter [penWidth] pixels. A single-point stroke becomes a dot. The mask
/// is [size] pixels wide and [height] (default: [size]) pixels high.
Mask rasterizeStrokes(List<List<P2>> strokes, {double penWidth = 3, int size = kGridSize, int? height}) {
  final h = height ?? size;
  final m = Mask(size, h);
  final r = math.max(0.5, penWidth / 2);
  final r2 = r * r;
  void segment(P2 a, P2 b) {
    final x0 = (math.min(a.x, b.x) - r).floor(), x1 = (math.max(a.x, b.x) + r).ceil();
    final y0 = (math.min(a.y, b.y) - r).floor(), y1 = (math.max(a.y, b.y) + r).ceil();
    final dx = b.x - a.x, dy = b.y - a.y;
    final len2 = dx * dx + dy * dy;
    for (var y = math.max(0, y0); y <= math.min(h - 1, y1); y++) {
      for (var x = math.max(0, x0); x <= math.min(size - 1, x1); x++) {
        final px = x + 0.5, py = y + 0.5;
        var t = len2 > 0 ? ((px - a.x) * dx + (py - a.y) * dy) / len2 : 0.0;
        t = t.clamp(0.0, 1.0);
        final qx = a.x + t * dx - px, qy = a.y + t * dy - py;
        if (qx * qx + qy * qy <= r2) m.data[y * size + x] = 1;
      }
    }
  }

  for (final s in strokes) {
    if (s.isEmpty) continue;
    if (s.length == 1) {
      segment(s.first, s.first);
      continue;
    }
    for (var i = 1; i < s.length; i++) {
      segment(s[i - 1], s[i]);
    }
  }
  return m;
}

/// Exact Euclidean distance transform (Felzenszwalb & Huttenlocher): for each
/// pixel, the distance in pixels to the nearest ink pixel. An empty mask gives
/// +∞ everywhere.
Float64List distanceTransform(Mask mask) {
  final w = mask.width, h = mask.height;
  const big = 1e20;
  final f = Float64List(w * h);
  for (var i = 0; i < w * h; i++) {
    f[i] = mask.data[i] != 0 ? 0 : big;
  }
  final n = math.max(w, h);
  final d = Float64List(n), z = Float64List(n + 1), g = Float64List(n);
  final v = Int32List(n);
  void dt1(int len) {
    var k = 0;
    v[0] = 0;
    z[0] = -double.infinity;
    z[1] = double.infinity;
    for (var q = 1; q < len; q++) {
      var s = ((g[q] + q * q) - (g[v[k]] + v[k] * v[k])) / (2 * q - 2 * v[k]);
      while (s <= z[k]) {
        k--;
        s = ((g[q] + q * q) - (g[v[k]] + v[k] * v[k])) / (2 * q - 2 * v[k]);
      }
      k++;
      v[k] = q;
      z[k] = s;
      z[k + 1] = double.infinity;
    }
    k = 0;
    for (var q = 0; q < len; q++) {
      while (z[k + 1] < q) {
        k++;
      }
      d[q] = (q - v[k]) * (q - v[k]) + g[v[k]];
    }
  }

  for (var x = 0; x < w; x++) {
    for (var y = 0; y < h; y++) {
      g[y] = f[y * w + x];
    }
    dt1(h);
    for (var y = 0; y < h; y++) {
      f[y * w + x] = d[y];
    }
  }
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      g[x] = f[y * w + x];
    }
    dt1(w);
    for (var x = 0; x < w; x++) {
      f[y * w + x] = d[x];
    }
  }
  for (var i = 0; i < w * h; i++) {
    f[i] = f[i] >= big / 2 ? double.infinity : math.sqrt(f[i]);
  }
  return f;
}

/// Mean distance from the ink of [from] to the ink whose distance transform
/// is [toDt]. Empty [from] gives +∞.
double directedChamfer(Mask from, Float64List toDt) {
  var s = 0.0;
  var n = 0;
  for (var i = 0; i < from.data.length; i++) {
    if (from.data[i] != 0) {
      s += toDt[i];
      n++;
    }
  }
  return n == 0 ? double.infinity : s / n;
}

/// Symmetric chamfer distance: the mean of both directed distances.
double chamferDistance(Mask a, Mask b, {Float64List? dtA, Float64List? dtB}) {
  dtA ??= distanceTransform(a);
  dtB ??= distanceTransform(b);
  return (directedChamfer(a, dtB) + directedChamfer(b, dtA)) / 2;
}

/// Fraction of [from] ink pixels within [tol] pixels of the ink whose
/// distance transform is [toDt].
double fractionWithin(Mask from, Float64List toDt, double tol) {
  var hit = 0;
  var n = 0;
  for (var i = 0; i < from.data.length; i++) {
    if (from.data[i] != 0) {
      n++;
      if (toDt[i] <= tol) hit++;
    }
  }
  return n == 0 ? 0 : hit / n;
}

/// Intersection over union of two masks (0 when both are empty).
double iou(Mask a, Mask b) {
  var inter = 0, uni = 0;
  for (var i = 0; i < a.data.length; i++) {
    final x = a.data[i] != 0, y = b.data[i] != 0;
    if (x && y) inter++;
    if (x || y) uni++;
  }
  return uni == 0 ? 0 : inter / uni;
}

/// Dilates by a disc of [radius] pixels.
Mask dilate(Mask m, double radius, {Float64List? dt}) {
  dt ??= distanceTransform(m);
  final out = Mask(m.width, m.height);
  for (var i = 0; i < dt.length; i++) {
    if (dt[i] <= radius) out.data[i] = 1;
  }
  return out;
}

/// Zhang-Suen thinning to a one-pixel skeleton. Every part of [input] keeps
/// at least one pixel: the method itself erases a part that shrinks to a 2×2
/// block, and a dot lost that way (غ) made the letter impossible to write.
Mask zhangSuenThin(Mask input) {
  final m = input.copy();
  final w = m.width, h = m.height;
  int px(int x, int y) => (x < 0 || y < 0 || x >= w || y >= h) ? 0 : m.data[y * w + x];
  var changed = true;
  final toClear = <int>[];
  while (changed) {
    changed = false;
    for (var step = 0; step < 2; step++) {
      toClear.clear();
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          if (m.data[y * w + x] == 0) continue;
          final p2 = px(x, y - 1), p3 = px(x + 1, y - 1), p4 = px(x + 1, y), p5 = px(x + 1, y + 1);
          final p6 = px(x, y + 1), p7 = px(x - 1, y + 1), p8 = px(x - 1, y), p9 = px(x - 1, y - 1);
          final b = p2 + p3 + p4 + p5 + p6 + p7 + p8 + p9;
          if (b < 2 || b > 6) continue;
          final seq = [p2, p3, p4, p5, p6, p7, p8, p9, p2];
          var a = 0;
          for (var i = 0; i < 8; i++) {
            if (seq[i] == 0 && seq[i + 1] == 1) a++;
          }
          if (a != 1) continue;
          if (step == 0) {
            if (p2 * p4 * p6 != 0 || p4 * p6 * p8 != 0) continue;
          } else {
            if (p2 * p4 * p8 != 0 || p2 * p6 * p8 != 0) continue;
          }
          toClear.add(y * w + x);
        }
      }
      if (toClear.isNotEmpty) {
        changed = true;
        for (final i in toClear) {
          m.data[i] = 0;
        }
      }
    }
  }
  for (final part in connectedComponents(input)) {
    if (part.any((i) => m.data[i] != 0)) continue;
    var cx = 0.0, cy = 0.0;
    for (final i in part) {
      cx += i % w;
      cy += i ~/ w;
    }
    cx /= part.length;
    cy /= part.length;
    double far(int i) => math.pow(i % w - cx, 2) + math.pow(i ~/ w - cy, 2).toDouble();
    m.data[part.reduce((a, b) => far(b) < far(a) ? b : a)] = 1;
  }
  return m;
}

/// Connected components (8-connected, or 4-connected when [eight] is false);
/// returns the pixel indices of each component.
List<List<int>> connectedComponents(Mask m, {bool eight = true}) {
  final w = m.width, h = m.height;
  final seen = Uint8List(w * h);
  final out = <List<int>>[];
  for (var i = 0; i < w * h; i++) {
    if (m.data[i] == 0 || seen[i] != 0) continue;
    final comp = <int>[];
    final stack = [i];
    seen[i] = 1;
    while (stack.isNotEmpty) {
      final c = stack.removeLast();
      comp.add(c);
      final cx = c % w, cy = c ~/ w;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          if (!eight && dx != 0 && dy != 0) continue;
          final nx = cx + dx, ny = cy + dy;
          if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
          final j = ny * w + nx;
          if (m.data[j] != 0 && seen[j] == 0) {
            seen[j] = 1;
            stack.add(j);
          }
        }
      }
    }
    out.add(comp);
  }
  return out;
}

/// Counts "dots": components whose area is at most [maxFraction] of the
/// total ink and at most [maxPixels] pixels. Components are 4-connected so
/// dots that only touch diagonally stay apart.
int countDots(Mask m, {double maxFraction = 0.12, int maxPixels = 40}) {
  final comps = connectedComponents(m, eight: false);
  if (comps.length < 2) return 0;
  final total = comps.fold<int>(0, (s, c) => s + c.length);
  return comps.where((c) => c.length <= maxPixels && c.length <= total * maxFraction).length;
}

/// Traces a one-pixel skeleton into polylines (grid coordinates, pixel
/// centres). Walks from endpoints first, then from any remaining pixel
/// (closed loops). Useful for synthetic samples and demo strokes.
List<List<P2>> traceSkeleton(Mask skeleton) {
  final w = skeleton.width, h = skeleton.height;
  final left = skeleton.copy();
  List<int> neighbours(int i) {
    final x = i % w, y = i ~/ w;
    final out = <int>[];
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (dx == 0 && dy == 0) continue;
        final nx = x + dx, ny = y + dy;
        if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
        final j = ny * w + nx;
        if (left.data[j] != 0) out.add(j);
      }
    }
    // Prefer 4-neighbours so the walk follows the line.
    out.sort((a, b) {
      int manhattan(int j) => ((j % w) - x).abs() + ((j ~/ w) - y).abs();
      return manhattan(a).compareTo(manhattan(b));
    });
    return out;
  }

  P2 pt(int i) => P2(i % w + 0.5, i ~/ w + 0.5);
  final strokes = <List<P2>>[];
  void walk(int start) {
    final path = <P2>[pt(start)];
    left.data[start] = 0;
    var cur = start;
    while (true) {
      final ns = neighbours(cur);
      if (ns.isEmpty) break;
      cur = ns.first;
      left.data[cur] = 0;
      path.add(pt(cur));
    }
    strokes.add(path);
  }

  while (true) {
    int? start;
    for (var i = 0; i < w * h && start == null; i++) {
      if (left.data[i] != 0 && neighbours(i).length <= 1) start = i;
    }
    if (start == null) {
      for (var i = 0; i < w * h && start == null; i++) {
        if (left.data[i] != 0) start = i;
      }
    }
    if (start == null) break;
    walk(start);
  }
  return strokes;
}

/// Box-downsamples [hi] by an integer [factor]; a cell is ink when at least
/// [minFraction] of its sub-pixels are.
Mask downsample(Mask hi, int factor, {double minFraction = 0.25}) {
  final w = hi.width ~/ factor, h = hi.height ~/ factor;
  final out = Mask(w, h);
  final need = (factor * factor * minFraction).ceil();
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var c = 0;
      for (var dy = 0; dy < factor; dy++) {
        final row = (y * factor + dy) * hi.width + x * factor;
        for (var dx = 0; dx < factor; dx++) {
          c += hi.data[row + dx];
        }
      }
      if (c >= need) out.data[y * w + x] = 1;
    }
  }
  return out;
}
