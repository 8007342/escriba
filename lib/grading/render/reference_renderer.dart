import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../arabic_dots.dart';
import '../geometry/raster.dart';
import '../input.dart';
import '../reference_mask.dart';
import '../word_shape.dart';

/// Renders reference glyphs from a style font into the lesson frame's 64²
/// grid (PictureRecorder → toImage → toByteData → binary mask → skeleton)
/// and caches them per (glyph, style key, frame geometry).
///
/// This is the only grading code that needs `dart:ui`.
class ReferenceMaskRenderer {
  ReferenceMaskRenderer({this.alphaThreshold = 100, this.maxEntries = 256});

  /// Pixels with alpha above this (0..255) count as ink.
  final int alphaThreshold;
  final int maxEntries;

  final Map<String, Future<ReferenceMask>> _cache = {};

  int get cachedCount => _cache.length;

  /// The cache key: frame geometry is expressed relative to the grid so
  /// equivalent frames at different canvas sizes share an entry.
  static String cacheKey(String glyph, String styleKey, GradingFrame frame, {GRect? layoutBox}) {
    final m = GridMapping(frame);
    String r(double v) => v.toStringAsFixed(2);
    final layout = layoutBox == null ? '' : '|${r(m.gx(layoutBox.centerX))}';
    return '$glyph|$styleKey|${r(frame.unit * m.scale)}|${r(m.gy(frame.baselineY))}|'
        '${r(frame.box.width * m.scale)}x${r(frame.box.height * m.scale)}$layout';
  }

  /// One hand may be drawn in several fonts (Latin cursive by language).
  static String _fontKey(TextStyle style, String? styleKey) => [?styleKey, ?style.fontFamily].join('/');

  /// Returns the cached reference or renders it. [style] supplies the font
  /// family (and weight); its size is replaced by `frame.unit`.
  ///
  /// [layoutBox]: the text is centred in this box instead of `frame.box`
  /// (a window of a word: the grid covers [frame], the word sits where the
  /// whole word's frame puts it).
  Future<ReferenceMask> render(String glyph, TextStyle style, GradingFrame frame, {String? styleKey, GRect? layoutBox}) {
    final key = cacheKey(glyph, _fontKey(style, styleKey), frame, layoutBox: layoutBox);
    final hit = _cache.remove(key);
    if (hit != null) {
      _cache[key] = hit; // LRU: move to the end
      return hit;
    }
    if (_cache.length >= maxEntries) _cache.remove(_cache.keys.first);
    final f = _render(glyph, style, frame, styleKey ?? style.fontFamily ?? 'default', layoutBox);
    _cache[key] = f;
    return f;
  }

  final Map<String, Future<WordReference>> _words = {};

  /// The whole [word] at letter scale (`word_shape.dart`), cached: it does
  /// not depend on the frame.
  Future<WordReference> renderWord(String word, TextStyle style, {String? styleKey}) {
    final key = '${_fontKey(style, styleKey)}|$word';
    final hit = _words.remove(key);
    if (hit != null) return _words[key] = hit;
    if (_words.length >= 48) _words.remove(_words.keys.first);
    return _words[key] = renderWordReference(word, style, alphaThreshold: alphaThreshold);
  }

  void clear() {
    _cache.clear();
    _words.clear();
  }

  Future<ReferenceMask> _render(String glyph, TextStyle style, GradingFrame frame, String styleKey, GRect? layoutBox) async {
    final hi = await renderGlyphMask(glyph, style, frame,
        alphaThreshold: alphaThreshold, factor: kHiResFactor, layoutBox: layoutBox);
    return ReferenceMask.fromMask(glyph, styleKey, downsample(hi, kHiResFactor), hiRes: hi, em: frame.unit * GridMapping(frame).scale);
  }
}

/// Font size at which references are laid out (then scaled to the grid).
const double kCanonicalUnit = 160;

