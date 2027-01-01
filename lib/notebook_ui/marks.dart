import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'gestures.dart';
import 'ruled.dart';
import 'sketch.dart';
import 'theme.dart';

/// A highlighter-marker swash behind [child] (multiply blend, so it tints
/// the paper and the ink shows through).
class Highlighter extends StatelessWidget {
  const Highlighter({super.key, required this.child, this.color = NotebookPalette.yellow, this.seed = 'hl'});

  final Widget child;
  final Color color;
  final String seed;

  @override
  Widget build(BuildContext context) {
    final s = stableSeed(seed);
    return CustomPaint(
      painter: SketchPainter(
        build: (size) => Hand(s).swash(Offset.zero & size),
        color: color.withValues(alpha: 0.7),
        fill: true,
        blendMode: BlendMode.multiply,
        repaintKey: s,
      ),
      child: child,
    );
  }
}

/// A wavy hand-drawn underline under [child].
class HandUnderline extends StatelessWidget {
  const HandUnderline({
    super.key,
    required this.child,
    this.color = NotebookPalette.ink,
    this.seed = 'ul',
    this.arrow = false,
  });

  /// End the underline in an arrowhead (actions: "next →").
  final bool arrow;

  final Widget child;
  final Color color;
  final String seed;

  @override
  Widget build(BuildContext context) {
    final s = stableSeed(seed);
    return CustomPaint(
      foregroundPainter: SketchPainter(
        build: (size) {
          final h = Hand(s);
          final p = h.underline(Offset.zero & size);
          if (arrow) {
            final tip = Offset(size.width + 6, size.height + 2);
            h.line(p, tip, tip + Offset(-8 + h.j(1), -5 + h.j(1)), wobble: 0.4, overshoot: 0.5);
            h.line(p, tip, tip + Offset(-8 + h.j(1), 5 + h.j(1)), wobble: 0.4, overshoot: 0.5);
          }
          return p;
        },
        color: color.withValues(alpha: 0.8),
        width: 1.6,
        repaintKey: s,
      ),
      child: child,
    );
  }
}

/// A short note written in the red-margin column (pencil or red pen),
/// slightly rotated, like a note to self.
class MarginNote extends StatelessWidget {
  const MarginNote(this.text, {super.key, this.color = NotebookPalette.redPen, this.angle = -0.06});

  /// [text] broken at the space that leaves the shortest lines.
  static String inTwo(String text) {
    var best = text, longest = text.length;
    for (var i = text.indexOf(' '); i > 0; i = text.indexOf(' ', i + 1)) {
      final most = math.max(i, text.length - i - 1);
      if (most < longest) {
        longest = most;
        best = text.replaceRange(i, i + 1, '\n');
      }
    }
    return best;
  }

  final String text;
  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final style = HandStyles.small(m, color: color).copyWith(height: 1.05);
    return OnRules(
      child: Align(
        alignment: Alignment.centerRight,
        child: Transform.rotate(
          angle: angle,
          alignment: Alignment.centerRight,
          // On two lines when it has words for them; what is too long ("Hiragana")
          // is written smaller, never broken or cut off.
          // One rule high, off the note on the next line.
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: m.lineSpacing, maxWidth: math.max(24, m.marginX - 2 - m.outer)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(inTwo(text), softWrap: false, textAlign: TextAlign.right, style: style),
            ),
          ),
        ),
      ),
    );
  }
}

/// A choice you pick by drawing a circle around it (or tapping it). The
/// selected choice is circled by hand, with an animated stroke.
class Circled extends StatefulWidget {
  const Circled({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.child,
    this.seed = 'circle',
    this.color = NotebookPalette.ink,
    this.semanticLabel,
    this.touchHeight,
  });

  /// Height of the touch area, when taller than what is written.
  final double? touchHeight;

  final bool selected;
  final VoidCallback? onSelected;
  final Widget child;
  final String seed;
  final Color color;
  final String? semanticLabel;

  @override
  State<Circled> createState() => _CircledState();
}

