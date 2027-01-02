/// Marks that stand apart from their letter in every script but Arabic
/// (`arabic_dots.dart`): the dots of i and ё, accents, Hebrew points, the dots
/// of Devanagari and the ticks of kana (`r4-marks` D7). Pure Dart.
library;

import 'dart:math' as math;

import 'geometry/geometry.dart';

const _marked =
    'ijàáâãäåèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝŸćčěğńňőřśšůűźżžĆČĚĞŃŇŐŘŚŠŮŰŹŻŽ'
    'ёйїўЁЙЇЎ'
    'άέήίόύώϊϋΐΰ';
final _signs = RegExp('[\u05B0-\u05C2\u05C7\uFB1D-\uFB4E\u0901-\u0903\u093C\u0949\u0958-\u095Fङ]');
const _ticked = 'がぎぐげござじずぜぞだぢづでどばびぶべぼガギグゲゴザジズゼゾダヂヅデドバビブベボヴ', _ringed = 'ぱぴぷぺぽパピプペポ';

/// Whether [glyph] is a letter with marks by themselves.
bool hasMarksApart(String glyph) => glyph.runes.length == 1 && _marked.contains(glyph) || _signs.hasMatch(glyph);

/// How many strokes at the end of a kana are its ticks or its ring.
int lastMarks(String glyph) =>
    glyph.runes.length != 1 ? 0 : (_ticked.contains(glyph) ? 2 : (_ringed.contains(glyph) ? 1 : 0));

/// Where a model has its letter and its marks (grid pixels). [last]: the marks
/// are so many strokes at the end. [lean]: see [leanOf].
typedef MarksApart = ({Bounds body, Bounds marks, double lean, int last});

/// The marks of an attempt: which strokes, where they are, where they belong,
/// and the letter size there.
typedef MarksWritten = ({Set<int> strokes, P2 at, P2 home, double em, bool own});

/// Which way a mark leans, from -1 (é) to 1 (è); near 0 it does not.
double leanOf(List<P2> mark) {
  if (mark.length < 2) return 0;
  final c = centroid(mark);
  var xx = 0.0, yy = 0.0, xy = 0.0;
  for (final p in mark) {
    final d = p - c;
    xx += d.x * d.x;
    yy += d.y * d.y;
    xy += d.x * d.y;
  }
  return xx * yy <= 1e-12 ? 0 : xy / math.sqrt(xx * yy);
}

double _size(Bounds b) => math.max(b.width, b.height);

/// The marks among [strokes] of a letter whose model is [model], of letter size
/// [em] and stroke width [pen] (null: they cannot be told).
MarksWritten? marksWritten(List<List<P2>> strokes, MarksApart model, double em, double pen) {
  if (strokes.length < 2) return null;
  final at = <int>{};
  Bounds body() => Bounds.of([for (final (i, s) in strokes.indexed) if (!at.contains(i)) ...s])!;
  double scale() => (_size(body()) / math.max(1e-6, _size(model.body))).clamp(0.5, 2.0);
  if (model.last > 0) {
    if (strokes.length <= model.last) return null;
    at.addAll([for (var i = strokes.length - model.last; i < strokes.length; i++) i]);
    if (at.any((i) => _size(Bounds.of(strokes[i])!) > 0.45 * em * scale())) return null;
  } else {
    var longest = 0;
    for (var i = 1; i < strokes.length; i++) {
      if (pathLength(strokes[i]) > pathLength(strokes[longest])) longest = i;
    }
    // A mark is small and nearer to the place of the marks than to any other
    // small part; the letter is what is left.
    final most = math.max(1.5 * _size(model.marks), 0.12 * em), k0 = _size(Bounds.of(strokes[longest])!) / math.max(1e-6, _size(model.body));
    final k = k0.clamp(0.5, 2.0), b = Bounds.of(strokes[longest])!;
    final home = P2(b.centerX + (model.marks.centerX - model.body.centerX) * k, b.centerY + (model.marks.centerY - model.body.centerY) * k);
    for (final (i, s) in strokes.indexed) {
      final c = Bounds.of(s)!;
      if (i != longest && _size(c) <= most * k && P2(c.centerX, c.centerY).distanceTo(home) < 0.6 * em * k) at.add(i);
    }
    if (at.isEmpty) return null;
  }
  final b = body(), k = scale(), m = Bounds.of([for (final i in at) ...strokes[i]])!;
  final home = P2(b.centerX + (model.marks.centerX - model.body.centerX) * k, b.centerY + (model.marks.centerY - model.body.centerY) * k);
  final c = P2(m.centerX, m.centerY), slack = 0.08 * em * k;
  // Over the letter it stays over it, and under it under it.
  final side = model.last > 0 ||
      !(model.marks.centerY < model.body.minY && c.y > b.minY + slack || model.marks.centerY > model.body.maxY && c.y < b.maxY - slack);
  // The two dots of שׁ and שׂ are told apart by their side alone.
  final half = model.marks.centerX - model.body.centerX;
  final across = half.abs() > 0.15 * em && (c.x - b.centerX) * half < 0;
  // And it is about as wide and as high as the model's (drawn with [pen]): a
  // dot is no accent.
  bool like(double written, double drawn) => (written / k - math.max(0, drawn - (model.last > 0 ? 0 : pen))).abs() <= 0.1 * em;
  final same = like(m.width, model.marks.width) && like(m.height, model.marks.height);
  final lean = leanOf([for (final i in at) ...resample(strokes[i], 16)]);
  final turned = _size(m) > 0.05 * em * k && model.lean.abs() > 0.5 && lean.abs() > 0.4 && lean * model.lean < 0;
  return (strokes: at, at: c, home: home, em: em * k, own: side && same && !across && !turned && c.distanceTo(home) <= 0.34 * em * k);
}
