/// What stands over the words of a sentence (`r4-page` D3, D4): how a word
/// sounds in Latin letters, in pencil, and over that its meaning, in ballpoint
/// on a word marked with the highlighter.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app/script_info.dart' show ScriptFontFamilies;
import '../notebook_ui/sketch.dart';
import '../notebook_ui/theme.dart';
import 'face.dart';
import 'model.dart';
import 'scribble_config.dart';
import 'spec.dart';
import 'spoken_place.dart';

enum LabelKind { sound, meaning, answer }

/// A few words at their place.
@immutable
class PlacedLabel {
  const PlacedLabel(this.kind, this.text, this.place, this.size, this.ink, {this.marks = const [], this.word = '', this.family, this.of});

  final LabelKind kind;
  final String text;
  final Turned place;
  final double size;
  final Color ink;

  /// Of a word in the sentence's own script (null: written like the rest).
  final String? family;

  /// What it transliterates.
  final WordReading? of;

  PlacedLabel fainter(double by) =>
      by >= 1 ? this : PlacedLabel(kind, text, place, size, ink.withValues(alpha: ink.a * by), marks: marks, word: word, family: family, of: of);

  /// The word it belongs to, and the highlighter on it.
  final String word;
  final List<Turned> marks;
}

/// How large the labels of a page are, and how many stand over each other.
class LabelRoom {
  const LabelRoom(this.size, {required this.sounds});

  final double size;

  /// The language has something for the lower place.
  final bool sounds;

  static const _line = 1.18;
  double get tier => size * _line;
  double get above => sounds ? tier * 1.95 : tier;
}

/// The word [k] as a note, where there is no room over it.
typedef Meanings = ({List<PlacedLabel> low, List<PlacedLabel> more, List<KeyWord> without});

class Labels {
  Labels(this.spec, this.sentence, this.room, {required Rect area, List<Turned> taken = const []})
    : _area = area, // ignore: prefer_initializing_formals
      _places = SpokenPlaces.of(spec, sentence),
      _fixed = [
        ...taken,
        for (final r in spec.readings) r.grow(-r.size.height * 0.02),
        ?spec.buttons,
        ?spec.cue,
        for (final t in spec.texts) Turned(t.place.center, Size(t.place.size.width, t.size * 0.9), t.place.angle),
      ];

  final ScribbleSpec spec;
  final ScribbleSentence sentence;
  final LabelRoom room;
  final Rect _area;
  final SpokenPlaces? _places;
  final List<Turned> _fixed;

  /// The drawings: kept clear where that can be.
  late final List<Turned> _drawn = [for (final d in spec.drawings) d.place.grow(-2)];

  /// Letters of their own need their own hand.
  String? get _family => const {'ar', 'he', 'ja', 'ko'}.contains(sentence.lang) ? ScribbleFace.of(sentence.lang).body : null;

  /// Arabic letters reach higher over their line.
  double get _tall => sentence.lang == 'ar' ? 0.1 : 0;

  Color get _pen => spec.parts.any((p) => p is SpecSketch && p.kind == 'board')
      ? const Color(0xFFFFE9A8)
      : spec.ink == const Color(0xFF2F4FA8)
      ? const Color(0xFF2E7D32)
      : const Color(0xFF2F4FA8);
  Color get _pencil => spec.parts.any((p) => p is SpecSketch && p.kind == 'board') ? const Color(0xFFD8DDD4) : const Color(0xFF666C75);

  /// The ink between two characters, on the line where most of it is.
  List<Turned> _inkOf(int start, int end, {required bool title}) {
    final l = title ? _titleInk(start, end) : _places?.strokes(start.toDouble(), end.toDouble()) ?? const <Turned>[];
    return [...l]..sort((a, b) => b.size.width.compareTo(a.size.width));
  }

  List<Turned> _titleInk(int start, int end) {
    final title = sentence.title ?? '';
    final out = <Turned>[];
    var i = 0;
    for (final t in spec.texts.where((t) => t.title)) {
      final p = layoutText(t);
      double? a, b;
      for (var c = 0; c < t.text.length; c++) {
        if (t.text[c] == ' ') continue;
        while (i < title.length && title[i] != t.text[c]) {
          i++;
        }
        if (i >= start && i < end) {
          final q = p.getBoxesForSelection(TextSelection(baseOffset: c, extentOffset: c + 1)).firstOrNull;
          if (q != null) {
            a = math.min(a ?? q.left, q.left);
            b = math.max(b ?? q.right, q.right);
          }
        }
        i++;
      }
      if (a != null && b != null) {
        final mid = (a + b) / 2 - p.width / 2, n = t.place.angle;
        out.add(Turned(t.place.center + Offset(mid * math.cos(n), mid * math.sin(n)), Size(b - a, t.size * 1.12), n));
      }
      p.dispose();
    }
    return out;
  }

