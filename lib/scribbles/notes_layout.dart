/// Scatters the notes over the free paper of a page (`r2-scribbles` D6): at
/// their own angles and sizes, clear of everything else, in the same places
/// for the same seed.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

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

/// A note measured: [struck] is the piece of its text to cross out.
class _Look {
  _Look(this.text, this.size, this.struck);

  final TextPainter text;
  final double size;
  final (int, int)? struck;
}

/// Each side keeps its own direction.
String _own(String t) => '\u2068$t\u2069';

/// [n] in the size [px]; [broken]: the meaning on a line of its own; [wide]:
/// the longest line.
_Look _measure(ScribbleNote n, double px, {bool broken = false, double wide = double.infinity}) {
  final pencil = TextStyle(
    fontFamily: NotebookFonts.title,
    fontFamilyFallback: NotebookFonts.fallback,
    fontWeight: FontWeight.w700,
    fontSize: px,
    height: 1.08,
    color: NotebookPalette.pencil,
  );
  final wrong = n.wrong == null ? '' : _own(n.wrong!);
  final meaning = n.meaning == null ? '' : '${broken ? '\n' : ' '}= ${n.meaning}';
  return _Look(
    TextPainter(
      text: TextSpan(
        style: pencil,
        children: [
          if (wrong.isNotEmpty) TextSpan(text: '$wrong  ', style: TextStyle(color: NotebookPalette.pencil.withValues(alpha: 0.85))),
          TextSpan(text: '${_own(n.text)}$meaning'),
        ],
      ),
      textDirection: TextDirection.ltr,
      textWidthBasis: TextWidthBasis.longestLine,
    )..layout(maxWidth: wide),
    px,
    wrong.isEmpty ? null : (1, wrong.length - 1),
  );
}

/// Places [notes] on [area], written about [size] large, clear of [taken].
/// The [doodles] there may make way: those in `gone` must be left out. A note
/// without a place is left out too.
({List<PlacedNote> notes, Set<SpecPart> gone}) placeNotes(
  List<ScribbleNote> notes, {
  required Rect area,
  required double size,
  required int seed,
  List<Turned> taken = const [],
  List<SpecPart> doodles = const [],
}) {
  final placed = <PlacedNote>[], gone = <SpecPart>{};
  // The long ones need the largest places; what they are worth is their order.
  bool long(ScribbleNote n) => n.kind.index >= NoteKind.related.index;
  for (final n in [...notes.where(long), ...notes.where((n) => !long(n))]) {
    final r = Mulberry32.stream(seed, 'note.${n.kind.name}.${n.text}');
    final looks = [
      for (final f in [r.between(0.95, 1.22), 0.92, 0.8])
        for (final w in long(n) ? r.shuffled(const [0.42, 0.55, 0.7, 0.9]) : const [1.0, 0.0])
          long(n)
              ? _measure(n, size * f * 0.94, broken: true, wide: area.width * w)
              : _measure(n, size * f, broken: w == 0),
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
  Turned? best;
  var top = 0.0;
  const tries = 260;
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
    if (fixed.any(p.hits)) continue;
    var near = look.size * 1.6;
    for (final f in fixed) {
      final o = f.bounds;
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

class NotesPainter extends CustomPainter {
  const NotesPainter(this.notes);

  final List<PlacedNote> notes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in notes) {
      final t = p._look.text, u = p.size, hand = Hand(p.seed);
      canvas
        ..save()
        ..translate(p.place.center.dx, p.place.center.dy)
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
        canvas.drawPath(_ring(Rect.fromLTRB(r.left - u * 0.5, r.top - u * 0.34, r.right + u * 0.5, r.bottom + u * 0.34)), penPaint(NotebookPalette.pencil.withValues(alpha: 0.6), width: 1.3));
      } else if (p.note.kind == NoteKind.word && p.seed % 3 == 0) {
        canvas.drawPath(hand.underline(r.translate(0, -u * 0.12), amp: 1.1), penPaint(NotebookPalette.pencil.withValues(alpha: 0.6), width: 1.2));
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(NotesPainter old) => !identical(old.notes, notes);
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
