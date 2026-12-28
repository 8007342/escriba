/// Words of scripts whose letters stand apart (Hebrew, printed Cyrillic and
/// Latin): which strokes belong to which letter (pure Dart).
///
/// Nobody spaces and sizes letters like the font, and a word compared as one
/// picture counts that against its shapes. Here the strokes are shared out
/// over the letters in reading order, so that each letter can then be judged
/// by itself, exactly as on its own card.
library;

import 'dart:math' as math;

import 'config.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'reference_mask.dart';
import 'stage0.dart';

/// Scripts (grading keys) whose letters are not joined in print.
const apartScripts = {'hebr', 'cyrl', 'latn', 'grek'};

final _mark = RegExp(r'\p{M}', unicode: true);

/// The letters of [word] with the marks written on them (vowel points,
/// accents), spaces left out.
List<String> lettersOf(String word) {
  final out = <String>[];
  for (final r in word.runes) {
    final c = String.fromCharCode(r);
    if (c.trim().isEmpty) continue;
    if (out.isNotEmpty && _mark.hasMatch(c)) {
      out.last += c;
    } else {
      out.add(c);
    }
  }
  return out;
}

/// [word] without its marks.
String withoutMarks(String word) => word.replaceAll(_mark, '');

/// The box a letter of [unit] is judged in: the one of its own card, around
/// [centreX] on the line at [baselineY].
GradingFrame letterFrame(double centreX, double baselineY, double unit) {
  final side = unit / 0.8;
  return GradingFrame(
    box: GRect.fromLTWH(centreX - side / 2, baselineY - 0.75 * side, side, side),
    baselineY: baselineY,
    unit: unit,
  );
}

/// Strokes shared out over the letters of a word.
class LetterSplit {
  const LetterSplit(this.groups, this.frames);

  /// Stroke indices of each letter, in the order they were written.
  final List<List<int>> groups;

  /// Each letter's box, all of the size and on the line the learner's own
  /// letters agree on: a small י must stay smaller than a ו.
  final List<GradingFrame> frames;
}

/// Most strokes one letter is written with.
const _maxStrokes = 7;

/// Shares [strokes] out over the letters whose references are [targets]
/// (rendered in a [letterFrame]), or null when there are fewer strokes than
/// letters or no way to do it. [unit] and [baselineY] are a first guess.
LetterSplit? splitLetters(
  List<GradingStroke> strokes,
  List<ReferenceMask> targets, {
  required double unit,
  required double baselineY,
  required bool rtl,
  required Stage0Thresholds thresholds,
}) {
  final n = targets.length;
  final boxes = [for (final s in strokes) Bounds.of([for (final p in s.points) P2(p.x, p.y)])];
  final order = [for (var i = 0; i < strokes.length; i++) if (boxes[i] != null) i]
    ..sort((a, b) => boxes[a]!.centerX.compareTo(boxes[b]!.centerX) * (rtl ? -1 : 1));
  final m = order.length;
  if (n == 0 || m < n || m > n * _maxStrokes || targets.any((t) => t.isEmpty)) return null;

  Bounds around(int from, int to) {
    var b = boxes[order[from]]!;
    for (var k = from + 1; k < to; k++) {
      final c = boxes[order[k]]!;
      b = Bounds(math.min(b.minX, c.minX), math.min(b.minY, c.minY), math.max(b.maxX, c.maxX), math.max(b.maxY, c.maxY));
    }
    return b;
  }

  final verifier = Stage0Verifier(GradingConfig(stage0: thresholds));
  final quick = thresholds.copyWith(slants: const []);
  final grids = <int, List<List<P2>>>{};
  final letters = <(String, int), double>{};

  /// How well the strokes from..to read as letter [i]: its shape, less for a
  /// size that is far off the word's.
  double fit(int i, int from, int to) => letters.putIfAbsent((targets[i].glyph, from * 1000 + to), () {
    final b = around(from, to);
    final ref = targets[i].skeletonBounds!;
    final px = kGridSize / (unit / 0.8);
    final wide = math.max(b.width, b.height) * px, want = math.max(ref.width, ref.height);
    final off = math.log(math.max(1, wide) / math.max(1, want)).abs();
    if (off > 1.1) return -1;
    final grid = grids.putIfAbsent(from * 1000 + to, () {
      final map = GridMapping(letterFrame(b.centerX, baselineY, unit));
      return [for (final s in map.strokes([for (var k = from; k < to; k++) strokes[order[k]]])) if (s.isNotEmpty) s];
    });
    if (grid.isEmpty) return -1;
    return verifier.compare(grid, targets[i], quick).match - 0.35 * math.max(0, off - 0.2);
  });

  // best[i][j]: the first i letters written with the first j strokes.
  final best = List.generate(n + 1, (_) => List.filled(m + 1, double.negativeInfinity));
  final from = List.generate(n + 1, (_) => List.filled(m + 1, 0));
  best[0][0] = 0;
  for (var i = 1; i <= n; i++) {
    for (var j = i; j <= m - (n - i); j++) {
      for (var k = math.max(i - 1, j - _maxStrokes); k < j; k++) {
        if (best[i - 1][k] == double.negativeInfinity) continue;
        final v = best[i - 1][k] + fit(i - 1, k, j);
        if (v > best[i][j]) {
          best[i][j] = v;
          from[i][j] = k;
        }
      }
    }
  }
  if (best[n][m] == double.negativeInfinity) return null;
  final cuts = List.filled(n + 1, m);
  for (var i = n; i > 0; i--) {
    cuts[i - 1] = from[i][cuts[i]];
  }

  // The size and line most letters agree on.
  final sizes = <double>[], lines = <double>[];
  for (var i = 0; i < n; i++) {
    final b = around(cuts[i], cuts[i + 1]), r = targets[i].skeletonBounds!;
    sizes.add(math.max(b.width, b.height) / math.max(1, math.max(r.width, r.height) - 1) * kGridSize * 0.8);
  }
  final size = _median(sizes).clamp(unit * 0.4, unit * 2.5);
  for (var i = 0; i < n; i++) {
    final b = around(cuts[i], cuts[i + 1]), r = targets[i].skeletonBounds!;
    // The line is 0.75 of the box below its top (letterFrame).
    lines.add(b.maxY - (r.maxY - 0.5 - 0.75 * kGridSize) / kGridSize * size / 0.8);
  }
  final line = _median(lines);
  return LetterSplit(
    [
      for (var i = 0; i < n; i++) [for (var k = cuts[i]; k < cuts[i + 1]; k++) order[k]]..sort(),
    ],
    [
      for (var i = 0; i < n; i++) letterFrame(around(cuts[i], cuts[i + 1]).centerX, line, size),
    ],
  );
}

double _median(List<double> v) {
  final l = [...v]..sort();
  final h = l.length ~/ 2;
  return l.length.isOdd ? l[h] : (l[h - 1] + l[h]) / 2;
}
