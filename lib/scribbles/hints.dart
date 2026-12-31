/// The pencil notes that help to read a scribble (`nf-scribbles` D10): words
/// with their meaning, and with lots of hints the reading, a related sentence
/// and what it all means.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../notebook_ui/sketch.dart';
import '../notebook_ui/theme.dart';
import 'model.dart';
import 'scribble_controller.dart' show ScribbleHints;

enum NoteKind { word, related, reading, gloss }

typedef ScribbleNote = ({NoteKind kind, String text});

/// The languages the sentences are explained in.
const _explains = ['en', 'es', 'fr'];

/// The language of the notes for a reader who understands [understood]: the
/// first that is not the sentence's own [lang], else English (null: the
/// sentence is English, and nothing else is understood).
String? noteLanguage(String lang, List<String> understood) {
  for (final l in understood) {
    final base = l.split('-').first;
    if (_explains.contains(base) && base != lang) return base;
  }
  return lang == 'en' ? null : 'en';
}

List<ScribbleNote> notesFor(ScribbleSentence s, ScribbleHints level, List<String> understood) {
  if (level == ScribbleHints.off) return const [];
  final lots = level == ScribbleHints.lots;
  final lang = noteLanguage(s.lang, understood);
  // Each side keeps its own direction.
  String own(String t) => '\u2068$t\u2069';
  String? meaning(Glossed g) => switch (g.meanings[lang]) {
    null || '' => null,
    final m => '${own(g.text)} = $m',
  };
  return [
    for (final w in (lots ? s.words : s.words.take(3)))
      if (meaning(w) case final t?) (kind: NoteKind.word, text: t),
    if (lots) ...[
      if (s.related case final r?) (kind: NoteKind.related, text: meaning(r) ?? own(r.text)),
      if (s.reading case final r? when r.isNotEmpty) (kind: NoteKind.reading, text: r),
      if (s.gloss[lang] case final g? when g.isNotEmpty) (kind: NoteKind.gloss, text: g.replaceAll(RegExp(r'\s*\n\s*'), ' ')),
    ],
  ];
}

typedef _Placed = ({TextPainter text, Offset at, bool ring});

/// The notes written on rules [m] apart, [width] wide.
class NotesSheet {
  NotesSheet._(this._placed, this.rules, this.notes, this.spacing);

  /// At most [most] rules. [each]: every note starts a rule of its own; else
  /// words stand side by side.
  factory NotesSheet(List<ScribbleNote> notes, {required double width, required RuleMetrics m, required int most, bool each = false}) {
    final l = m.lineSpacing;
    final placed = <_Placed>[];
    final shown = <ScribbleNote>[];
    var rule = 0;
    var x = 0.0;
    for (final n in notes) {
      final ring = n.kind == NoteKind.gloss;
      final inset = ring ? l * 0.45 : 0.0;
      TextPainter written(String text, int lines) => TextPainter(
        text: TextSpan(text: text, style: _style(n.kind, m)),
        textDirection: TextDirection.ltr,
        maxLines: lines,
        strutStyle: StrutStyle(fontFamily: NotebookFonts.title, fontSize: m.bodySize * 0.8, height: l / (m.bodySize * 0.8), forceStrutHeight: true),
      )..layout(maxWidth: math.max(1, width - 2 * inset - 6));
      if (n.kind == NoteKind.word && !each && x > 0) {
        final t = written(n.text, 1);
        if (!t.didExceedMaxLines && x + t.width <= width) {
          placed.add((text: t, at: Offset(x, rule * l), ring: false));
          shown.add(n);
          x += t.width + l * 0.9;
          continue;
        }
        t.dispose();
      }
      if (x > 0) {
        rule++;
        x = 0;
      }
      // What it all means is worth more than the rest: it keeps two rules.
      final int last = notes.last.kind == NoteKind.gloss && !ring ? most - math.min<int>(2, most ~/ 2) : most;
      final int room = math.min<int>(last - rule, switch (n.kind) {
        NoteKind.word => 1,
        NoteKind.gloss => 5,
        _ => 2,
      });
      if (room < 1) continue;
      var text = n.text;
      var t = written(text, room);
      while (t.didExceedMaxLines) {
        final cut = text.replaceFirst(RegExp(r'[\s,;:.]*(\s\S+|\S{3})$'), '');
        if (cut.isEmpty || cut == text) break;
        text = cut;
        t.dispose();
        t = written('$text…', room);
      }
      placed.add((text: t, at: Offset(inset, rule * l), ring: ring));
      shown.add(n);
      if (n.kind == NoteKind.word) {
        x = t.width + l * 0.9;
        if (!each) continue;
      }
      rule += math.max(1, (t.height / l).round());
      x = 0;
    }
    return NotesSheet._(placed, rule + (x > 0 ? 1 : 0), shown, l);
  }

  static TextStyle _style(NoteKind kind, RuleMetrics m) => kind == NoteKind.reading
      ? HandStyles.small(m)
      : TextStyle(
          fontFamily: NotebookFonts.title,
          fontFamilyFallback: NotebookFonts.fallback,
          fontWeight: FontWeight.w700,
          fontSize: m.bodySize * 0.8,
          color: NotebookPalette.pencil,
        );

  final List<_Placed> _placed;

  /// How many rules they take.
  final int rules;

  /// Those written, in order.
  final List<ScribbleNote> notes;
  final double spacing;

  /// For who listens to the page.
  String get spoken => notes.map((n) => n.text).join('. ');

  void paint(Canvas canvas) {
    for (final p in _placed) {
      // Down onto its rule.
      final at = p.at + Offset(0, spacing * 0.86 - p.text.computeDistanceToActualBaseline(TextBaseline.alphabetic));
      final r = at & p.text.size;
      canvas
        ..save()
        ..translate(r.center.dx, r.center.dy)
        // A long line turned as far would leave its rule.
        ..rotate(-math.min(1.5 * math.pi / 180, spacing * 0.12 / math.max(1, r.width / 2)))
        ..translate(-r.center.dx, -r.center.dy);
      p.text.paint(canvas, at);
      if (p.ring) {
        canvas.drawPath(
          _ring(Rect.fromLTRB(r.left - spacing * 0.4, r.top + spacing * 0.06, r.right + spacing * 0.4, r.bottom + spacing * 0.06)),
          penPaint(NotebookPalette.pencil.withValues(alpha: 0.7), width: 1.3),
        );
      }
      canvas.restore();
    }
  }
}

/// Round a few lines of text in one stroke: flatter than a circle, which
/// would cut through their ends, and not quite closed.
Path _ring(Rect r) {
  final hand = Hand.of('gloss');
  final path = Path();
  const steps = 64;
  // Straight along the lines, round at the ends.
  final power = 2 / math.max(4.0, math.min(9.0, 2.2 * r.width / r.height));
  double bend(double v, double p) => v.sign * math.pow(v.abs(), p);
  for (var i = 0; i <= steps + 3; i++) {
    final a = -math.pi * 0.7 + 2 * math.pi * i / steps, grow = 1 + 0.012 * i / steps;
    final p = r.center + Offset(bend(math.cos(a), power) * r.width / 2 * grow, bend(math.sin(a), 0.62) * r.height / 2 * grow) + hand.jo(0.35);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path;
}

class NotesPainter extends CustomPainter {
  const NotesPainter(this.sheet);

  /// The picture reaches this far beyond the rules, for the ring and tails.
  static const around = 14.0;

  final NotesSheet sheet;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(around, around);
    sheet.paint(canvas);
  }

  @override
  bool shouldRepaint(NotesPainter old) => !identical(old.sheet, sheet);
}
