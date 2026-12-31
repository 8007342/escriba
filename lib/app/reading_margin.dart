/// Which ink is read (`nf-hint-breathing` D8).
library;

import 'dart:math' as math;

import '../ink/model.dart';

/// Ink this share of the box's height outside the box is still read.
const readingMargin = 0.1;

/// The strokes of [strokes] that belong to the answer in [frame]: those with
/// at least half of their length in the box and its margin. Never empty when
/// [strokes] is not, since the callers grade what comes back: when all of the
/// ink is outside, all of it is read, and the grader says where to write.
List<InkStroke> readInk(List<InkStroke> strokes, LessonFrame frame) {
  final by = frame.height * readingMargin;
  if (by <= 0) return strokes;
  final (l, t, r, b) = (frame.left - by, frame.top - by, frame.right + by, frame.bottom + by);
  bool within(InkStroke s) {
    final p = s.samples;
    if (p.isEmpty) return false;
    var length = 0.0, inside = 0.0;
    for (var i = 1; i < p.length; i++) {
      final d = math.sqrt(math.pow(p[i].x - p[i - 1].x, 2) + math.pow(p[i].y - p[i - 1].y, 2));
      length += d;
      inside += d * _shareInside(p[i - 1], p[i], l, t, r, b);
    }
    // A dot.
    if (length == 0) return p.first.x >= l && p.first.x <= r && p.first.y >= t && p.first.y <= b;
    return inside >= length / 2;
  }

  final kept = [for (final s in strokes) if (within(s)) s];
  return kept.isEmpty || kept.length == strokes.length ? strokes : kept;
}

/// The share of the segment from [a] to [b] inside a rectangle.
double _shareInside(InkSample a, InkSample b, double l, double t, double r, double bottom) {
  var from = 0.0, to = 1.0;
  final dx = b.x - a.x, dy = b.y - a.y;
  for (final (d, room) in [(-dx, a.x - l), (dx, r - a.x), (-dy, a.y - t), (dy, bottom - a.y)]) {
    if (d == 0) {
      if (room < 0) return 0;
    } else if (d < 0) {
      from = math.max(from, room / d);
    } else {
      to = math.min(to, room / d);
    }
  }
  return math.max(0, to - from);
}
