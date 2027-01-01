/// Scatters the notes over the free paper of a page (`r2-scribbles` D6): at
/// their own angles and sizes, each in its own hand and ink
/// (`r3-scribble-flow` D5), clear of everything else, in the same places
/// for the same seed.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app/script_info.dart' show ScriptFontFamilies;
import '../notebook_ui/sketch.dart';
import '../notebook_ui/theme.dart';
import 'hints.dart';
import 'mulberry.dart';
import 'spec.dart';

/// A note at its place.
class PlacedNote {
  const PlacedNote._(this.note, this.place, this._look, this.seed);

  final ScribbleNote note;
  final Turned place;
  final _Look _look;
  final int seed;

  /// The size it is written in.
  double get size => _look.size;
}

/// Who wrote a note: a font, its size against Caveat's, and an ink.
typedef NoteHand = ({String font, double scale, Color ink});

const _hands = [
  (NotebookFonts.title, 1.0),
  (NotebookFonts.hand, 0.84),
  (ScriptFontFamilies.marckScript, 0.98),
  (ScriptFontFamilies.kleeOne, 0.86),
];
const _inks = [
  Color(0xFF2F4FA8), // blue
  Color(0xFF1F2E5A), // blue-black
  Color(0xFF2E7D32), // green
  Color(0xFF6A3FA0), // purple
  Color(0xFFB4501A), // burnt orange
  NotebookPalette.pencil,
];

final _dotted = RegExp('[\u1e00-\u1eff]');

/// The hand of the [index]th note on a page: neighbours never share one.
NoteHand noteHand(int seed, int index) {
  final r = Mulberry32.stream(seed, 'hands');
  final hands = r.shuffled(_hands), inks = r.shuffled(_inks);
  final (font, scale) = hands[index % hands.length];
  return (font: font, scale: scale, ink: inks[index % inks.length]);
}

/// A note measured: [struck] is the piece of its text to cross out.
class _Look {
  _Look(this.text, this.size, this.struck, this.ink);

  final TextPainter text;
  final double size;
  final (int, int)? struck;
  final Color ink;
}

/// Each side keeps its own direction.
String _own(String t) => '\u2068$t\u2069';

/// [n] in the size [px]; [broken]: the meaning on a line of its own; [wide]:
/// the longest line.
_Look _measure(ScribbleNote n, double size, NoteHand hand, {bool broken = false, double wide = double.infinity}) {
  final px = size * hand.scale;
  final pen = TextStyle(
    fontFamily: hand.font,
    fontFamilyFallback: NotebookFonts.fallback,
    fontWeight: hand.font == NotebookFonts.title ? FontWeight.w700 : FontWeight.w400,
    fontSize: px,
    height: hand.font == NotebookFonts.title ? 1.08 : 1.22,
    color: hand.ink,
  );
  final wrong = n.wrong == null ? '' : _own(n.wrong!);
  final meaning = n.meaning == null ? '' : '${broken ? '\n' : ' '}= ${n.meaning}';
  return _Look(
    TextPainter(
      text: TextSpan(
        style: pen,
        children: [
          if (wrong.isNotEmpty) TextSpan(text: '$wrong  ', style: TextStyle(color: hand.ink.withValues(alpha: 0.8))),
          TextSpan(text: '${_own(n.text)}$meaning'),
        ],
      ),
      textDirection: TextDirection.ltr,
      textWidthBasis: TextWidthBasis.longestLine,
    )..layout(maxWidth: wide),
    px,
    wrong.isEmpty ? null : (1, wrong.length - 1),
    hand.ink,
  );
}

/// Places [notes] on [area], written about [size] large, clear of [taken].
/// The [doodles] there may make way: those in `gone` must be left out. A note
/// without a place is left out too. [first]: how many notes the page has
/// already, so that the hands go on from there.
({List<PlacedNote> notes, Set<SpecPart> gone}) placeNotes(
  List<ScribbleNote> notes, {
  required Rect area,
  required double size,
  required int seed,
  List<Turned> taken = const [],
  List<SpecPart> doodles = const [],
  int first = 0,
}) {
  final placed = <PlacedNote>[], gone = <SpecPart>{};
  // The long ones need the largest places; what they are worth is their order.
  bool long(ScribbleNote n) => n.kind.index >= NoteKind.related.index;
  for (final (i, n) in [...notes.where(long), ...notes.where((n) => !long(n))].indexed) {
    var hand = noteHand(seed, first + i);
    // Letters with a dot below are only in this one.
    if (_dotted.hasMatch('${n.text}${n.meaning}')) hand = (font: ScriptFontFamilies.wenKai, scale: 0.86, ink: hand.ink);
    final r = Mulberry32.stream(seed, 'note.${n.kind.name}.${n.text}');
    final looks = [
      for (final f in [r.between(0.95, 1.22), 0.92, 0.8, if (long(n)) 0.68])
        for (final w in long(n) ? r.shuffled(const [0.42, 0.55, 0.7, 0.9]) : const [1.0, 0.0])
          long(n)
              ? _measure(n, size * f * 0.94, hand, broken: true, wide: area.width * w)
              : _measure(n, size * f, hand, broken: w == 0),
    ];
    PlacedNote? got;
    for (final asIs in const [true, false]) {
      final fixed = [
        ...taken,
        for (final p in placed) p.place,
        if (asIs) for (final d in doodles) if (!gone.contains(d)) d.place,
      ];
      for (final look in looks) {
        final p = _place(look, area, fixed, r, long: long(n));
        if (p == null) continue;
        got = PlacedNote._(n, p, look, r.nextInt32());
        break;
      }
      if (got != null || doodles.isEmpty) break;
    }
    if (got == null) continue;
    gone.addAll(doodles.where((d) => d.place.hits(got!.place)));
    placed.add(got);
  }
  return (notes: placed, gone: gone);
}

