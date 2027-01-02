/// Hebrew vowel points under, over and beside a letter, told by their dots and
/// bars (openspec change `r4-hangul`, D5): the outline of a letter with its
/// points is nearly all letter, so אֵ passed for אֶ. Pure Dart.
library;

import 'dart:math' as math;

import 'geometry/geometry.dart';

const _patah = '\u05B7', _qamats = '\u05B8', _tsere = '\u05B5', _segol = '\u05B6', _hiriq = '\u05B4', _holam = '\u05B9';
const _qubuts = '\u05BB', _shva = '\u05B0', _hatafPatah = '\u05B2', _hatafSegol = '\u05B1', _hatafQamats = '\u05B3';
const _shin = '\u05C1', _sin = '\u05C2';
const _told = [_patah, _qamats, _tsere, _segol, _hiriq, _holam, _qubuts, _shva, _hatafPatah, _hatafSegol, _hatafQamats, _shin, _sin];

/// The glyph [strokes] clearly show instead of [asked], a letter with one point
/// (null: they may be the one asked, or no one could tell).
String? otherPoints(List<List<P2>> strokes, String asked) {
  if (asked.length != 2 || !_told.contains(asked[1])) return null;
  final seen = pointsIn(strokes, side: asked[1] == _shin || asked[1] == _sin);
  return seen == null || seen == asked[1] ? null : asked[0] + seen;
}

/// The strokes that are the letter itself, its points aside.
List<List<P2>> lettersIn(List<List<P2>> strokes) {
  double size(List<P2> s) => s.isEmpty ? 0 : math.max(Bounds.of(s)!.width, Bounds.of(s)!.height);
  final most = strokes.map(size).fold(0.0, math.max);
  return [for (final s in strokes) if (size(s) > _pointSize * most) s];
}

/// A point is smaller than this share of the letter's largest stroke.
const _pointSize = 0.55;

/// The point [strokes] have beside their letter, when it is clear. [side]: the
/// letter is ש, whose dot is told by its side.
String? pointsIn(List<List<P2>> strokes, {bool side = false}) {
  final lines = [for (final s in strokes) if (s.isNotEmpty) s], boxes = [for (final s in lines) Bounds.of(s)!];
  double size(Bounds b) => math.max(b.width, b.height);
  final most = boxes.map(size).fold(0.0, math.max);
  if (most <= 0) return null;
  final body = Bounds.of([for (final (i, s) in lines.indexed) if (size(boxes[i]) > _pointSize * most) ...s])!, h = math.max(body.height, 0.7 * body.width);
  final under = <int>[], over = <int>[];
  for (final (i, b) in boxes.indexed) {
    if (size(b) > _pointSize * most) continue;
    if (b.centerY > body.maxY - 0.02 * h) under.add(i);
    if (b.centerY < body.minY + 0.02 * h) over.add(i);
  }
  bool dot(int i) => size(boxes[i]) < 0.16 * h;
  if (over.isNotEmpty) {
    if (under.isNotEmpty || over.length > 1 || !dot(over.single)) return null;
    if (!side) return _holam;
    final x = (boxes[over.single].centerX - body.centerX) / math.max(body.width, 1e-9);
    return x > 0.12 ? _shin : (x < -0.12 ? _sin : null);
  }
  if (side || under.isEmpty) return null;
  under.sort((a, b) => boxes[a].centerX.compareTo(boxes[b].centerX));
  // A bar, with what hangs from its middle; dots are what is left.
  final bars = [for (final i in under) if (boxes[i].width >= 0.2 * h) i];
  final dots = [for (final i in under) if (!bars.contains(i) && dot(i)) i];
  if (bars.length > 1) return null;
  var hangs = false;
  if (bars.isNotEmpty) {
    final b = boxes[bars.single], top = resample(lines[bars.single], 24);
    hangs = b.height > 0.1 * h && top.any((p) => p.y > b.minY + 0.09 * h && (p.x - b.centerX).abs() < 0.3 * b.width);
    // (A bar that only slopes is unclear.)
    if (!hangs && b.height > 0.09 * h) return null;
    final stems = [
      for (final i in under)
        if (i != bars.single && boxes[i].minY < b.maxY + 0.07 * h && boxes[i].centerY > b.centerY && (boxes[i].centerX - b.centerX).abs() < 0.3 * b.width) i,
    ];
    if (stems.length > 1) return null;
    hangs = hangs || stems.isNotEmpty;
    dots.removeWhere(stems.contains);
    if (dots.length + stems.length + 1 != under.length) return null;
  } else if (dots.length != under.length) {
    return null;
  }
  P2 at(int i) => P2(boxes[i].centerX / h, boxes[i].centerY / h);
  bool stacked(int a, int b) => (at(a).y - at(b).y).abs() > 1.5 * (at(a).x - at(b).x).abs();
  bool level(int a, int b) => (at(a).x - at(b).x).abs() > 1.5 * (at(a).y - at(b).y).abs();
  if (bars.isNotEmpty) {
    if (dots.isEmpty) return hangs ? _qamats : _patah;
    return dots.length == 2 && stacked(dots[0], dots[1]) ? (hangs ? _hatafQamats : _hatafPatah) : null;
  }
  switch (dots.length) {
    case 1:
      return _hiriq;
    case 2:
      return stacked(dots[0], dots[1]) ? _shva : (level(dots[0], dots[1]) ? _tsere : null);
    case 3:
      final [a, b, c] = [for (final i in dots) at(i)];
      if (b.y > a.y + 0.04 && b.y > c.y + 0.04) return _segol;
      return b.y > a.y + 0.03 && c.y > b.y + 0.03 ? _qubuts : null;
    case 5:
      return _hatafSegol;
  }
  return null;
}
