import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Places [child] so that its first text baseline sits on a ruled line, and
/// rounds its height up to whole lines. Wrapped lines of a [HandText] then
/// fall on the following rules (its strut is forced to the rule spacing).
///
/// Works inside any column whose top is on the rule grid ([RuledSheet]).
class OnRules extends SingleChildRenderObjectWidget {
  const OnRules({super.key, super.child, this.lift, this.hug = false});

  /// As wide as the child, for words beside each other; else as the line.
  final bool hug;

  /// Gap between baseline and rule (descenders hang below). Defaults to
  /// 12% of the spacing.
  final double? lift;

  @override
  RenderObject createRenderObject(BuildContext context) {
    final m = RulesScope.of(context);
    return RenderOnRules(spacing: m.lineSpacing, lift: lift ?? m.lineSpacing * 0.12, hug: hug);
  }

  @override
  void updateRenderObject(BuildContext context, RenderOnRules renderObject) {
    final m = RulesScope.of(context);
    renderObject
      ..spacing = m.lineSpacing
      ..lift = lift ?? m.lineSpacing * 0.12
      ..hug = hug;
  }
}

// ignore_for_file: prefer_initializing_formals
class RenderOnRules extends RenderShiftedBox {
  RenderOnRules({required double spacing, required double lift, bool hug = false, RenderBox? child})
    : _spacing = spacing,
      _lift = lift,
      _hug = hug,
      super(child);

  double _spacing;
  set spacing(double v) {
    if (v == _spacing) return;
    _spacing = v;
    markNeedsLayout();
  }

  bool _hug;
  set hug(bool v) {
    if (v == _hug) return;
    _hug = v;
    markNeedsLayout();
  }

  double _lift;
  set lift(double v) {
    if (v == _lift) return;
    _lift = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.constrain(Size(0, _spacing));
      return;
    }
    c.layout(constraints.loosen().copyWith(maxHeight: double.infinity), parentUsesSize: true);
    final baseline = c.getDistanceToBaseline(TextBaseline.alphabetic) ?? c.size.height;
    // Smallest k with k*spacing - lift >= baseline.
    final k = math.max(1, ((baseline + _lift) / _spacing - 1e-6).ceil());
    final dy = k * _spacing - _lift - baseline;
    final h = math.max(1, ((dy + c.size.height) / _spacing - 0.35).ceil()) * _spacing;
    (c.parentData! as BoxParentData).offset = Offset(0, dy);
    size = constraints.constrain(Size(constraints.hasBoundedWidth && !_hug ? constraints.maxWidth : c.size.width, h));
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final c = child;
    if (c == null) return null;
    final b = c.getDistanceToActualBaseline(baseline);
    return b == null ? null : b + (c.parentData! as BoxParentData).offset.dy;
  }
}

/// Paints the ruled lines (rules at every multiple of the spacing, starting
/// one spacing below the top) behind [child], across its whole width.
class RuledSheet extends StatelessWidget {
  const RuledSheet({super.key, required this.child, this.rules = true, this.clearings = const []});

  final Widget child;
  final bool rules;

  /// Where the rules stop, in this sheet's coordinates.
  final List<RuleClearing> clearings;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    if (!rules) return child;
    return CustomPaint(
      painter: RulesPainter(spacing: m.lineSpacing, clearings: clearings),
      child: child,
    );
  }
}

/// An area the paper's rules keep out of: a writing box with its margin,
/// turned by [angle] (radians, about its centre).
@immutable
class RuleClearing {
  const RuleClearing(this.rect, {this.angle = 0});

  final Rect rect;
  final double angle;

  /// Where the horizontal line at [y] runs through the area (null: not).
  (double, double)? spanAt(double y) {
    if (angle == 0) return y < rect.top || y > rect.bottom ? null : (rect.left, rect.right);
    // The line in the area's own frame: p = a + x·u, clipped to both slabs.
    final c = rect.center;
    final ux = math.cos(angle), uy = -math.sin(angle);
    final dy = y - c.dy;
    final ax = dy * math.sin(angle), ay = dy * math.cos(angle);
    var lo = double.negativeInfinity, hi = double.infinity;
    for (final (a, u, half) in [(ax, ux, rect.width / 2), (ay, uy, rect.height / 2)]) {
      if (u.abs() < 1e-9) {
        if (a.abs() > half) return null;
        continue;
      }
      final t0 = (-half - a) / u, t1 = (half - a) / u;
      lo = math.max(lo, math.min(t0, t1));
      hi = math.min(hi, math.max(t0, t1));
    }
    return lo >= hi ? null : (c.dx + lo, c.dx + hi);
  }

  @override
  bool operator ==(Object other) => other is RuleClearing && other.rect == rect && other.angle == angle;

  @override
  int get hashCode => Object.hash(rect, angle);
}

class RulesPainter extends CustomPainter {
  const RulesPainter({required this.spacing, this.color = NotebookPalette.rule, this.clearings = const []});

  final double spacing;
  final Color color;
  final List<RuleClearing> clearings;

