/// Where the voice is on the page: spoken text laid over the page's own lines
/// (`r2-scribbles` D1), and the highlighter that follows it.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueGetter, ValueListenable;
import 'package:flutter/widgets.dart';

import '../audio/spoken.dart';
import '../notebook_ui/sketch.dart';
import '../notebook_ui/theme.dart';
import 'face.dart';
import 'model.dart';
import 'mulberry.dart';
import 'spec.dart';

/// The text of [s] as it is read aloud.
String spokenText(ScribbleSentence s) => s.full.replaceAll('\n', ' ');

/// The words of [s] in [spokenText], without the marks around them; in
/// Japanese a word of [known], else characters with the kana behind them.
List<(int, int)> wordsIn(ScribbleSentence s, [Iterable<KeyWord> known = const []]) {
  final text = spokenText(s);
  if (s.lang != 'ja') {
    return [for (final m in RegExp(r"[\p{L}\p{M}\p{N}](?:[\p{L}\p{M}\p{N}'’\-]*[\p{L}\p{M}\p{N}])?", unicode: true).allMatches(text)) (m.start, m.end)];
  }
  final out = [for (final k in known) if (!k.inTitle) (k.start, k.end)];
  for (final m in RegExp(r'[一-龯々]+[ぁ-ん]*|[ァ-ヶー]+|[ぁ-ん]+|[A-Za-z0-9]+').allMatches(text)) {
    if (!out.any((w) => w.$1 < m.end && w.$2 > m.start)) out.add((m.start, m.end));
  }
  return out;
}

/// The boxes of the page with the words of [answer] in them. It may be another
/// one than the page was made for: then each box has as many words as before,
/// and the last one all the rest.
List<SpecCell> sharedOut(ScribbleSpec spec, String answer) {
  if (spec.cells.length < 2) return [(place: spec.box, text: answer)];
  if (spec.cells.map((c) => c.text).join(' ') == answer) return spec.cells;
  final words = answer.split(' '), out = <SpecCell>[];
  for (final (i, c) in spec.cells.indexed) {
    final n = i == spec.cells.length - 1 ? words.length : math.min(words.length, c.text.split(' ').length);
    if (n > 0) out.add((place: c.place, text: words.take(n).join(' ')));
    words.removeRange(0, n);
  }
  return out;
}

/// The characters of [spokenText] on a page.
class SpokenPlaces {
  SpokenPlaces._(this.text, this._lines, this._at, this._words);

  final String text;

  /// The lines of the page: where each lies, and how wide it is written.
  final List<Turned> _lines;

  /// For each character its line and its extent there from the line's centre
  /// (null: nothing of it is on the page).
  final List<(int, double, double, bool)?> _at;

  /// Start and end of the words in [text], or where the text has no spaces, of
  /// its phrases.
  final List<(int, int)> _words;

