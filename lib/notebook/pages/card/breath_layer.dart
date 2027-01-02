import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../stroke_demo.dart' show reduceMotionOf;
import 'hand_fade.dart';
import 'slot_layers.dart';

/// The grey model that comes and goes under the ink.
Widget? breathLayer(BuildContext context, SlotGeometry g, WritingBoxView vm) => BreathLayer(
  geometry: g,
  hint: vm.hint,
  secondHand: vm is PracticeViewModel && (vm.card?.hand?.second ?? false),
);

/// Draws the grey model of [hint] in the box of [geometry], in the slot's own
/// coordinates (a turned box turns it by a transform around the slot). While
/// it is mounted, the sequence runs.
///
/// It is a layer of its own under the ink: the pen never repaints it, and it
/// asks for frames only while the model moves.
class BreathLayer extends StatefulWidget {
  const BreathLayer({super.key, required this.geometry, required this.hint, this.secondHand = false});

  final SlotGeometry geometry;
  final HintSequence hint;

  /// The model is in the script's second hand.
  final bool secondHand;

  @override
  State<BreathLayer> createState() => _BreathLayerState();
}

class _BreathLayerState extends State<BreathLayer> with SingleTickerProviderStateMixin {
  late final HintFrames _frames = HintFrames(widget.hint, createTicker);
  final _glyph = ModelGlyph();

  @override
  void initState() {
    super.initState();
    widget.hint.reduceMotion = reduceMotionOf(context);
    widget.hint.attach();
    _frames.follow();
    PaintingBinding.instance.systemFonts.addListener(_fontsChanged);
  }