class _CircledState extends State<Circled> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: widget.selected ? 1 : 0,
  );

  @override
  void didUpdateWidget(Circled old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) {
      if (reduceMotion(context)) {
        _c.value = widget.selected ? 1 : 0;
      } else if (widget.selected) {
        _c.forward(from: 0);
      } else {
        _c.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = stableSeed(widget.seed);
    return Semantics(
      identifier: semanticsIdOf(widget.key),
      selected: widget.selected,
      button: true,
      label: widget.semanticLabel,
      onTap: widget.onSelected,
      child: MarkArea(
        onMark: (pts, size) {
          final k = classifyCircleMark(pts, Offset.zero & size);
          if (k != MarkKind.none) widget.onSelected?.call();
        },
        child: _touch(AnimatedBuilder(
          animation: _c,
          builder: (context, child) => CustomPaint(
            foregroundPainter: _c.value > 0
                ? SketchPainter(
                    build: (size) => Hand(s).loop(Offset.zero & size),
                    color: widget.color,
                    width: 1.8,
                    progress: _c.value,
                    repaintKey: s,
                  )
                : null,
            child: child,
          ),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2), child: widget.child),
        )),
      ),
    );
  }

  Widget _touch(Widget mark) => widget.touchHeight == null
      ? mark
      : ConstrainedBox(
          constraints: BoxConstraints(minWidth: 44, minHeight: widget.touchHeight!, maxHeight: widget.touchHeight!),
          child: Center(widthFactor: 1, child: mark),
        );
}

/// A handwritten action: a word with an arrow and an underline, e.g.
/// "check it →". Tapping (or drawing over it) runs [onPressed].
class ScribbleButton extends StatelessWidget {
  const ScribbleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = NotebookPalette.ink,
    this.arrow = true,
    this.size,
    this.small = false,
  });

  final String label;

  /// Written small, with the whole ruled line as its touch area.
  final bool small;
  final VoidCallback? onPressed;
  final Color color;
  final bool arrow;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final enabled = onPressed != null;
    final c = enabled ? color : NotebookPalette.pencil;
    final text = label;
    final fontSize = size ?? m.lineSpacing * (small ? 0.58 : 0.95);
    final Widget written = Padding(
      padding: EdgeInsets.only(right: arrow ? 12 : 0, bottom: 2),
      child: HandUnderline(
        arrow: arrow,
        seed: label,
        color: c,
        child: Text(text, style: HandStyles.title(m, color: c).copyWith(fontSize: fontSize)),
      ),
    );
    return Semantics(
      identifier: semanticsIdOf(key),
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: MarkArea(
        showInk: false,
        onMark: (pts, size) {
          if (enabled) onPressed!();
        },
        child: !small
            ? written
            : ConstrainedBox(
                constraints: BoxConstraints(minHeight: m.lineSpacing, minWidth: m.lineSpacing * 1.3),
                child: Center(widthFactor: 1, heightFactor: 1, child: written),
              ),
      ),
    );
  }
}

/// A page number written at the foot of the page: "— 12 —".
class PageFooter extends StatelessWidget {
  const PageFooter({super.key, required this.number, this.alignment = Alignment.bottomCenter});

  final int number;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return IgnorePointer(
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: EdgeInsets.only(bottom: m.lineSpacing * 0.15),
          child: Text('— $number —', style: HandStyles.small(m)),
        ),
      ),
    );
  }
}

/// Which page corner a [DogEar] folds.
enum DogEarCorner { bottomRight, bottomLeft }

/// A folded ("dog-eared") page corner. Tapping it turns to the next page
/// (bottom right) or back (bottom left).
class DogEar extends StatelessWidget {
  const DogEar({super.key, required this.corner, required this.onTap, this.size = 34, this.label});

  final DogEarCorner corner;
  final VoidCallback? onTap;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label ?? (corner == DogEarCorner.bottomRight ? 'next page' : 'previous page'),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox.square(
          dimension: size * 1.4,
          child: CustomPaint(painter: _DogEarPainter(corner, size)),
        ),
      ),
    );
  }
}

class _DogEarPainter extends CustomPainter {
  _DogEarPainter(this.corner, this.fold);

  final DogEarCorner corner;
  final double fold;

