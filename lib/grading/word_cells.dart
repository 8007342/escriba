/// Words of square-cell scripts (Han, kana, Hangul): which strokes belong
/// to which character (pure Dart).
///
/// Every character of these words fills a square cell of its own, so a word
/// is graded one character at a time, with the same references, tolerances
/// and stroke order as the character's own card.
library;

import 'dart:math' as math;

import 'geometry/geometry.dart';
import 'input.dart';

/// The lesson frames of the [n] characters of a word written in [frame]:
/// one em square each, side by side around the frame's centre, with the
/// margins a single character's box has.
List<GradingFrame> cellFrames(GradingFrame frame, int n) {
  final u = frame.unit;
  final side = u / 0.8;
  final x0 = frame.box.centerX - n * u / 2;
  final top = frame.baselineY - 0.88 * u - (side - u) / 2;
  return [
    for (var i = 0; i < n; i++)
      GradingFrame(box: GRect.fromLTWH(x0 + (i + 0.5) * u - side / 2, top, side, side), baselineY: frame.baselineY, unit: u),
  ];
}

Bounds? _boundsOf(GradingStroke s) => Bounds.of([for (final p in s.points) P2(p.x, p.y)]);

/// The ways to share [strokes] out over [n] characters worth grading, the
/// likeliest first: each as the stroke indices per character.
///
/// * by position: every stroke in the cell its middle falls in, on the
///   cells as printed and on cells stretched to the ink's own width;
/// * by the widest gaps between strokes;
/// * by writing order, when [counts] (strokes each character needs) add up.
List<List<List<int>>> cellSplits(List<GradingStroke> strokes, GradingFrame frame, int n, {List<int?> counts = const []}) {
  final out = <List<List<int>>>[];
  final seen = <String>{};
  void add(List<List<int>> split) {
    if (seen.add(split.map((c) => c.join(',')).join('|'))) out.add(split);
  }

  final boxes = [for (final s in strokes) _boundsOf(s)];
  final used = [for (var i = 0; i < strokes.length; i++) if (boxes[i] != null) i];
  if (used.isEmpty) return out;
  if (n == 1) return [[used]];

  List<List<int>> byCell(double x0, double width) {
    final cells = List.generate(n, (_) => <int>[]);
    for (final i in used) {
      cells[((boxes[i]!.centerX - x0) / width).floor().clamp(0, n - 1)].add(i);
    }
    return cells;
  }

  final u = frame.unit;
  add(byCell(frame.box.centerX - n * u / 2, u));
  final lo = used.map((i) => boxes[i]!.minX).reduce(math.min), hi = used.map((i) => boxes[i]!.maxX).reduce(math.max);
  if (hi > lo) add(byCell(lo, (hi - lo) / n));

  // Widest gaps: strokes that overlap across x belong together.
  final byX = [...used]..sort((a, b) => boxes[a]!.minX.compareTo(boxes[b]!.minX));
  final gaps = <(double, int)>[];
  var reach = boxes[byX.first]!.maxX;
  for (var k = 1; k < byX.length; k++) {
    gaps.add((boxes[byX[k]]!.minX - reach, k));
    reach = math.max(reach, boxes[byX[k]]!.maxX);
  }
  if (gaps.length >= n - 1) {
    gaps.sort((a, b) => b.$1.compareTo(a.$1));
    final cuts = [for (final g in gaps.take(n - 1)) g.$2]..sort();
    add([
      for (var c = 0; c < n; c++)
        byX.sublist(c == 0 ? 0 : cuts[c - 1], c == n - 1 ? byX.length : cuts[c])..sort(),
    ]);
  }

  if (counts.length == n && counts.every((c) => c != null) && counts.fold(0, (a, c) => a + c!) == used.length) {
    var at = 0;
    add([
      for (final c in counts)
        () {
          final part = used.sublist(at, at + c!);
          at += c;
          return part;
        }(),
    ]);
  }
  return out;
}