  @override
  void didUpdateWidget(BreathLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.hint, widget.hint)) return;
    oldWidget.hint.detach();
    widget.hint.attach();
    _frames.hint = widget.hint;
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_fontsChanged);
    _frames.dispose();
    widget.hint.detach();
    _glyph.dispose();
    super.dispose();
  }

  void _fontsChanged() {
    _glyph.dispose();
    _findInk();
    _frames.redraw();
  }

  void _findInk() => widget.hint.firstInk = firstInkOf(widget.geometry, _glyph, widget.hint.config.sweepEdge);

  @override
  Widget build(BuildContext context) {
    widget.hint.reduceMotion = reduceMotionOf(context);
    _findInk();
    return IgnorePointer(
      child: RepaintBoundary(
        child: HandFade(
          second: widget.secondHand,
          builder: (context, shown) => CustomPaint(
            key: const Key('breath-layer'),
            painter: BreathPainter(geometry: widget.geometry, hint: widget.hint, frames: _frames, glyph: _glyph, shown: shown),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

/// Repaints a layer when [hint] changes, and on every frame while it moves.
class HintFrames extends ChangeNotifier {
  HintFrames(this._hint, Ticker Function(void Function(Duration)) ticker) {
    _ticker = ticker((_) {
      if (!_hint.moving) _ticker.stop();
      notifyListeners();
    });
    _hint.addListener(_changed);
  }

  HintSequence _hint;
  late final Ticker _ticker;

  set hint(HintSequence to) {
    _hint.removeListener(_changed);
    _hint = to..addListener(_changed);
    follow();
  }

  /// Starts the frames when something moves already.
  void follow() {
    if (_hint.moving && !_ticker.isActive) _ticker.start();
  }

  void redraw() => notifyListeners();

  void _changed() {
    follow();
    notifyListeners();
  }

  @override
  void dispose() {
    _hint.removeListener(_changed);
    _ticker.dispose();
    super.dispose();
  }
}

/// The model's text, laid out once.
class ModelGlyph {
  TextPainter? _tp;
  String? _text;
  TextStyle? _style;
  TextDirection? _direction;

  TextPainter of(SlotGeometry g) {
    final tp = _tp;
    if (tp != null && _text == g.text && _style == g.glyphStyle && _direction == g.direction) return tp;
    dispose();
    _text = g.text;
    _style = g.glyphStyle;
    _direction = g.direction;
    return _tp = TextPainter(
      text: TextSpan(text: g.text, style: g.glyphStyle.copyWith(color: modelGrey)),
      textDirection: g.direction,
      textAlign: TextAlign.center,
    )..layout();
  }

  void dispose() {
    _tp?.dispose();
    _tp = null;
  }
}

/// The full grey of the model.
const modelGrey = Color(0x33000000);

/// How far the model of [g] has to appear until half of the soft edge lies on
/// its first letter: the text stands in the middle of a wider box.
double firstInkOf(SlotGeometry g, ModelGlyph glyph, double sweepEdge) {
  if (g.text.isEmpty) return 0;
  if (g.square) return 0.3 / math.max(1, g.text.runes.length);
  final edge = g.unit * sweepEdge, before = math.max(0.0, (g.box.width - glyph.of(g).width) / 2);
  return math.min(0.6, (before + edge / 2) / (g.box.width + edge));
}

/// The grey model as [hint] has it now.
class BreathPainter extends CustomPainter {
  BreathPainter({required this.geometry, required this.hint, required this.glyph, required HintFrames frames, this.shown = 1})
    : super(repaint: frames);

  final SlotGeometry geometry;
  final HintSequence hint;
  final ModelGlyph glyph;

  /// How far the model has come in after a change of hand. It scales what the
  /// sequence shows: one opacity, painted once.
  final double shown;

  @override
  void paint(Canvas canvas, Size size) {
    final model = hint.model * shown, sweep = hint.sweep;
    final g = geometry;
    if (model <= 0 || sweep <= 0 || g.text.isEmpty) return;
    final tp = glyph.of(g);
    // Where the grader has its model, as the trace glyph always lay.
    final at = Offset(g.box.center.dx - tp.width / 2, g.baselineY - tp.computeDistanceToActualBaseline(TextBaseline.alphabetic));
    // Tails and marks reach out of the line's own height.
    final area = (at & tp.size).expandToInclude(g.box).inflate(g.unit * 0.5);
    final fading = model < 1;
    if (fading) canvas.saveLayer(area, Paint()..color = Color.fromRGBO(0, 0, 0, model));
    if (sweep >= 1) {
      tp.paint(canvas, at);
    } else if (g.square) {
      _cells(canvas, tp, at, area, sweep);
    } else {
      _line(canvas, tp, at, area, sweep);
    }
    if (fading) canvas.restore();
  }

  /// A soft edge crosses the box in the writing direction.
  void _line(Canvas canvas, TextPainter tp, Offset at, Rect area, double sweep) {
    final g = geometry, edge = g.unit * hint.config.sweepEdge;
    final rtl = g.direction == TextDirection.rtl;
    final way = sweep * (g.box.width + edge);
    final front = rtl ? g.box.right - way : g.box.left + way;
    final back = rtl ? front + edge : front - edge;
    _clipped(canvas, tp, at, rtl ? Rect.fromLTRB(back, area.top, area.right, area.bottom) : Rect.fromLTRB(area.left, area.top, back, area.bottom));
    _soft(
      canvas,
      tp,
      at,
      Rect.fromLTRB(math.min(front, back), area.top, math.max(front, back), area.bottom),
      ui.Gradient.linear(Offset(back, 0), Offset(front, 0), const [Color(0xFF000000), Color(0x00000000)]),
    );
  }

  /// Square cells: one after the other, each from its top left to its bottom
  /// right.
  void _cells(Canvas canvas, TextPainter tp, Offset at, Rect area, double sweep) {
    final g = geometry;
    final n = math.max(1, g.text.runes.length);
    final k = math.min(n - 1, (sweep * n).floor());
    final width = n == 1 ? g.box.width : tp.width / n;
    final first = n == 1 ? g.box.left : at.dx;
    final cell = Rect.fromLTWH(first + k * width, g.box.top, width, g.box.height);
    if (k > 0) _clipped(canvas, tp, at, Rect.fromLTRB(area.left, area.top, cell.left, area.bottom));
    // Along the diagonal, with the soft edge as wide as on a line.
    final reach = cell.bottomRight - cell.topLeft;
    final edge = g.unit * hint.config.sweepEdge / reach.distance;
    final front = (sweep * n - k) * (1 + edge);
    _soft(
      canvas,
      tp,
      at,
      Rect.fromLTRB(k == 0 ? area.left : cell.left, area.top, k == n - 1 ? area.right : cell.right, area.bottom),
      ui.Gradient.linear(
        cell.topLeft + reach * (front - edge),
        cell.topLeft + reach * front,
        const [Color(0xFF000000), Color(0x00000000)],
      ),
    );
  }

  static void _clipped(Canvas canvas, TextPainter tp, Offset at, Rect to) {
    if (to.isEmpty) return;
    canvas
      ..save()
      ..clipRect(to, doAntiAlias: false);
    tp.paint(canvas, at);
    canvas.restore();
  }

  /// Only the soft part needs a layer of its own.
  static void _soft(Canvas canvas, TextPainter tp, Offset at, Rect to, ui.Shader edge) {
    canvas
      ..save()
      ..clipRect(to, doAntiAlias: false)
      ..saveLayer(to, Paint());
    tp.paint(canvas, at);
    canvas
      ..drawRect(
        to.inflate(1),
        Paint()
          ..shader = edge
          ..blendMode = BlendMode.dstIn,
      )
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(BreathPainter old) =>
      !identical(old.hint, hint) ||
      old.shown != shown ||
      old.geometry.frame != geometry.frame ||
      old.geometry.text != geometry.text ||
      old.geometry.glyphStyle != geometry.glyphStyle ||
      old.geometry.direction != geometry.direction ||
      old.geometry.square != geometry.square;
}
