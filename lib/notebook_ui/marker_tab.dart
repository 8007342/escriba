import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'sketch.dart';
import 'theme.dart';

/// The page edge a [MarkerTab] sticks out of.
enum TabEdge { right, top, bottom, left }

/// A sticky page marker (index tab) half under the page, with a
/// handwritten label. The active tab sits further out and brighter.
///
/// The widget paints the protruding part; [underlap] more pixels of the
/// tab are drawn on the page side, meant to be covered by the page (or
/// tinted through it by [MarkerTabShadow]).
class MarkerTab extends StatelessWidget {
  const MarkerTab({
    super.key,
    required this.color,
    this.label,
    this.edge = TabEdge.right,
    this.active = false,
    this.onTap,
    this.verticalLabel = false,
    this.labelSize = 18,
    this.seed = 'tab',
    this.underlap = 0,
    this.faint = false,
    this.slip,
  });

  /// A slip of the pen on the label, crossed out in red: before, slip, after.
  final (String, String, String)? slip;

  /// Nothing behind it yet: the note is pale and its label in pencil.
  final bool faint;

  final Color color;
  final String? label;
  final TabEdge edge;
  final bool active;
  final VoidCallback? onTap;

  /// Rotate the label to run along the edge (narrow screens).
  final bool verticalLabel;
  final double labelSize;
  final String seed;

  /// Pixels of the tab tucked under the page (on the page side): the label
  /// is centred in the part that shows.
  final double underlap;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: NotebookFonts.title,
      fontFamilyFallback: NotebookFonts.fallback,
      fontWeight: FontWeight.w700,
      fontSize: labelSize,
      height: 1,
      color: faint ? NotebookPalette.pencil : NotebookPalette.ink.withValues(alpha: active ? 1 : 0.9),
    );
    Widget? text;
    if (label != null) {
      text = slip == null
          ? Text(label!, style: style, maxLines: 1, softWrap: false, overflow: TextOverflow.fade)
          : SlipText(slip!, style: style);
      if (verticalLabel || edge == TabEdge.left) {
        text = RotatedBox(quarterTurns: edge == TabEdge.left ? 3 : 1, child: text);
      }
    }
    final tab = CustomPaint(
      painter: _TabPainter(color: faint ? Color.lerp(color, const Color(0xFFE8E2D6), 0.6)! : color, edge: edge, active: active, seed: stableSeed(seed)),
      child: Padding(
        padding: _labelPadding(),
        child: Center(
          child: text == null ? null : FittedBox(fit: BoxFit.scaleDown, child: text),
        ),
      ),
    );
    if (onTap == null) return ExcludeSemantics(child: IgnorePointer(child: tab));
    return Semantics(
      identifier: semanticsIdOf(key),
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: tab),
    );
  }

  EdgeInsets _labelPadding() {
    final u = underlap;
    switch (edge) {
      case TabEdge.right:
        return EdgeInsets.fromLTRB(4 + u, 3, 8, 3);
      case TabEdge.left:
        return EdgeInsets.fromLTRB(8, 3, 4 + u, 3);
      case TabEdge.top:
        return EdgeInsets.fromLTRB(4, 3, 4, 1 + u);
      case TabEdge.bottom:
        return EdgeInsets.fromLTRB(4, 1 + u, 4, 3);
    }
  }
}

/// A word with a slip of the pen in it: before, the slip crossed out in red,
/// and the rest.
class SlipText extends StatelessWidget {
  const SlipText(this.slip, {super.key, required this.style});

  final (String, String, String) slip;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: style,
      children: [
        TextSpan(text: slip.$1),
        TextSpan(
          text: slip.$2,
          style: const TextStyle(
            decoration: TextDecoration.lineThrough,
            decorationColor: NotebookPalette.redPen,
            decorationThickness: 2.4,
          ),
        ),
        TextSpan(text: slip.$3),
      ],
    ),
    semanticsLabel: '${slip.$1}${slip.$3}',
    maxLines: 1,
    softWrap: false,
  );
}

class _TabPainter extends CustomPainter {
  _TabPainter({required this.color, required this.edge, required this.active, required this.seed});

  final Color color;
  final TabEdge edge;
  final bool active;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // Work in a "right edge" frame: x grows away from the page.
    var w = size.width, h = size.height;
    switch (edge) {
      case TabEdge.right:
        break;
      case TabEdge.left:
        canvas.translate(w, 0);
        canvas.scale(-1, 1);
      case TabEdge.top:
        canvas.translate(0, h);
        canvas.rotate(-math.pi / 2);
        final t = w;
        w = h;
        h = t;
      case TabEdge.bottom:
        canvas.translate(w, 0);
        canvas.rotate(math.pi / 2);
        final t = w;
        w = h;
        h = t;
    }
    final hand = Hand(seed);
    final r = Rect.fromLTWH(-2, 0, w + 2, h);
    final tip = 4.0 + hand.j(1);
    final shape = Path()
      ..moveTo(r.left, r.top + hand.j(0.6))
      ..lineTo(r.right - tip, r.top + hand.j(0.8))
      ..quadraticBezierTo(r.right, r.top, r.right, r.top + tip)
      ..lineTo(r.right + hand.j(0.6), r.bottom - tip)
      ..quadraticBezierTo(r.right, r.bottom, r.right - tip, r.bottom)
      ..lineTo(r.left, r.bottom + hand.j(0.6))
      ..close();

    // Shadow on the desk.
    canvas.drawShadow(shape, const Color(0xFF000000), active ? 4 : 2, false);
    final base = color.withValues(alpha: active ? 0.97 : 0.84);
    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(base, const Color(0xFF000000), 0.1)!,
            base,
            Color.lerp(base, const Color(0xFFFFFFFF), active ? 0.25 : 0.12)!,
          ],
          stops: const [0, 0.25, 1],
        ).createShader(r),
    );
    // Film sheen: a light band along the top.
    canvas.drawRect(
      Rect.fromLTWH(r.left, r.top + 1, r.width - tip, h * 0.18),
      Paint()..color = const Color(0x22FFFFFF),
    );
    // Edge line.
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = Color.lerp(color, const Color(0xFF000000), 0.35)!.withValues(alpha: 0.5),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TabPainter old) =>
      old.color != color || old.edge != edge || old.active != active || old.seed != seed;
}

/// The tint of a sticky tab seen through the page where it is tucked under
/// (translucent flag look). Paint it over the page edge.
class MarkerTabShadow extends StatelessWidget {
  const MarkerTabShadow({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(decoration: BoxDecoration(color: color.withValues(alpha: 0.22))),
    );
  }
}
