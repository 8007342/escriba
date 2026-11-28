// Flame side of the writing surface (design D3): guides, a dry ink layer
// (finished strokes cached as a Picture) and a wet layer (the active stroke,
// redrawn every frame). The InkController holds the ink; Flame only draws it.
//
// Components are added to the game root, so they draw in surface (screen)
// coordinates, the same space the Listener reports positions in.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';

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

  /// 米字格: box, centre cross and diagonals (Han, kana).
  miZiGe,
}

class InkGame extends FlameGame {
  InkGame({
    required this.controller,
    required this._brush,
    this.guide = GuideKind.box,
    this.guideColor = const Color(0x553E6FB0),
    this.traceGlyph,
    this.glyphStyle,
    this.glyphDirection = TextDirection.ltr,
    this.frame,
  });

  final InkController controller;
  GuideKind guide;
  Color guideColor;
  String? traceGlyph;
  TextStyle? glyphStyle;
  TextDirection glyphDirection;

  /// Fixed lesson frame; null = fitted to the surface size.
  LessonFrame? frame;

  Brush _brush;
  Brush get brush => _brush;
  set brush(Brush b) {
    if (identical(b, _brush)) return;
    _brush = b;
    ink.invalidate();
  }

  late final GuideComponent guides = GuideComponent();
  late final InkComponent ink = InkComponent();

  /// The frame in effect for the current size.
  LessonFrame get effectiveFrame => frame ?? LessonFrame.fitted(size.x, size.y);

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    await addAll([guides, ink]);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    controller
      ..surfaceWidth = size.x
      ..surfaceHeight = size.y
      ..frame = effectiveFrame;
  }
}

/// Draws the guide lines and the faint trace model.
class GuideComponent extends PositionComponent with HasGameReference<InkGame> {
  GuideComponent() : super(priority: 0);

  TextPainter? _glyph;
  String? _glyphKey;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  @override
  void render(Canvas canvas) {
    final g = game;
    final f = g.effectiveFrame;
    final w = size.x;
    final thin = Paint()
      ..color = g.guideColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final strong = Paint()
      ..color = g.guideColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final box = Rect.fromLTWH(f.left, f.top, f.width, f.height);

    switch (g.guide) {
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
        canvas.drawRect(box, thin);
        canvas.drawLine(Offset(f.left, f.baselineY), Offset(f.right, f.baselineY), strong);
      case GuideKind.miZiGe:
        canvas.drawRect(box, strong);
        _dashed(canvas, Offset(f.centerX, f.top), Offset(f.centerX, f.bottom), thin);
        _dashed(canvas, Offset(f.left, f.centerY), Offset(f.right, f.centerY), thin);
        _dashed(canvas, box.topLeft, box.bottomRight, thin);
        _dashed(canvas, box.topRight, box.bottomLeft, thin);
    }
    _renderGlyph(canvas, f);
  }

  void _renderGlyph(Canvas canvas, LessonFrame f) {
    final g = game;
    final text = g.traceGlyph;
    if (text == null || text.isEmpty || f.height <= 0) return;
    final style = const TextStyle(color: Color(0x33000000))
        .copyWith(fontSize: f.height * 0.8)
        .merge(g.glyphStyle);
    final key = '$text|${style.hashCode}|${g.glyphDirection}|${f.width}';
    if (_glyphKey != key) {
      _glyph?.dispose();
      _glyph = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: g.glyphDirection,
        textAlign: TextAlign.center,
      )..layout();
      _glyphKey = key;
    }
    final tp = _glyph!;
    final dx = f.centerX - tp.width / 2;
    double dy;
    if (g.guide == GuideKind.miZiGe || g.guide == GuideKind.none) {
      dy = f.centerY - tp.height / 2; // centred in the cell
    } else {
      // Sit the glyph's alphabetic baseline on the lesson baseline.
      dy = f.baselineY - tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    }
    tp.paint(canvas, Offset(dx, dy));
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
  void onRemove() {
    _glyph?.dispose();
    _glyph = null;
    super.onRemove();
  }
}

/// Draws the ink: a cached dry layer plus the wet active stroke.
class InkComponent extends PositionComponent with HasGameReference<InkGame> {
  InkComponent() : super(priority: 1);

  ui.Picture? _dry;
  List<InkStroke> _cached = const [];
  int _cachedRevision = -1;
  bool _dirty = true;

  /// Number of strokes in the dry layer (for tests and diagnostics).
  int get dryStrokeCount => _cached.length;

  /// How many times the dry layer was fully rebuilt (diagnostics).
  int fullRebuilds = 0;

  void invalidate() => _dirty = true;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  void _refreshDry() {
    final c = game.controller;
    if (!_dirty && _cachedRevision == c.dryRevision) return;
    final strokes = c.inkStrokes;
    final brush = game.brush;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final appendOnly = !_dirty &&
        _dry != null &&
        strokes.length >= _cached.length &&
        Iterable<int>.generate(_cached.length).every((i) => identical(strokes[i], _cached[i]));
    if (appendOnly) {
      canvas.drawPicture(_dry!);
      for (final s in strokes.skip(_cached.length)) {
        brush.paintStroke(canvas, s.samples);
      }
    } else {
      fullRebuilds++;
      for (final s in strokes) {
        brush.paintStroke(canvas, s.samples);
      }
    }
    _dry?.dispose();
    _dry = recorder.endRecording();
    _cached = strokes;
    _cachedRevision = c.dryRevision;
    _dirty = false;
  }

  @override
  void render(Canvas canvas) {
    _refreshDry();
    if (_dry != null) canvas.drawPicture(_dry!);
    final active = game.controller.activeStroke;
    if (active != null && !active.cancelled) {
      game.brush.paintStroke(canvas, active.samples, complete: false);
    }
  }

  @override
  void onRemove() {
    _dry?.dispose();
    _dry = null;
    super.onRemove();
  }
}