  @override
  void paint(Canvas canvas, Size size) {
    if (corner == DogEarCorner.bottomLeft) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final w = size.width, h = size.height;
    final a = Offset(w - fold, h);
    final b = Offset(w, h - fold);
    // The desk/cover showing where the corner folded away.
    final gone = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(w, h)
      ..lineTo(b.dx, b.dy)
      ..close();
    canvas.drawPath(gone, Paint()..color = NotebookPalette.cover);
    // Folded flap (the back of the page), with a soft shadow.
    final flap = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(w - fold * 0.92, h - fold * 0.92)
      ..close();
    canvas.drawShadow(flap, const Color(0xFF000000), 3, false);
    canvas.drawPath(
      flap,
      Paint()
        ..shader = const LinearGradient(colors: [Color(0xFFE9E4DA), Color(0xFFFFFDF8)])
            .createShader(Rect.fromPoints(a, b)),
    );
    canvas.drawPath(
      flap,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = const Color(0x33000000),
    );
  }

  @override
  bool shouldRepaint(_DogEarPainter old) => old.corner != corner || old.fold != fold;
}

/// Small doodled thumb (up or down) drawn in pen, toggled by tapping or
/// drawing on it. [value]: true = up chosen, false = down chosen, null = none.
class ThumbDoodle extends StatelessWidget {
  const ThumbDoodle({super.key, required this.up, required this.chosen, required this.onTap, this.size = 26});

  final bool up;
  final bool chosen;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = chosen ? (up ? const Color(0xFF2E7D32) : NotebookPalette.redPen) : NotebookPalette.pencil;
    return Semantics(
      button: true,
      selected: chosen,
      label: up ? 'thumbs up' : 'thumbs down',
      onTap: onTap,
      child: MarkArea(
        showInk: false,
        onMark: (_, _) => onTap?.call(),
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _ThumbPainter(up: up, color: color, chosen: chosen),
          ),
        ),
      ),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter({required this.up, required this.color, required this.chosen});

  final bool up;
  final Color color;
  final bool chosen;

  @override
  void paint(Canvas canvas, Size size) {
    if (!up) {
      canvas.translate(size.width, size.height);
      canvas.rotate(math.pi);
    }
    final w = size.width, h = size.height;
    final hand = Hand(up ? 11 : 12);
    final pen = penPaint(color, width: chosen ? 2 : 1.5);
    // Cuff.
    canvas.drawPath(hand.box(Rect.fromLTWH(w * 0.08, h * 0.45, w * 0.2, h * 0.47), wobble: 0.5), pen);
    // Fist and thumb.
    final p = Path()
      ..moveTo(w * 0.3, h * 0.5)
      ..quadraticBezierTo(w * 0.42, h * 0.42, w * 0.46, h * 0.2)
      ..quadraticBezierTo(w * 0.5, h * 0.04, w * 0.6, h * 0.1)
      ..quadraticBezierTo(w * 0.66, h * 0.2, w * 0.6, h * 0.4)
      ..lineTo(w * 0.86, h * 0.42)
      ..quadraticBezierTo(w * 0.96, h * 0.46, w * 0.88, h * 0.56)
      ..quadraticBezierTo(w * 0.94, h * 0.64, w * 0.84, h * 0.7)
      ..quadraticBezierTo(w * 0.9, h * 0.78, w * 0.8, h * 0.82)
      ..quadraticBezierTo(w * 0.84, h * 0.92, w * 0.72, h * 0.92)
      ..lineTo(w * 0.3, h * 0.9);
    if (chosen) {
      canvas.drawPath(
        Path.from(p)..close(),
        Paint()
          ..color = color.withValues(alpha: 0.18)
          ..blendMode = BlendMode.multiply,
      );
    }
    canvas.drawPath(p, pen);
  }

  @override
  bool shouldRepaint(_ThumbPainter old) => old.up != up || old.color != color || old.chosen != chosen;
}

/// Tally marks (𝍸 groups of five) for counts, drawn in pen.
class TallyMarks extends StatelessWidget {
  const TallyMarks({super.key, required this.count, this.color = NotebookPalette.ink, this.height});

  final int count;
  final Color color;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final h = height ?? m.lineSpacing * 0.62;
    final groups = (count / 5).ceil();
    final w = groups * h * 1.05 + 2;
    return Semantics(
      label: '$count',
      child: SizedBox(
        width: math.max(w, 2),
        height: h,
        child: CustomPaint(painter: _TallyPainter(count, color)),
      ),
    );
  }
}

class _TallyPainter extends CustomPainter {
  _TallyPainter(this.count, this.color);