/// One of the airier free places, by chance.
Turned? _place(_Look look, Rect area, List<Turned> fixed, Mulberry32 r, {required bool long}) {
  final air = look.size * (long ? 0.52 : 0.3);
  final s = Size(look.text.width + 2 * air, look.text.height + 1.1 * air);
  if (s.width > area.width || s.height > area.height) return null;
  final most = long ? 5.0 : 13.0;
  final solid = [for (final f in fixed) (f, f.bounds)];
  Turned? best;
  var top = 0.0;
  const tries = 160;
  for (var i = 0; i < tries; i++) {
    // The page in strips, so that every part of it is tried.
    final y = (i % 20 + r.next()) / 20;
    final p = Turned(
      Offset(
        area.left + s.width / 2 + r.next() * (area.width - s.width),
        area.top + s.height / 2 + y * (area.height - s.height),
      ),
      s,
      r.between(-most, most) * math.pi / 180,
    );
    final b = p.bounds;
    if (b.left < area.left || b.right > area.right || b.top < area.top || b.bottom > area.bottom) continue;
    if (solid.any((f) => f.$2.overlaps(b) && p.hits(f.$1))) continue;
    var near = look.size * 1.6;
    for (final (_, o) in solid) {
      final dx = math.max(0.0, math.max(o.left - b.right, b.left - o.right)), dy = math.max(0.0, math.max(o.top - b.bottom, b.top - o.bottom));
      near = math.min(near, dx + dy);
    }
    final score = (near + look.size * 0.4) * r.between(0.35, 1);
    if (score > top) {
      top = score;
      best = p;
    }
  }
  return best;
}

/// One note, its place being [origin] on the canvas.
class NotePainter extends CustomPainter {
  const NotePainter(this.note, this.origin);

  final PlacedNote note;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    final p = note, t = p._look.text, u = p.size, hand = Hand(p.seed), faint = p._look.ink.withValues(alpha: 0.6);
    final at = p.place.center - origin;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(p.place.angle)
      ..translate(-t.width / 2, -t.height / 2);
    t.paint(canvas, Offset.zero);
    final r = Offset.zero & t.size;
    if (p._look.struck case (final a, final b)) {
      for (final q in t.getBoxesForSelection(TextSelection(baseOffset: a, extentOffset: b))) {
        final w = q.toRect().deflate(u * 0.04);
        canvas.drawPath(hand.strike(Rect.fromLTRB(w.left, w.top + w.height * 0.16, w.right, w.bottom + w.height * 0.16)), penPaint(NotebookPalette.redPen, width: math.max(1.5, u * 0.085)));
      }
    } else if (p.note.kind == NoteKind.gloss) {
      canvas.drawPath(_ring(r, u * 0.5, u * 0.34), penPaint(faint, width: 1.3));
    } else if (p.note.kind == NoteKind.word && p.seed % 3 == 0) {
      canvas.drawPath(hand.underline(r.translate(0, -u * 0.12), amp: 1.1), penPaint(faint, width: 1.2));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(NotePainter old) => !identical(old.note, note) || old.origin != origin;
}

/// Round a few lines of text in one stroke: flatter than a circle, which
/// would cut through their ends, and not quite closed.
Path _ring(Rect text, double dx, double dy) {
  final r = Rect.fromLTRB(text.left - dx, text.top - dy, text.right + dx, text.bottom + dy);
  final hand = Hand.of('gloss');
  final path = Path();
  const steps = 64;
  // As round as the corners of the text allow.
  var n = 3.5;
  while (n < 14 && math.pow(text.width / r.width, n) + math.pow(text.height / r.height, n) > 0.92) {
    n += 0.5;
  }
  final power = 2 / n;
  double bend(double v, double p) => v.sign * math.pow(v.abs(), p);
  for (var i = 0; i <= steps + 3; i++) {
    final a = -math.pi * 0.7 + 2 * math.pi * i / steps, grow = 1 + 0.012 * i / steps;
    final p = r.center + Offset(bend(math.cos(a), power) * r.width / 2 * grow, bend(math.sin(a), power) * r.height / 2 * grow) + hand.jo(0.35);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path;
}
