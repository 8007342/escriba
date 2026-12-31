/// The marks over and under Latin letters (é, ñ, ç ...): which letter is
/// which base with which mark, and whether a stroke is that mark. Pure Dart.
library;

import 'dart:math' as math;

import 'geometry/geometry.dart';

enum LatinMark { acute, grave, circumflex, diaeresis, tilde, macron, breve, caron, ring, cedilla, comma }

/// Base letters and the marked letters made from them, in the same order.
const _marked = <LatinMark, (String, String)>{
  LatinMark.acute: ('aeiouyc', 'áéíóúýć'),
  LatinMark.grave: ('aeiou', 'àèìòù'),
  LatinMark.circumflex: ('aeiou', 'âêîôû'),
  LatinMark.diaeresis: ('aeiouy', 'äëïöüÿ'),
  LatinMark.tilde: ('ano', 'ãñõ'),
  LatinMark.macron: ('aeiou', 'āēīōū'),
  LatinMark.breve: ('a', 'ă'),
  LatinMark.caron: ('csz', 'čšž'),
  LatinMark.ring: ('a', 'å'),
  LatinMark.cedilla: ('c', 'ç'),
  LatinMark.comma: ('st', 'șț'),
};

/// The base and the mark of [letter] (null: it has none of [LatinMark]).
({String base, LatinMark mark})? markedLetter(String letter) {
  if (letter.length != 1) return null;
  for (final MapEntry(key: mark, value: (bases, letters)) in _marked.entries) {
    final i = letters.indexOf(letter);
    if (i >= 0) return (base: bases[i], mark: mark);
  }
  return null;
}

bool _below(LatinMark m) => m == LatinMark.cedilla || m == LatinMark.comma;

/// A letter's ink split into its body and the mark over (or under) it.
typedef SplitInk = ({List<List<P2>> body, List<List<P2>> mark});

/// The strokes of [ink] (one, or two) that lie apart over the rest, or under it, when they
/// are small enough for a mark (null: nothing lies apart).
SplitInk? splitMark(List<List<P2>> ink, {bool below = false}) {
  if (ink.length < 2) return null;
  double middle(List<P2> s) => Bounds.of(s)!.centerY * (below ? -1 : 1);
  final order = [for (final s in ink) if (s.isNotEmpty) s]..sort((a, b) => middle(a).compareTo(middle(b)));
  SplitInk? best;
  for (var n = 1; n <= 2 && n < order.length; n++) {
    final mark = order.sublist(0, n), body = order.sublist(n);
    final m = Bounds.of(mark.expand((s) => s))!, b = Bounds.of(body.expand((s) => s))!;
    final size = math.max(b.width, b.height);
    // A mark may touch the letter and reach a little into it.
    final reach = 0.15 * size;
    final apart = below ? m.minY >= b.maxY - reach : m.maxY <= b.minY + reach;
    if (apart && math.max(m.width, m.height) <= 1.4 * size) best = (body: body, mark: mark);
  }
  return best;
}

/// Splits [ink] for a letter with [mark].
SplitInk? splitFor(List<List<P2>> ink, LatinMark mark) => splitMark(ink, below: _below(mark));

/// Whether the strokes [ink], written over or under a letter of size [size],
/// are [mark]. Generous where no other mark of the same letter could be
/// meant: ñ takes any short line lying down.
bool isMark(LatinMark mark, List<List<P2>> ink, double size) {
  final all = Bounds.of(ink.expand((s) => s));
  if (all == null || size <= 0) return false;
  final extent = math.max(all.width, all.height) / size;
  if (_below(mark)) return true;
  if (mark == LatinMark.diaeresis && ink.length == 2) {
    final a = Bounds.of(ink[0])!, b = Bounds.of(ink[1])!;
    final gap = (a.centerX - b.centerX).abs();
    return gap > (a.centerY - b.centerY).abs() && gap > 0.5 * math.max(a.width, b.width);
  }
  // A caron or a circumflex may be written as two lines.
  if (ink.length > 1 && mark != LatinMark.circumflex && mark != LatinMark.caron) return false;
  final line = [for (final s in [...ink]..sort((a, b) => Bounds.of(a)!.centerX.compareTo(Bounds.of(b)!.centerX))) ..._rightwards(s)];
  if (mark == LatinMark.ring) return line.first.distanceTo(line.last) < 0.4 * pathLength(line);
  // Shorter than this it is a dot. Of the template writers' accents 2% are,
  // and three in four of their dots on i.
  if (extent < 0.18) return false;
  final pts = _rightwards(resample(line, 17));
  final a = pts.first, chord = pts.last - a, length = chord.length;
  if (length <= 0) return false;
  // Degrees above the horizontal, and how far the line bends off its chord.
  final angle = -math.atan2(chord.y, chord.x) * 180 / math.pi;
  var up = 0.0, down = 0.0;
  for (final p in pts) {
    final d = p - a;
    final off = (chord.y * d.x - chord.x * d.y) / (length * length);
    up = math.max(up, off);
    down = math.max(down, -off);
  }
  // Their hats bend by half their width or more, the demo's by a third, their
  // accents by a quarter or less.
  final straight = math.max(up, down) < 0.3, hat = !straight && up > 2 * down, cup = !straight && down > 2 * up;
  return switch (mark) {
    LatinMark.acute => straight && (angle > 5 || angle < -80),
    LatinMark.grave => straight && (angle < -5 || angle > 80),
    LatinMark.circumflex => hat,
    LatinMark.caron || LatinMark.breve => cup,
    LatinMark.tilde || LatinMark.macron => angle.abs() < 45,
    // Two dots written as one dash.
    LatinMark.diaeresis => straight && angle.abs() < 15,
    _ => false,
  };
}

List<P2> _rightwards(List<P2> s) => s.last.x < s.first.x ? s.reversed.toList() : s;