  static final _dotted = RegExp('[\u1e00-\u1effʿʾʼ]');

  static TextStyle style(String text, double size, Color ink) => TextStyle(
    fontFamily: _dotted.hasMatch(text) ? ScriptFontFamilies.wenKai : NotebookFonts.hand,
    fontFamilyFallback: NotebookFonts.fallback,
    fontSize: size,
    height: 1.1,
    color: ink,
  );

  /// A word of the sentence's own script, between isolates, is written in its
  /// own hand and a little larger.
  static TextSpan spanOf(String text, double size, Color ink, String? family) {
    final own = text.startsWith('\u2068') ? text.indexOf('\u2069') + 1 : 0;
    if (own == 0 || family == null) return TextSpan(text: text, style: style(text, size, ink));
    return TextSpan(
      children: [
        TextSpan(text: text.substring(0, own), style: TextStyle(fontFamily: family, fontFamilyFallback: NotebookFonts.fallback, fontSize: size * 1.28, height: 0.86, color: ink)),
        if (own < text.length) TextSpan(text: text.substring(own), style: style(text.substring(own), size, ink)),
      ],
    );
  }

  static TextPainter painterOf(PlacedLabel l) => TextPainter(
    text: spanOf(l.text, l.size, l.ink, l.family),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  /// [text] over [word], [up] above its letters, a little aside or smaller
  /// where something stands in the way; null where nothing helps.
  PlacedLabel? _over(LabelKind kind, String text, Turned word, double up, Color ink, {bool under = false, double? least, String of = '', List<Turned> marks = const [], String? family, WordReading? reads}) {
    for (final clear in const [true, false]) {
      for (final f in const [1.0, 0.9, 0.8]) {
        final size = room.size * f;
        if (f < 1 && size < (least ?? 10.5)) break;
        final w = (TextPainter(text: spanOf(text, size, ink, family), textDirection: TextDirection.ltr)..layout()).width + size * 0.3;
        final reach = math.max((w - word.size.width).abs() / 2, word.size.width * 0.3) + size * 0.6;
        for (final k in const [0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0]) {
          final x = k * reach, y = (under ? 1 : -1) * (word.size.height * 0.52 + up + (kind == LabelKind.answer ? 0 : _tall * word.size.height) + room.tier / 2), c = math.cos(word.angle), n = math.sin(word.angle);
          final p = Turned(word.center + Offset(x * c - y * n, x * n + y * c), Size(w, room.tier * 0.94), word.angle);
          final b = p.bounds;
          if (b.left < _area.left || b.right > _area.right || b.top < _area.top || b.bottom > _area.bottom) continue;
          if (_fixed.any(p.hits) || clear && _drawn.any(p.hits)) continue;
          _fixed.add(p);
          return PlacedLabel(kind, text, p, size, ink, word: of, marks: marks, family: family, of: reads);
        }
      }
    }
    return null;
  }

  /// The transliteration, word by word.
  List<PlacedLabel> sounds(List<WordReading> read) => [
    for (final w in read)
      if (_inkOf(w.start, w.end, title: w.inTitle).firstOrNull case final ink?) ?_over(LabelKind.sound, w.text, ink, 0, _pencil, least: 9, reads: w),
  ];

  /// The meanings of [keys]: the [few] words that matter most, then the rest.
  Meanings meanings(List<KeyWord> keys, {int few = 3}) {
    final chosen = {for (final w in sentence.words) w.text.toLowerCase()};
    final text = [for (final k in keys) if (!k.inTitle) k];
    final best = ([...text]..sort((a, b) => _worth(b, chosen).compareTo(_worth(a, chosen)))).take(few).toSet();
    final without = <KeyWord>[for (final k in keys) if (k.inTitle) k];
    List<PlacedLabel> put(Iterable<KeyWord> of) => [
      for (final k in of)
        ?() {
          final ink = _inkOf(k.start, k.end, title: false);
          final l = ink.isEmpty ? null : _over(LabelKind.meaning, k.meaning, ink.first, room.sounds ? room.tier * 0.95 : 0, _pen, of: k.text, marks: ink);
          if (l == null) without.add(k);
          return l;
        }(),
    ];
    final low = put([for (final k in text) if (best.contains(k)) k]);
    return (low: low, more: put([for (final k in text) if (!best.contains(k)) k]), without: without);
  }

  static double _worth(KeyWord k, Set<String> chosen) =>
      (chosen.contains(k.text.toLowerCase()) ? 8.0 : 0) + math.min(10.0, k.text.runes.length.toDouble());

  /// The right form over [box], or under it where that is taken: the first of
  /// [options] that is hardly wider, else the last. Ask for it first: other labels make way.
  PlacedLabel? answer(Turned box, List<String> options) {
    double wide(String t) => (TextPainter(text: spanOf(t, room.size, _pen, _family), textDirection: TextDirection.ltr)..layout()).width;
    final band = (spec.stacked ? spec.cells.first.place.size.height : box.size.height) * ScribbleConfig.readBand;
    // Right over the band that is read.
    final word = Turned(box.center, Size(box.size.width, (box.size.height / 2 + band) / 0.52), box.angle);
    for (final t in options) {
      if (t != options.last && wide(t) > box.size.width * 1.15) continue;
      if (_over(LabelKind.answer, t, word, 0, _pen, least: 9, family: _family) case final l?) return l;
    }
    for (final t in options) {
      if (t != options.last && wide(t) > box.size.width * 1.15) continue;
      if (_over(LabelKind.answer, t, word, 0, _pen, under: true, least: 9, family: _family) case final l?) return l;
    }
    return null;
  }
}

/// The labels of [labels] as they are written; [shown] says how far each one
/// has come.
class LabelPainter extends CustomPainter {
  LabelPainter(this.labels, {this.shown, super.repaint});

