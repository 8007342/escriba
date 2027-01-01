// Rendering of the writing surface (design D3, revised): guides, a dry ink
// layer (finished strokes cached as a Picture) and a wet layer (the active
// stroke). The InkController holds the ink; these painters only draw it.
//
// Plain CustomPainters instead of a Flame game: a game loop ticks every
// frame forever, which kept a software-rendered browser repainting the
// whole notebook at ~1 fps even when nothing moved. Here the guides repaint
// only when their configuration changes and the ink repaints only when the
// controller notifies (a sample, a stroke, undo, clear), so an idle page
// schedules no frames at all.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../ink_controller.dart';
import '../model.dart';
import 'brushes.dart';

/// Which writing guide to draw behind the ink.
enum GuideKind {
  none,

  /// Ruled lines every lesson unit, across the surface; baseline stronger.
  ruled,

  /// Only the baseline, across the surface.
  baseline,

  /// The glyph box with its baseline.
  box,

  /// 米字格: box, centre cross and diagonals (Chinese).
  miZiGe,

  /// 田字格: box and centre cross (Japanese, Korean).
  tianZiGe,

  /// Baseline with x-height, ascender and descender lines (Latin, Cyrillic,
  /// Greek).
  fourLine,

  /// Baseline with the heights and depths letters reach (Arabic, Hebrew).
  baselineHeights,

  /// The line letters hang from (Devanagari), or a strong baseline when the
  /// script has none (Telugu).
  headline,
}

/// How far a script's letters reach from the baseline, in em: up is
/// positive. Measured from the model font (`lib/app/guide_heights.g.dart`).
class GuideHeights {
  const GuideHeights({this.x, this.ascender, this.descender, this.headline});

  /// The small letters' height; in Hebrew the height of nearly every letter.
  final double? x;
  final double? ascender, descender, headline;

  @override
  bool operator ==(Object other) =>
      other is GuideHeights &&
      other.x == x &&
      other.ascender == ascender &&
      other.descender == descender &&
      other.headline == headline;

  @override
  int get hashCode => Object.hash(x, ascender, descender, headline);
}

/// Draws the guide lines and the faint trace model. Static: it repaints
/// only when a field changes, or when [repaint] fires (the surface passes
/// the binding's `systemFonts`, so a trace glyph first painted before its
/// font arrived is drawn again once the font is there).
class GuidePainter extends CustomPainter {
  GuidePainter({
    required this.guide,
    required this.guideColor,
    this.frame,
    this.traceGlyph,
    this.glyphStyle,
    this.glyphDirection = TextDirection.ltr,
    this.heights,
    this.dashedBox = false,
    super.repaint,
  });

  /// The outline is dashed: one letter among others is asked, not a word.
  final bool dashedBox;

  /// The lines of [GuideKind.fourLine], [GuideKind.baselineHeights] and
  /// [GuideKind.headline] besides the baseline.
  final GuideHeights? heights;

  final GuideKind guide;
  final Color guideColor;

  /// Fixed lesson frame; null = fitted to the paint size.
  final LessonFrame? frame;
  final String? traceGlyph;
  final TextStyle? glyphStyle;
  final TextDirection glyphDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final f = frame ?? LessonFrame.fitted(size.width, size.height);
    final w = size.width;
    final thin = Paint()
      ..color = guideColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final strong = Paint()
      ..color = guideColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final box = Rect.fromLTWH(f.left, f.top, f.width, f.height);
    Paint pen(double width, double alpha) => Paint()
      ..color = _guideBlue.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    // A line [em] above the baseline, when it falls inside the box.
    void at(double? em, Paint paint, {double dash = 0, double gap = 5}) {
      if (em == null) return;
      final y = f.baselineY - em * f.unit;
      if (y <= f.top + 1 || y >= f.bottom - 1) return;
      final a = Offset(f.left, y), b = Offset(f.right, y);
      dash == 0 ? canvas.drawLine(a, b, paint) : _dashed(canvas, a, b, paint, dash: dash, gap: gap);
    }

