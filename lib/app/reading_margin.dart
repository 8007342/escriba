/// Which ink is read (`nf-hint-breathing` D8).
library;

import 'dart:math' as math;

import '../ink/model.dart';

/// Ink this share of the box's height outside the box is still read.
const readingMargin = 0.1;

/// A stroke outside the margin still belongs to the answer when it is this near
/// (in letter sizes) to ink that does: the first letter of a word begun beside
/// the box, a deep tail, a high accent (`r3-reading` D2).
const readingReach = 0.35;

/// But no further out than this, in box heights: beside the box, and above or
/// below it.
const readingFarBeside = 1.5, readingFarBelow = 0.6;

/// The strokes of [strokes] that belong to the answer in [frame]: those with
/// at least half of their length in the box and its margin, and the ones
/// outside that stand with them as letters and marks do. A finger beside a pen
/// is the hand, and never does. Never empty when [strokes] is not, since the
/// callers grade what comes back: when all of the ink is outside, all of it is
/// read, and the grader says where to write.
List<InkStroke> readInk(List<InkStroke> strokes, LessonFrame frame) {
  final by = frame.height * readingMargin;
  if (by <= 0) return strokes;
  bool within(InkStroke s, double beside, double below) {
    final (l, t, r, b) = (frame.left - beside, frame.top - below, frame.right + beside, frame.bottom + below);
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

  final kept = {for (final s in strokes) if (within(s, by, by)) s};
  if (kept.isEmpty || kept.length == strokes.length) return strokes;
  final pen = kept.any((s) => s.kind == InkPointerKind.pen);
  final left = [
    for (final s in strokes)
      if (!kept.contains(s) && !(pen && s.kind == InkPointerKind.touch) && within(s, frame.height * readingFarBeside, frame.height * readingFarBelow)) s,
  ];
  final reach = frame.unit * readingReach;
  // One letter brings the next.
  for (var grown = true; grown;) {
    grown = false;
    for (final s in [...left]) {
      if (!kept.any((k) => _near(s, k, reach))) continue;
      kept.add(s);
      left.remove(s);
      grown = true;
    }
  }
  return kept.length == strokes.length ? strokes : [for (final s in strokes) if (kept.contains(s)) s];
}

/// Whether [a] and [b] come within [reach] of each other.
bool _near(InkStroke a, InkStroke b, double reach) {
  bool from(List<InkSample> p, List<InkSample> q) {
    for (final s in p) {
      for (var i = 0; i < q.length; i++) {
        final u = q[i], v = q[math.min(i + 1, q.length - 1)];
        final dx = v.x - u.x, dy = v.y - u.y, d2 = dx * dx + dy * dy;
        final t = d2 == 0 ? 0.0 : (((s.x - u.x) * dx + (s.y - u.y) * dy) / d2).clamp(0.0, 1.0);
        final ex = u.x + t * dx - s.x, ey = u.y + t * dy - s.y;
        if (ex * ex + ey * ey <= reach * reach) return true;
      }
    }
    return false;
  }

  return from(a.samples, b.samples) || from(b.samples, a.samples);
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