  /// How far before a cleared area a rule begins to fade.
  static const double fade = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var y = spacing; y < size.height - 2; y += spacing) {
      final gaps = [for (final c in clearings) ?c.spanAt(y)]..sort((a, b) => a.$1.compareTo(b.$1));
      if (gaps.isEmpty) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
        continue;
      }
      var x = 0.0;
      var faded = false;
      for (final (from, to) in gaps) {
        _segment(canvas, y, x, math.min(from, size.width), faded, true);
        if (to > x) {
          x = to;
          faded = true;
        }
      }
      _segment(canvas, y, x, size.width, faded, false);
    }
  }

  /// The rule from [a] to [b], fading out towards the ends that meet a
  /// cleared area.
  void _segment(Canvas canvas, double y, double a, double b, bool fadeStart, bool fadeEnd) {
    final length = b - a;
    if (length <= 0) return;
    double strength(double x) => math.min(1, math.min(fadeStart ? (x - a) / fade : 1, fadeEnd ? (b - x) / fade : 1));
    final stops = <double>[
      a,
      if (fadeStart && fadeEnd && length < 2 * fade) (a + b) / 2 else ...[
        if (fadeStart && length > fade) a + fade,
        if (fadeEnd && length > fade) b - fade,
      ],
      b,
    ];
    canvas.drawLine(
      Offset(a, y),
      Offset(b, y),
      Paint()
        ..strokeWidth = 1
        ..shader = ui.Gradient.linear(
          Offset(a, y),
          Offset(b, y),
          [for (final x in stops) color.withValues(alpha: color.a * strength(x))],
          [for (final x in stops) (x - a) / length],
        ),
    );
  }

  @override
  bool shouldRepaint(RulesPainter old) => 
      old.spacing != spacing || old.color != color || !listEquals(old.clearings, clearings);
}

/// Handwritten text on the rules. Long text wraps onto the next rules.
class HandText extends StatelessWidget {
  const HandText(
    this.text, {
    super.key,
    this.style,
    this.size,
    this.color,
    this.title = false,
    this.textDirection,
    this.textAlign,
    this.maxLines,
    this.scriptCode,
  });

  final String text;
  final TextStyle? style;

  /// Font size override (defaults to body or title size of the ruling).
  final double? size;
  final Color? color;
  final bool title;
  final TextDirection? textDirection;
  final TextAlign? textAlign;
  final int? maxLines;

  /// Native script of [text] (ISO 15924), to pick its font via [fontFamilyFor].
  final String? scriptCode;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    var s = title ? HandStyles.title(m) : HandStyles.body(m);
    if (scriptCode != null) {
      s = s.merge(HandStyles.script(scriptCode!, s.fontSize!)).copyWith(fontWeight: s.fontWeight);
    }
    s = s.merge(style);
    if (size != null) s = s.copyWith(fontSize: size);
    if (color != null) s = s.copyWith(color: color);
    final fontSize = s.fontSize!;
    final singleLine = fontSize > m.lineSpacing * 0.9 || maxLines == 1;
    return OnRules(
      child: Text(
        text,
        style: s,
        textDirection: textDirection,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        strutStyle: singleLine
            ? null
            : StrutStyle(
                fontFamily: s.fontFamily,
                fontSize: fontSize,
                height: m.lineSpacing / fontSize,
                leading: 0,
                forceStrutHeight: true,
              ),
      ),
    );
  }
}

/// One row of a page: an optional note in the red-margin column and the
/// content to the right of the margin.
/// Marks a widget that lays out its own page row (margin column + content),
/// so [RuledPage] does not wrap it in another [PageRow].
abstract interface class RuledRow implements Widget {}

class PageRow extends StatelessWidget implements RuledRow {
  const PageRow({super.key, this.margin, required this.child, this.indent = 0});

  final Widget? margin;
  final Widget child;
  final double indent;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: m.marginX - 2, child: margin),
        SizedBox(width: m.lineSpacing * 0.35 + indent),
        Expanded(child: child),
        SizedBox(width: m.lineSpacing * 0.5),
      ],
    );
  }
}

/// A page's content: rows on the rule grid, scrolling when longer than the
/// page (the rules scroll with the writing, like on paper).
class RuledPage extends StatelessWidget {
  const RuledPage({super.key, required this.children, this.scroll = true, this.clearings = const []});

  /// Where the rules stop, from the top left of the content.
  final List<RuleClearing> clearings;

  /// Rows; any child that is not a [PageRow] is put right of the margin.
  final List<Widget> children;
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final rows = [for (final c in children) c is RuledRow ? c : PageRow(child: c)];
    if (!scroll) {
      return RuledSheet(
        clearings: clearings,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
      );
    }
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: RuledSheet(
            clearings: clearings,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
          ),
        ),
      ),
    );
  }
}

/// A row that spans the whole page width (margin column included); its
/// child lays out its own [PageRow]s.
class FullWidth extends StatelessWidget implements RuledRow {
  const FullWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// An empty ruled line (vertical space of [lines] rules).
class BlankLine extends StatelessWidget {
  const BlankLine({super.key, this.lines = 1});

  final int lines;

  @override
  Widget build(BuildContext context) => SizedBox(height: RulesScope.of(context).lineSpacing * lines);
}