  final int count;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final step = h * 0.17;
    final hand = Hand(count * 7 + 3);
    final pen = penPaint(color, width: 1.6);
    final p = Path();
    for (var i = 0; i < count; i++) {
      final g = i ~/ 5, k = i % 5;
      final x0 = g * h * 1.05 + 2;
      if (k < 4) {
        final x = x0 + k * step;
        hand.line(p, Offset(x, 1), Offset(x + hand.j(1), h - 1), wobble: 0.6, overshoot: 1);
      } else {
        hand.line(p, Offset(x0 - 2, h * 0.75), Offset(x0 + 4 * step, h * 0.2), wobble: 0.6, overshoot: 1);
      }
    }
    canvas.drawPath(p, pen);
  }

  @override
  bool shouldRepaint(_TallyPainter old) => old.count != count || old.color != color;
}

/// A hand-hatched horizontal bar (a bar chart drawn in a notebook): an
/// outline box and highlighter fill for [fraction] of [width].
class HandBar extends StatelessWidget {
  const HandBar({
    super.key,
    required this.fraction,
    required this.width,
    this.color = NotebookPalette.lime,
    this.seed = 'bar',
  });

  final double fraction;
  final double width;
  final Color color;
  final String seed;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return SizedBox(
      width: width,
      height: m.lineSpacing * 0.5,
      child: CustomPaint(painter: _BarPainter(fraction.clamp(0, 1), color, stableSeed(seed))),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.fraction, this.color, this.seed);

  final double fraction;
  final Color color;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(1);
    final hand = Hand(seed);
    if (fraction > 0) {
      final fill = Rect.fromLTWH(r.left, r.top, r.width * fraction, r.height);
      canvas.drawPath(
        hand.swash(fill),
        Paint()
          ..color = color.withValues(alpha: 0.8)
          ..blendMode = BlendMode.multiply,
      );
      // Hatching.
      final hatch = Path();
      for (var x = fill.left + 4; x < fill.right; x += 6) {
        hand.line(hatch, Offset(x, fill.bottom - 1), Offset(x + 4, fill.top + 1), wobble: 0.3, overshoot: 0.5);
      }
      canvas.drawPath(hatch, penPaint(NotebookPalette.ink.withValues(alpha: 0.35), width: 0.8));
    }
    canvas.drawPath(hand.box(r, wobble: 0.6), penPaint(NotebookPalette.ink.withValues(alpha: 0.8), width: 1.2));
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.fraction != fraction || old.color != color || old.seed != seed;
}

/// The teacher's mark on an attempt: a big ✓ (or a ✓ with a star for an
/// excellent attempt) or ✗, drawn with an animated stroke in the pen of its
/// [tone] (red mistake, amber maybe, green good, blue excellent).
class PenMark extends StatefulWidget {
  const PenMark({super.key, required this.correct, this.size = 40, this.untidy = false, FeedbackTone? tone, this.open = false})
    : tone = tone ?? (correct ? FeedbackTone.good : FeedbackTone.problem);

  final bool correct;

  /// Neither right nor wrong: a wavy tick.
  final bool untidy;

  /// Nothing to say of it, it is compared by eye: a pencil tilde.
  final bool open;
  final double size;
  final FeedbackTone tone;

  @override
  State<PenMark> createState() => _PenMarkState();
}

/// The original red-pen name; the colour now follows the tone.
typedef RedPenMark = PenMark;

class _PenMarkState extends State<PenMark> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = 1;
    } else if (_c.value == 0 && !_c.isAnimating) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final star = widget.correct && widget.tone == FeedbackTone.excellent;
    return Semantics(
      label: widget.open ? 'compare it' : widget.untidy ? 'almost' : widget.correct ? (star ? 'excellent' : 'correct') : 'not yet',
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: SketchPainter(
              build: (s) {
                final r = (Offset.zero & s).deflate(s.width * 0.12);
                if (widget.open) return Hand(24).tilde(r);
                if (widget.untidy) return _wavyTick(r);
                if (!widget.correct) return Hand(22).cross(r);
                final p = Hand(21).tick(r);
                if (star) {
                  final c = Offset(r.right - r.width * 0.05, r.top + r.height * 0.12);
                  p.addPath(handStar(Hand(23), c, r.width * 0.16), Offset.zero);
                }
                return p;
              },
              color: widget.open ? NotebookPalette.pencil : FeedbackInk.of(widget.tone),
              width: 3,
              progress: _c.value,
              repaintKey: (widget.correct, widget.untidy, widget.tone, widget.open),
            ),
          ),
        ),
      ),
    );
  }
}