/// Renders [glyph] with [style] at `frame.unit`, baseline on
/// `frame.baselineY`, centred horizontally in `frame.box`, into a binary
/// mask of `kGridSize * factor` pixels a side.
Future<Mask> renderGlyphMask(
  String glyph,
  TextStyle style,
  GradingFrame frame, {
  int alphaThreshold = 100,
  int factor = 1,
  GRect? layoutBox,
}) async {
  // Lay the text out at one canonical size whatever the frame's size, so a
  // reference is the same mask in a 113 px desktop cell as in a 220 px
  // phone cell (text layout and hinting are not exactly scale-linear).
  final k = frame.unit > 0 ? kCanonicalUnit / frame.unit : 1.0;
  if ((k - 1).abs() > 1e-9) {
    GRect sc(GRect r) => GRect.fromLTWH(r.left * k, r.top * k, r.width * k, r.height * k);
    frame = GradingFrame(box: sc(frame.box), baselineY: frame.baselineY * k, unit: kCanonicalUnit);
    if (layoutBox != null) layoutBox = sc(layoutBox);
  }
  final m = GridMapping(frame, size: kGridSize * factor);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.scale(m.scale);
  canvas.translate(-m.originX, -m.originY);
  final painter = TextPainter(
    text: TextSpan(
      text: glyph,
      style: style.copyWith(fontSize: frame.unit, color: const Color(0xFF000000), height: 1.0),
    ),
    textDirection: _direction(glyph),
  )..layout();
  final baseline = painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  painter.paint(canvas, Offset((layoutBox ?? frame.box).centerX - painter.width / 2, frame.baselineY - baseline));
  painter.dispose();
  final picture = recorder.endRecording();
  final image = await picture.toImage(m.size, m.size);
  picture.dispose();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  final mask = Mask(m.size, m.size);
  if (bytes == null) return mask;
  for (var i = 0; i < m.size * m.size; i++) {
    if (bytes.getUint8(i * 4 + 3) > alphaThreshold) mask.data[i] = 1;
  }
  return mask;
}

/// Renders [word] at [kWordEm] pixels per em (dots recognised at
/// [kWordHiRes]× that) with room for ink around it.
Future<WordReference> renderWordReference(String word, TextStyle style, {int alphaThreshold = 100}) async {
  const f = kWordHiRes;
  final plain = style.copyWith(fontSize: kCanonicalUnit, color: const Color(0xFF000000), height: 1.0);
  // Each letter of an Arabic word in a colour of its own, which does not
  // change how they join: so it is known whose dots are whose, where one
  // letter stands on another (ريح) or its dots touch the one before (جزيرة).
  final runes = word.runes.toList(), tinted = isArabic(word) && runes.any((r) => kArabicDots.containsKey(String.fromCharCode(r)));
  final painter = TextPainter(
    text: !tinted
        ? TextSpan(text: word, style: plain)
        : TextSpan(style: plain, children: [
            for (final (i, r) in runes.indexed) TextSpan(text: String.fromCharCode(r), style: TextStyle(color: _tint(i))),
          ]),
    textDirection: _direction(word),
  )..layout();
  const k = kWordEm / kCanonicalUnit;
  final w = (painter.width * k + 1.2 * kWordEm).ceil();
  const above = 1.6 * kWordEm, below = 1.2 * kWordEm;
  final h = (above + below).ceil();
  final baseline = painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(k * f)
    ..translate((w / k - painter.width) / 2, above / k - baseline);
  painter.paint(canvas, Offset.zero);
  painter.dispose();
  final picture = recorder.endRecording();
  final image = await picture.toImage(math.max(1, w * f), h * f);
  picture.dispose();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  final mask = Mask(w * f, h * f), owner = tinted ? Uint8List(mask.data.length) : null;
  if (bytes != null) {
    for (var i = 0; i < mask.data.length; i++) {
      final a = bytes.getUint8(i * 4 + 3);
      if (a <= alphaThreshold) continue;
      mask.data[i] = 1;
      if (owner == null) continue;
      for (var c = 0; c < 3; c++) {
        if (bytes.getUint8(i * 4 + c) * 2 > a) owner[i] |= 1 << c;
      }
    }
  }
  return WordReference.fromMask(word, mask, centreX: w / 2, baselineY: above, owner: owner);
}

/// Seven colours, told apart by which of red, green and blue are in them.
Color _tint(int letter) {
  final c = letterTint(letter);
  return Color.fromARGB(255, c & 1 == 0 ? 0 : 255, c & 2 == 0 ? 0 : 255, c & 4 == 0 ? 0 : 255);
}

TextDirection _direction(String s) {
  for (final r in s.runes) {
    if ((r >= 0x0590 && r <= 0x08FF) || (r >= 0xFB1D && r <= 0xFEFC)) return TextDirection.rtl;
  }
  return TextDirection.ltr;
}
