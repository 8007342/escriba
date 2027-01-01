/// Where a drawing can be stood on, held or leaned against, measured from its
/// own lines (`r3-doodles` D5): nobody writes it down by hand.
library;

import 'dart:math' as math;

import 'library.dart';
import 'model.dart';

/// The outline of a drawing as seen from above, below and both sides, in
/// shares of its box.
class ArtShape {
  ArtShape._(this._top, this._bottom, this._left, this._right);

  factory ArtShape.of(ScribbleArt a, ScribbleLibrary library) {
    const n = cells;
    final top = List.filled(n, 1.0), bottom = List.filled(n, 0.0), left = List.filled(n, 1.0), right = List.filled(n, 0.0);
    final step = math.max(a.width, a.height) / 45;
    for (final l in library.layers(a.id)) {
      for (final m in l.path.computeMetrics()) {
        for (var at = 0.0; at <= m.length; at += step) {
          final p = m.getTangentForOffset(at)?.position;
          if (p == null) continue;
          final x = (p.dx / a.width).clamp(0.0, 1.0), y = (p.dy / a.height).clamp(0.0, 1.0);
          final i = math.min(n - 1, (x * n).floor()), j = math.min(n - 1, (y * n).floor());
          top[i] = math.min(top[i], y);
          bottom[i] = math.max(bottom[i], y);
          left[j] = math.min(left[j], x);
          right[j] = math.max(right[j], x);
        }
      }
    }
    return ArtShape._(top, bottom, left, right);
  }

  static const cells = 24;
  final List<double> _top, _bottom, _left, _right;

  /// The outermost within a cell to each side: a hand does not reach into a
  /// gap between two hairs.
  static double _near(List<double> of, double at, bool low) {
    final i = math.min(cells - 1, (at.clamp(0.0, 1.0) * cells).floor());
    var v = of[i];
    for (final k in [i - 1, i + 1]) {
      if (k >= 0 && k < cells) v = low ? math.min(v, of[k]) : math.max(v, of[k]);
    }
    return v;
  }

  double topAt(double x) => _near(_top, x, true);
  double bottomAt(double x) => _near(_bottom, x, false);
  double leftAt(double y) => _near(_left, y, true);
  double rightAt(double y) => _near(_right, y, false);

  /// How level its upper edge is from [x] to both sides: the greatest step.
  double stepsAt(double x, {int reach = 3}) {
    final i = math.min(cells - 1, (x.clamp(0.0, 1.0) * cells).floor());
    var lo = 1.0, hi = 0.0;
    for (var k = math.max(0, i - reach); k <= math.min(cells - 1, i + reach); k++) {
      lo = math.min(lo, _top[k]);
      hi = math.max(hi, _top[k]);
    }
    return hi - lo;
  }

  /// A place for somebody to sit: level, high, and not at the very edge.
  double get seat {
    var best = 0.5, value = double.infinity;
    for (var i = 3; i < cells - 3; i++) {
      final x = (i + 0.5) / cells, v = stepsAt(x) * 2 + _top[i] + (x - 0.5).abs() * 0.3;
      if (v < value) (best, value) = (x, v);
    }
    return best;
  }
}

/// The shapes of a library's drawings, measured when first asked for.
final _shapes = Expando<Map<String, ArtShape>>('shapes');
ArtShape shapeOf(ScribbleArt a, ScribbleLibrary library) => (_shapes[library] ??= {})[a.id] ??= ArtShape.of(a, library);