  /// Null when page and text do not agree.
  static SpokenPlaces? of(ScribbleSpec spec, ScribbleSentence s) {
    final text = spokenText(s);
    final gap = s.text.indexOf('{}'), end = gap + s.answer.length;
    final at = List<(int, double, double, bool)?>.filled(text.length, null);
    final lines = <Turned>[];
    final written = [for (final t in spec.texts) if (!t.title) t];
    var i = 0;
    void place(int from, int to, int line, double a, double b, bool rtl) {
      final step = (b - a) / math.max(1, to - from);
      for (var k = from; k < to; k++) {
        final n = rtl ? to - 1 - (k - from) - from : k - from;
        at[k] = (line, a + step * n, a + step * (n + 1), rtl);
      }
    }

    void passGap(bool rtl) {
      if (i != gap) return;
      // Each word of the answer where it is written.
      var from = gap;
      for (final c in sharedOut(spec, s.answer)) {
        final w = c.place.size.width / 2, to = math.min(end, from + c.text.length);
        lines.add(Turned(c.place.center, Size(c.place.size.width, c.place.size.height * 0.62), c.place.angle));
        place(from, to, lines.length - 1, -w, w, rtl);
        from = to < end && text[to] == ' ' ? to + 1 : to;
      }
      i = end;
    }

    for (final t in written) {
      final p = layoutText(t);
      final line = lines.length;
      lines.add(Turned(t.place.center, Size(p.width, t.size * 1.12), t.place.angle));
      for (var c = 0; c < t.text.length; c++) {
        final ch = t.text[c];
        if (_nothing.hasMatch(ch)) continue;
        passGap(t.rtl);
        // What a list or a conversation leaves out on the page.
        while (i < text.length && i != gap && text[i] != ch && _dropped.hasMatch(text[i])) {
          i++;
        }
        passGap(t.rtl);
        while (i < text.length && i != gap && text[i] != ch && _dropped.hasMatch(text[i])) {
          i++;
        }
        if (i >= text.length || text[i] != ch) return null;
        final b = p.getBoxesForSelection(TextSelection(baseOffset: c, extentOffset: c + 1));
        if (b.isNotEmpty) at[i] = (line, b.first.left - p.width / 2, b.first.right - p.width / 2, t.rtl);
        i++;
      }
      p.dispose();
    }
    while (i < gap && _dropped.hasMatch(text[i])) {
      i++;
    }
    passGap(written.lastOrNull?.rtl ?? false);
    if (text.substring(i).split('').any((c) => !_dropped.hasMatch(c))) return null;
    return SpokenPlaces._(text, lines, at, [for (final m in RegExp(r'\S+').allMatches(text)) (m.start, m.end)]);
  }

  static final _nothing = RegExp('[\\s\u200B-\u200F\u2060-\u2069]');
  static final _dropped = RegExp('[\\s\u200B-\u200F\u2060-\u2069,،、。"“”«»「」—]');

  /// The strokes over the characters from [from] to [to]; a part of one counts
  /// by its share.
  List<Turned> strokes(double from, double to) {
    final seen = <int, (double, double)>{};
    for (var k = math.max(0, from.floor()); k < math.min(at.length, to.ceil()); k++) {
      final c = at[k];
      if (c == null) continue;
      var (line, a, b, rtl) = c;
      final first = (from - k).clamp(0.0, 1.0), last = (to - k).clamp(0.0, 1.0);
      final w = b - a;
      (a, b) = rtl ? (b - w * last, b - w * first) : (a + w * first, a + w * last);
      final was = seen[line];
      seen[line] = was == null ? (a, b) : (math.min(was.$1, a), math.max(was.$2, b));
    }
    return [
      for (final e in seen.entries)
        if (e.value.$2 - e.value.$1 > 1)
          () {
            final l = _lines[e.key], mid = (e.value.$1 + e.value.$2) / 2, pad = l.size.height * 0.1;
            return Turned(
              l.center + Offset(mid * math.cos(l.angle), mid * math.sin(l.angle)),
              Size(e.value.$2 - e.value.$1 + 2 * pad, l.size.height),
              l.angle,
            );
          }(),
    ];
  }

  List<(int, double, double, bool)?> get at => _at;

  /// The range of [words] nearest to [p], within [reach] of its ink (null:
  /// none).
  (int, int)? wordAt(Offset p, Iterable<(int, int)> words, {double reach = 22}) {
    (int, int)? best;
    var least = reach;
    for (final w in words) {
      for (final t in strokes(w.$1.toDouble(), w.$2.toDouble())) {
        final d = p - t.center, c = math.cos(-t.angle), n = math.sin(-t.angle);
        final x = math.max(0.0, (d.dx * c - d.dy * n).abs() - t.size.width / 2), y = math.max(0.0, (d.dx * n + d.dy * c).abs() - t.size.height / 2);
        final away = math.sqrt(x * x + y * y);
        if (away < least) {
          least = away;
          best = w;
        }
      }
    }
    return best;
  }