  final List<PlacedLabel> labels;
  final double Function(int i)? shown;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (i, l) in labels.indexed) {
      final v = shown?.call(i) ?? 1.0;
      if (v <= 0) continue;
      final p = Labels.painterOf(PlacedLabel(l.kind, l.text, l.place, l.size, l.ink.withValues(alpha: l.ink.a * v), family: l.family));
      canvas
        ..save()
        ..translate(l.place.center.dx, l.place.center.dy)
        ..rotate(l.place.angle);
      p.paint(canvas, Offset(-p.width / 2, -p.height / 2));
      if (l.kind == LabelKind.answer) {
        final r = Rect.fromCenter(center: Offset.zero, width: p.width, height: p.height);
        canvas.drawPath(Hand.of(l.text).underline(r.translate(0, -l.size * 0.05), amp: 0.8), penPaint(l.ink.withValues(alpha: 0.7 * v), width: 1.2));
      }
      canvas.restore();
      p.dispose();
    }
  }

  @override
  bool shouldRepaint(LabelPainter old) => !identical(old.labels, labels) || shown != null;
}

/// The highlighter on the words that have a meaning over them.
class LabelMarkPainter extends CustomPainter {
  LabelMarkPainter(this.labels, {required this.dark, this.shown, super.repaint});

  final List<PlacedLabel> labels;
  final bool dark;
  final double Function(int i)? shown;

  /// Another colour than the voice's.
  static const colour = Color(0xFFFFD09A);

  @override
  void paint(Canvas canvas, Size size) {
    for (final (i, l) in labels.indexed) {
      final v = shown?.call(i) ?? 1.0;
      if (v <= 0) continue;
      for (final (j, m) in l.marks.indexed) {
        canvas
          ..save()
          ..translate(m.center.dx, m.center.dy)
          ..rotate(m.angle);
        final r = Rect.fromCenter(center: Offset(0, m.size.height * 0.06), width: m.size.width, height: m.size.height * 0.8);
        // The marker is drawn from one end to the other.
        final from = Rect.fromLTRB(r.left - 12, r.top - 12, r.left - 12 + (r.width + 24) * v, r.bottom + 12);
        canvas
          ..clipRect(from)
          ..drawPath(
            Hand.of('${l.text}$j').swash(r),
            Paint()
              ..color = colour.withValues(alpha: dark ? 0.3 : 0.6)
              ..blendMode = dark ? BlendMode.srcOver : BlendMode.multiply,
          )
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(LabelMarkPainter old) => !identical(old.labels, labels) || shown != null;
}
