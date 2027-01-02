/// An answer written in parts (`r4-page` D2): a box for each word, or the lines
/// of one box. Which text goes where, whose ink a stroke is, and all of it laid
/// end to end for whoever breaks the lines elsewhere.
library;

import 'dart:math' as math;

import '../ink/model.dart';

/// [answer] in [n] lines as even as they can be: between words, or where the
/// writing has none, between characters.
List<String> linesOf(String answer, int n) {
  final words = answer.split(' '), glue = words.length > 1 ? ' ' : '';
  final t = words.length > 1 ? words : [for (final c in answer.runes) String.fromCharCode(c)];
  n = math.min(n, t.length);
  if (n < 2) return [answer];
  int long(int a, int b) => t.sublist(a, b).join(glue).runes.length;
  // The longest line is as short as can be; the first one may be the longer.
  (int, List<int>) best(int from, int n) {
    if (n == 1) return (long(from, t.length), [t.length]);
    (int, List<int>)? out;
    for (var b = t.length - n + 1; b > from; b--) {
      final (rest, ends) = best(b, n - 1);
      final most = math.max(long(from, b), rest);
      if (out == null || most < out.$1) out = (most, [b, ...ends]);
    }
    return out!;
  }

  var from = 0;
  return [
    for (final b in best(0, n).$2) t.sublist(from, from = b).join(glue),
  ];
}

/// The ink of one line, in coordinates of its own [frame].
typedef LineInk = ({List<InkStroke> strokes, LessonFrame frame});

InkStroke moved(InkStroke s, double dx, double dy) => dx == 0 && dy == 0
    ? s
    : InkStroke(
        s.kind,
        samples: [for (final p in s.samples) p.copyWith(x: p.x + dx, y: p.y + dy)],
        cancelled: s.cancelled,
      );

({double l, double t, double r, double b})? _extent(Iterable<InkStroke> of) {
  ({double l, double t, double r, double b})? e;
  for (final s in of) {
    for (final p in s.samples) {
      e = e == null
          ? (l: p.x, t: p.y, r: p.x, b: p.y)
          : (l: math.min(e.l, p.x), t: math.min(e.t, p.y), r: math.max(e.r, p.x), b: math.max(e.b, p.y));
    }
  }
  return e;
}

/// The lines stand under each other, the frame of each touching the next. Ink
/// belongs to the line it was begun in, except what stands with the ink of a
/// neighbour: a dot or an accent written above the line's edge, or a stroke
/// that lies for the most part in the other line, near its letters.
List<LineInk> sortLines(List<LineInk> lines) {
  if (lines.length < 2) return lines;
  final tops = <double>[0];
  for (final l in lines) {
    tops.add(tops.last + l.frame.height);
  }
  // All in one place: from the left top corner of the first frame.
  final all = [
    for (final (i, l) in lines.indexed)
      for (final s in l.strokes) (line: i, own: s, at: moved(s, -l.frame.left, tops[i] - l.frame.top)),
  ];
  final to = [for (final s in all) s.line];
  for (final (k, s) in all.indexed) {
    final e = _extent([s.at]);
    if (e == null) continue;
    final f = lines[s.line].frame, top = tops[s.line], bottom = top + f.height, mid = (e.t + e.b) / 2;
    final small = e.b - e.t < f.height * 0.3 && e.r - e.l < f.height * 0.5;
    for (final other in [s.line - 1, s.line + 1]) {
      if (other < 0 || other >= lines.length) continue;
      final up = other < s.line, edge = up ? top : bottom;
      final over = up ? mid < edge : mid > edge;
      if (!over && !(small && (mid - edge).abs() < f.height * 0.28)) continue;
      double near(int line) {
        var d = double.infinity;
        for (final (j, o) in all.indexed) {
          if (j == k || o.line != line) continue;
          for (final p in o.at.samples) {
            // Beside each other counts for more than above each other.
            final dx = math.max(0.0, math.max(e.l - p.x, p.x - e.r)), dy = math.max(0.0, math.max(e.t - p.y, p.y - e.b));
            d = math.min(d, math.sqrt(dx * dx * 2 + dy * dy));
          }
        }
        return d;
      }

      final there = near(other), here = near(s.line);
      if (there.isFinite && there < here * (over ? 0.9 : 0.5)) to[k] = other;
    }
  }
  return [
    for (final (i, l) in lines.indexed)
      (
        frame: l.frame,
        strokes: [
          for (final (k, s) in all.indexed)
            if (to[k] == i) s.line == i ? s.own : moved(s.at, l.frame.left, l.frame.top - tops[i]),
        ],
      ),
  ];
}

/// The [lines] as one, each with its left top corner at the same height, one
/// after another in the order they are read.
LineInk endToEnd(List<LineInk> lines, {required bool rtl}) {
  if (lines.length == 1) return lines.single;
  final first = lines.first.frame, gap = first.unit * 0.42;
  final strokes = <InkStroke>[];
  var x = 0.0;
  for (final l in rtl ? lines.reversed : lines) {
    final e = _extent(l.strokes);
    if (e == null) continue;
    strokes.addAll([for (final s in l.strokes) moved(s, x - e.l, l.frame.baselineY == 0 ? 0 : first.baselineY - l.frame.baselineY)]);
    x += e.r - e.l + gap;
  }
  // In the order they were written: a right-to-left reader has the last line
  // on the left.
  if (rtl) strokes.sort((a, b) => a.downT.compareTo(b.downT));
  final pad = first.unit * 0.25, width = math.max(x - gap, first.unit) + 2 * pad;
  return (
    strokes: [for (final s in strokes) moved(s, pad, 0)],
    frame: LessonFrame(left: 0, top: first.top, width: width, height: first.height, baselineY: first.baselineY, unit: first.unit),
  );
}