  /// What to cover for a place that is only guessed: its word and a little of
  /// the next one, never past the last word.
  (double, double) around(SpokenRange r) {
    if (_words.isEmpty) return (0, 0);
    // No spaces: the phrase is too much, the place itself has to do.
    final word = _words.lastWhere((w) => w.$1 <= r.start, orElse: () => _words.first);
    final tight = word.$2 - word.$1 > 14;
    final a = tight ? math.min(r.start, word.$2 - 1) : word.$1;
    final b = tight ? (r.end.clamp(a + 1, word.$2)) : word.$2;
    final next = _words.where((w) => w.$1 >= word.$2).firstOrNull;
    final more = tight && b < word.$2
        ? math.min(2.0, (word.$2 - b).toDouble())
        : next == null
        ? 0.0
        : next.$1 - word.$2 + (next.$2 - next.$1) * 0.35;
    return (a.toDouble(), b + more);
  }
}

/// Whether the voice's word is underlined on the page of [seed], instead of
/// highlighted (`r3-scribble-flow` D9).
bool underlinesVoice(int seed) => Mulberry32.stream(seed, 'voice').chance(0.4);

/// The highlighter over what is being said, or the line under it. It draws nothing, and asks for no
/// frame, while nothing is said.
class SpokenMarker extends StatefulWidget {
  const SpokenMarker({super.key, required this.spoken, required this.spec, required this.sentence, this.from, this.underline = false, this.reduceMotion = false});

  final ValueListenable<SpokenRange?> spoken;
  final ScribbleSpec spec;
  final ScribbleSentence sentence;
  final bool underline, reduceMotion;

  /// Where in the text of the page what is said now begins: one word, or the
  /// part before or after the gap.
  final ValueGetter<int>? from;

  @override
  State<SpokenMarker> createState() => SpokenMarkerState();
}

class SpokenMarkerState extends State<SpokenMarker> with SingleTickerProviderStateMixin {
  late final AnimationController _glide = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1)
    ..addListener(() => setState(() {}));
  SpokenPlaces? _places;
  bool _looked = false;
  (double, double)? _from, _to;
  bool _soft = false;

  @override
  void initState() {
    super.initState();
    widget.spoken.addListener(_moved);
    _moved();
  }

  @override
  void didUpdateWidget(SpokenMarker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.spoken, widget.spoken)) {
      oldWidget.spoken.removeListener(_moved);
      widget.spoken.addListener(_moved);
    }
    if (identical(oldWidget.spec, widget.spec) && identical(oldWidget.sentence, widget.sentence)) return;
    _looked = false;
    _places = null;
    _to = _from = null;
  }

  @override
  void dispose() {
    widget.spoken.removeListener(_moved);
    _glide.dispose();
    super.dispose();
  }

  /// What is covered now (from and to in the text), and whether softly.
  @visibleForTesting
  ({double from, double to, bool soft})? get covered => switch (_now) {
    null => null,
    (final a, final b) => (from: a, to: b, soft: _soft),
  };

  (double, double)? get _now {
    final a = _from, b = _to;
    if (b == null) return null;
    if (a == null) return b;
    final t = Curves.easeOut.transform(_glide.value);
    return (a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t);
  }

  void _moved() {
    if (!mounted) return;
    var said = widget.spoken.value;
    final all = spokenText(widget.sentence), at = said == null || said.text == all ? 0 : widget.from?.call() ?? 0;
    if (said case final part? when at >= 0 && all.startsWith(part.text, at)) {
      said = SpokenRange(all, part.start + at, part.end + at, certain: part.certain);
    }
    final r = said;
    if (r == null || r.end <= r.start || r.text != all) {
      if (_to != null) {
        _glide.value = 1;
        setState(() => _to = _from = null);
      }
      return;
    }
    if (!_looked) {
      _looked = true;
      _places = SpokenPlaces.of(widget.spec, widget.sentence);
    }
    final places = _places;
    if (places == null) return;
    if (r.certain) {
      _glide.value = 1;
      setState(() {
        _soft = false;
        _from = null;
        _to = (r.start.toDouble(), r.end.toDouble());
      });
      return;
    }
    var (a, b) = places.around(r);
    final now = _now, last = _to;
    if (last != null && _soft) {
      // Never backwards: the voice does not go back either.
      a = math.max(a, last.$1);
      b = math.max(b, last.$2);
      if (last == (a, b)) return;
    }
    setState(() {
      _from = _soft ? now : null;
      _to = (a, b);
      _soft = true;
    });
    if (_from == null || widget.reduceMotion) {
      _from = null;
      _glide.value = 1;
    } else {
      _glide.forward(from: 0);
    }
  }

  /// The line's pen: another than the sentence's.
  Color get _pen => widget.spec.ink == _lines.first ? _lines.last : _lines.first;
  static const _lines = [Color(0xFF2F4FA8), Color(0xFFC2571A)];

  @override
  Widget build(BuildContext context) {
    final now = _now, places = _places;
    return IgnorePointer(
      child: now == null || places == null
          ? const SizedBox.expand()
          : CustomPaint(
              size: Size.infinite,
              painter: SpokenPainter(
                places.strokes(now.$1, now.$2),
                soft: _soft,
                line: widget.underline ? _pen : null,
                dark: widget.spec.parts.any((p) => p is SpecSketch && p.kind == 'board'),
                // Another colour than the word already marked there.
                colour: widget.spec.parts.any((p) => p is SpecSketch && p.kind == 'swash') ? NotebookPalette.blue : NotebookPalette.yellow,
              ),
            ),
    );
  }
}