    switch (guide) {
      case GuideKind.none:
        break;
      case GuideKind.baseline:
        canvas.drawLine(Offset(0, f.baselineY), Offset(w, f.baselineY), strong);
      case GuideKind.ruled:
        if (f.unit > 0) {
          // Lines every unit from the box top to the box bottom, aligned on
          // the baseline.
          final k0 = ((f.top - f.baselineY) / f.unit).ceil();
          final k1 = ((f.bottom - f.baselineY) / f.unit).floor();
          for (var k = k0; k <= k1; k++) {
            final y = f.baselineY + k * f.unit;
            canvas.drawLine(Offset(0, y), Offset(w, y), k == 0 ? strong : thin);
          }
        }
      case GuideKind.box:
        _outline(canvas, box, thin);
        canvas.drawLine(Offset(f.left, f.baselineY), Offset(f.right, f.baselineY), strong);
      case GuideKind.miZiGe:
        _square(canvas, f, pen(1.5, 0.40), pen(1, 0.22));
        _dashed(canvas, box.topLeft, box.bottomRight, pen(1, 0.22));
        _dashed(canvas, box.topRight, box.bottomLeft, pen(1, 0.22));
      case GuideKind.tianZiGe:
        _square(canvas, f, pen(1.5, 0.40), pen(1, 0.22));
      case GuideKind.fourLine:
      case GuideKind.baselineHeights:
        _outline(canvas, box, pen(1, 0.22));
        at(heights?.ascender, pen(1, 0.22), dash: 1);
        at(heights?.x, pen(1, 0.30), dash: 6);
        at(0, pen(1.5, 0.45));
        at(heights?.descender, pen(1, 0.22), dash: 1);
      case GuideKind.headline:
        _outline(canvas, box, pen(1, 0.22));
        final hangs = heights?.headline != null;
        at(heights?.headline, pen(1.5, 0.45));
        at(0, hangs ? pen(1, 0.30) : pen(1.5, 0.45), dash: hangs ? 6 : 0);
    }
    _paintGlyph(canvas, f);
  }

  static const _guideBlue = Color(0xFF3E6FB0);

  void _outline(Canvas canvas, Rect box, Paint paint) {
    if (!dashedBox) return canvas.drawRect(box, paint);
    final pen = Paint()
      ..color = _guideBlue.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8;
    final line = Path()..addRRect(RRect.fromRectAndRadius(box, Radius.circular(box.height * 0.1)));
    for (final m in line.computeMetrics()) {
      final n = (m.length / 11).round(), step = m.length / n;
      for (var i = 0; i < n; i++) {
        canvas.drawPath(m.extractPath(i * step, (i + 0.5) * step), pen);
      }
    }
  }

  /// The box with its centre cross.
  void _square(Canvas canvas, LessonFrame f, Paint outline, Paint cross) {
    _outline(canvas, Rect.fromLTWH(f.left, f.top, f.width, f.height), outline);
    _dashed(canvas, Offset(f.centerX, f.top), Offset(f.centerX, f.bottom), cross);
    _dashed(canvas, Offset(f.left, f.centerY), Offset(f.right, f.centerY), cross);
  }

  void _paintGlyph(Canvas canvas, LessonFrame f) {
    final text = traceGlyph;
    if (text == null || text.isEmpty || f.height <= 0) return;
    final style = const TextStyle(color: Color(0x33000000)).copyWith(fontSize: f.height * 0.8).merge(glyphStyle);
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: glyphDirection,
      textAlign: TextAlign.center,
    )..layout();
    final dx = f.centerX - tp.width / 2;
    // On the lesson baseline, also in a square cell: the grader's model and
    // the red strokes sit there, and a font's line height does not centre ink.
    final dy = guide == GuideKind.none
        ? f.centerY - tp.height / 2
        : f.baselineY - tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    tp.paint(canvas, Offset(dx, dy));
    tp.dispose();
  }

  static void _dashed(Canvas canvas, Offset a, Offset b, Paint paint, {double dash = 6, double gap = 5}) {
    final d = b - a;
    final len = d.distance;
    if (len == 0) return;
    final u = d / len;
    for (double s = 0; s < len; s += dash + gap) {
      canvas.drawLine(a + u * s, a + u * math.min(s + dash, len), paint);
    }
  }

  @override
  bool shouldRepaint(GuidePainter old) =>
      old.guide != guide ||
      old.guideColor != guideColor ||
      old.heights != heights ||
      old.dashedBox != dashedBox ||
      old.frame != frame ||
      old.traceGlyph != traceGlyph ||
      old.glyphStyle != glyphStyle ||
      old.glyphDirection != glyphDirection;
}