/// A tick whose long stroke wavers.
Path _wavyTick(Rect r) {
  Offset at(double x, double y) => Offset(r.left + r.width * x, r.top + r.height * y);
  final p = Path()..moveTo(at(0.05, 0.55).dx, at(0.05, 0.55).dy);
  final foot = at(0.36, 0.92), top = at(1.02, 0.02);
  p.lineTo(foot.dx, foot.dy);
  final along = top - foot, side = Offset(-along.dy, along.dx) / along.distance * r.width * 0.075;
  const steps = 24;
  for (var i = 1; i <= steps; i++) {
    final t = i / steps;
    final q = foot + along * t + side * math.sin(t * 3 * 2 * math.pi);
    p.lineTo(q.dx, q.dy);
  }
  return p;
}

/// A small hand-drawn five-pointed star centred on [c].
Path handStar(Hand hand, Offset c, double radius) {
  final p = Path();
  final pts = [
    for (var i = 0; i < 5; i++)
      c + Offset(math.cos(-math.pi / 2 + i * 4 * math.pi / 5), math.sin(-math.pi / 2 + i * 4 * math.pi / 5)) * radius,
  ];
  for (var i = 0; i < 5; i++) {
    hand.line(p, pts[i], pts[(i + 1) % 5], wobble: 0.3, overshoot: 0.4);
  }
  return p;
}

/// A teacher's note in the pen of its [tone]:
/// * problem: red, circled by hand ("(a stroke runs the wrong way)");
/// * maybe: amber ink on a yellow highlighter swash;
/// * good: green, with a small tick after it;
/// * excellent: blue, with a small star after it.
///
/// [circled] circles a red note (the other tones have their own mark).
class PenNote extends StatelessWidget {
  const PenNote(this.text, {super.key, this.circled = false, this.tone = FeedbackTone.problem});

  final String text;
  final bool circled;
  final FeedbackTone tone;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final color = FeedbackInk.of(tone);
    final t = Text.rich(TextSpan(children: spansOf(text)), style: HandStyles.body(m, color: color));
    final s = stableSeed(text);
    switch (tone) {
      case FeedbackTone.problem:
        if (!circled) return t;
        return CustomPaint(
          foregroundPainter: SketchPainter(
            build: (size) => Hand(s).loop(Offset.zero & size, sweep: 2.1 * math.pi),
            color: color.withValues(alpha: 0.85),
            width: 1.5,
            repaintKey: s,
          ),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: t),
        );
      case FeedbackTone.maybe:
        return Highlighter(
          color: FeedbackInk.highlightOf(tone)!,
          seed: text,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: t),
        );
      case FeedbackTone.good:
      case FeedbackTone.excellent:
        final d = m.bodySize * 0.75;
        final excellent = tone == FeedbackTone.excellent;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            t,
            SizedBox(width: d * 0.25),
            SizedBox.square(
              dimension: d,
              child: CustomPaint(
                painter: SketchPainter(
                  build: (size) {
                    final r = (Offset.zero & size).deflate(size.width * 0.08);
                    return excellent ? handStar(Hand(s), r.center, r.width / 2) : Hand(s).tick(r);
                  },
                  color: color,
                  width: 1.8,
                  repaintKey: (s, tone),
                ),
              ),
            ),
          ],
        );
    }
  }
}

/// The original red-pen name; the colour now follows the tone.
typedef RedPenNote = PenNote;

final _cyrillic = RegExp('[\u0400-\u04FF]+');

/// [text] with its Cyrillic letters in an upright hand: a single one in the
/// small handwriting of the notes cannot be told from its neighbours.
List<TextSpan> spansOf(String text) {
  final out = <TextSpan>[];
  var at = 0;
  for (final m in _cyrillic.allMatches(text)) {
    if (m.start > at) out.add(TextSpan(text: text.substring(at, m.start)));
    out.add(TextSpan(text: m[0], style: const TextStyle(fontFamily: 'NotoSans')));
    at = m.end;
  }
  if (at < text.length) out.add(TextSpan(text: text.substring(at)));
  return out;
}