class SpokenPainter extends CustomPainter {
  const SpokenPainter(this.strokes, {required this.soft, required this.dark, required this.colour, this.line});

  final List<Turned> strokes;
  final bool soft, dark;
  final Color colour;

  /// The ink of a ballpoint line under the words (null: the highlighter).
  final Color? line;

  /// Two passes of the pen under [r], not quite on each other. It is drawn
  /// from the left end on, so that a gliding line does not wobble.
  void _underline(Canvas canvas, Rect r, double turn) {
    final h = r.height, y = r.bottom - h * 0.1;
    Path pass(double dy, double lean) {
      final p = Path()..moveTo(r.left, y + dy);
      for (var x = 6.0; x < r.width; x += 6) {
        p.lineTo(r.left + x, y + dy + lean * x + math.sin(x / 19 + turn) * h * 0.018);
      }
      return p..lineTo(r.right, y + dy + lean * r.width);
    }

    final pen = penPaint(dark ? const Color(0xFFF7F5EC) : line!, width: math.max(1.6, h * 0.05));
    canvas.drawPath(pass(0, -0.006), pen);
    if (!soft) canvas.drawPath(pass(h * 0.085, 0.004), pen..strokeWidth *= 0.8);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colour.withValues(alpha: dark ? (soft ? 0.24 : 0.36) : (soft ? 0.45 : 0.8))
      ..blendMode = dark ? BlendMode.srcOver : BlendMode.multiply;
    for (final (i, s) in strokes.indexed) {
      final r = Rect.fromCenter(center: Offset.zero, width: s.size.width, height: s.size.height);
      canvas
        ..save()
        ..translate(s.center.dx, s.center.dy)
        ..rotate(s.angle);
      if (line != null) {
        _underline(canvas, r, i * 1.7);
        canvas.restore();
        continue;
      }
      soft
          // The edge that glides has no ragged end, or it would flicker.
          ? canvas.drawRRect(RRect.fromRectAndRadius(r.deflate(s.size.height * 0.06), Radius.circular(s.size.height * 0.3)), paint)
          : canvas.drawPath(Hand(i).swash(r), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(SpokenPainter old) => true;
}