/// The dry layer: finished strokes recorded into one Picture, extended in
/// place when strokes are only appended. Owned by the surface's state so it
/// survives painter rebuilds.
class DryInkCache {
  ui.Picture? _picture;
  List<InkStroke> _cached = const [];
  int _cachedRevision = -1;
  Set<InkStroke> _unread = const {};

  /// How much of a stroke is seen that was too far outside the box to be read.
  static const unreadOpacity = 0.35;

  static void _paint(Canvas canvas, Brush brush, InkStroke s, Set<InkStroke> unread) {
    final faint = unread.contains(s);
    if (faint) canvas.saveLayer(null, Paint()..color = const Color.fromRGBO(0, 0, 0, unreadOpacity));
    brush.paintStroke(canvas, s.samples);
    if (faint) canvas.restore();
  }

  Brush? _brush;

  /// Number of strokes in the dry layer (for tests and diagnostics).
  int get dryStrokeCount => _cached.length;

  /// How many times the dry layer was fully rebuilt (diagnostics).
  int fullRebuilds = 0;

  /// The dry layer for [controller] drawn with [brush], refreshed if needed.
  ui.Picture? pictureFor(InkController controller, Brush brush) {
    final unread = controller.unread;
    final dirty = !identical(brush, _brush) || !identical(unread, _unread);
    if (!dirty && _cachedRevision == controller.dryRevision) return _picture;
    final strokes = controller.inkStrokes;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final appendOnly = !dirty &&
        _picture != null &&
        strokes.length >= _cached.length &&
        Iterable<int>.generate(_cached.length).every((i) => identical(strokes[i], _cached[i]));
    if (appendOnly) {
      canvas.drawPicture(_picture!);
      for (final s in strokes.skip(_cached.length)) {
        _paint(canvas, brush, s, unread);
      }
    } else {
      fullRebuilds++;
      for (final s in strokes) {
        _paint(canvas, brush, s, unread);
      }
    }
    _picture?.dispose();
    _picture = recorder.endRecording();
    _cached = strokes;
    _cachedRevision = controller.dryRevision;
    _brush = brush;
    _unread = unread;
    return _picture;
  }

  void dispose() {
    _picture?.dispose();
    _picture = null;
  }
}

/// Draws the ink: the cached dry layer plus the wet active stroke. Repaints
/// when the controller notifies, never on its own.
class InkPainter extends CustomPainter {
  InkPainter({required this.controller, required this.brush, required this.cache}) : super(repaint: controller);

  final InkController controller;
  final Brush brush;
  final DryInkCache cache;

  @override
  void paint(Canvas canvas, Size size) {
    final dry = cache.pictureFor(controller, brush);
    if (dry != null) canvas.drawPicture(dry);
    final active = controller.activeStroke;
    if (active != null && !active.cancelled) {
      brush.paintStroke(canvas, active.samples, complete: false);
    }
  }

  @override
  bool shouldRepaint(InkPainter old) =>
      !identical(old.controller, controller) || !identical(old.brush, brush) || !identical(old.cache, cache);
}
