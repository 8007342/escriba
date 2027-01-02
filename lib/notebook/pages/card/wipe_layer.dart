import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../ink/model.dart' show InkStroke;
import '../stroke_demo.dart';
import 'breath_layer.dart' show HintFrames;
import 'slot_layers.dart';

/// The red strokes, wiped away around the pen.
Widget? wipeLayer(BuildContext context, SlotGeometry g, WritingBoxView vm) =>
    WipeLayer(geometry: g, hint: vm.hint, demo: vm.demo);

/// Plays [demo] over the ink while [hint] shows strokes, and erases it around
/// the pen as the learner writes. What is erased stays erased until the
/// strokes are played again. The learner's ink is another layer and is never
/// touched.
class WipeLayer extends StatefulWidget {
  const WipeLayer({super.key, required this.geometry, required this.hint, required this.demo});

  final SlotGeometry geometry;
  final HintSequence hint;
  final StrokeDemoView? demo;

  @override
  State<WipeLayer> createState() => WipeLayerState();
}

class WipeLayerState extends State<WipeLayer> with SingleTickerProviderStateMixin {
  late final HintFrames _frames = HintFrames(widget.hint, createTicker);
  final _wipe = WipePath();
  GlobalKey<StrokeOrderDemoState> _demo = GlobalKey();
  ui.Picture? _still;
  int _run = -1;
  bool _shows = false;

  /// The stroke being followed, and how many of its samples were seen.
  InkStroke? _stroke;
  int _samples = 0;

  /// What has been erased (tests).
  @visibleForTesting
  WipePath get wipe => _wipe;

  bool get _wanted {
    final d = widget.demo;
    return widget.hint.strokes && d != null && d.glyph == widget.geometry.text;
  }

  @override
  void initState() {
    super.initState();
    widget.hint.addListener(_hintChanged);
    widget.geometry.ink.addListener(_inkChanged);
    _frames.follow();
    _look();
  }

  @override
  void didUpdateWidget(WipeLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final g = widget.geometry, before = oldWidget.geometry;
    if (!identical(oldWidget.hint, widget.hint)) {
      oldWidget.hint.removeListener(_hintChanged);
      widget.hint.addListener(_hintChanged);
      _frames.hint = widget.hint;
      _run = -1;
    }
    if (!identical(before.ink, g.ink)) {
      before.ink.removeListener(_inkChanged);
      g.ink.addListener(_inkChanged);
      _stroke = null;
    }
    // A box of another size: what was wiped lay elsewhere.
    if (before.frame != g.frame) _wipe.clear();
    if (!identical(oldWidget.demo, widget.demo) || before.frame != g.frame) _dropStill();
    _look();
  }

  @override
  void dispose() {
    widget.hint.removeListener(_hintChanged);
    widget.geometry.ink.removeListener(_inkChanged);
    _frames.dispose();
    _wipe.dispose();
    _dropStill();
    super.dispose();
  }

  void _dropStill() {
    _still?.dispose();
    _still = null;
  }

  /// Follows the sequence; true when the widget has to be built again.
  bool _look() {
    final shows = _wanted, run = widget.hint.strokesRun;
    if (shows == _shows && (!shows || run == _run)) return false;
    if (shows) {
      if (run != _run) {
        _demo = GlobalKey();
        _dropStill();
        _wipe.clear();
      }
      _run = run;
      // Only what is written from now on wipes.
      _stroke = widget.geometry.ink.activeStroke;
      _samples = _stroke?.samples.length ?? 0;
    }
    _shows = shows;
    return true;
  }

  void _hintChanged() {
    if (_look()) setState(() {});
  }

  void _inkChanged() {
    if (!_shows) return;
    final a = widget.geometry.ink.activeStroke;
    if (a == null) {
      _stroke = null;
      return;
    }
    if (!identical(a, _stroke)) {
      _stroke = a;
      _samples = 0;
      _wipe.lift();
    }
    final g = widget.geometry, c = widget.hint.config;
    final ahead = g.square ? 0.0 : c.wipeAhead * g.unit * (g.direction == TextDirection.rtl ? -1 : 1);
    for (; _samples < a.samples.length; _samples++) {
      final s = a.samples[_samples];
      _wipe.add(Offset(s.x + ahead, s.y), spacing: c.wipeSpacing * g.unit, stretch: _stretch);
    }
  }

  double get _stretch => widget.geometry.square ? 1 : widget.hint.config.wipeHalfLength / widget.hint.config.wipeHalfHeight;

  /// The finished demo as one picture, so that wiping it costs the pen little.
  ui.Picture? _stillOf(Size size) {
    if (_still != null) return _still;
    if (!(_demo.currentState?.finished ?? false)) return null;
    final recorder = ui.PictureRecorder();
    StrokeDemoPainter(widget.demo!, _box, 1).paint(Canvas(recorder), size);
    return _still = recorder.endRecording();
  }

  Rect get _box => widget.demo!.cellSpace ? widget.geometry.box : widget.geometry.emRect;

  @override
  Widget build(BuildContext context) {
    if (!_shows || !_wanted) return const SizedBox.shrink();
    final g = widget.geometry, c = widget.hint.config;
    return IgnorePointer(
      child: RepaintBoundary(
        child: _Wiped(
          key: const Key('wipe-layer'),
          wipe: _wipe,
          frames: _frames,
          opacity: () => widget.hint.red,
          still: _stillOf,
          stretch: _stretch,
          radius: (g.square ? c.wipeSquareRadius : c.wipeHalfHeight) * g.unit,
          edge: c.wipeEdge * g.unit,
          child: StrokeOrderDemo(key: _demo, demo: widget.demo!, box: _box, onPlayed: widget.hint.strokesPlayed),
        ),
      ),
    );
  }
}

/// Where the pen has been over the red strokes: a line through the kept
/// places. Drawn with a round pen in a space squeezed along the writing
/// direction, it is the union of the ellipses around them.
class WipePath extends ChangeNotifier {
  ui.Path _path = ui.Path();
  Offset? _last;

  /// The places kept.
  int places = 0;

  bool get isEmpty => places == 0;

  void lift() => _last = null;

  void add(Offset at, {required double spacing, required double stretch}) {
    final last = _last;
    if (last != null && (at - last).distance < spacing) return;
    final x = at.dx / stretch, y = at.dy;
    if (last == null) _path.moveTo(x, y);
    // A place alone is a dot.
    _path.lineTo(last == null ? x + 0.01 : x, y);
    _last = at;
    places++;
    notifyListeners();
  }

  void clear() {
    _last = null;
    if (places == 0) return;
    places = 0;
    _path = ui.Path();
    notifyListeners();
  }

  /// Erases from the layer under it: [radius] across the line, softer towards
  /// the last [edge].
  void erase(Canvas canvas, {required double radius, required double edge, required double stretch}) {
    canvas
      ..save()
      ..scale(stretch, 1);
    // Four rings, each taking the same share of what was there.
    const rings = 4;
    for (var i = 0; i < rings; i++) {
      canvas.drawPath(
        _path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2 * (radius + edge * (0.5 - i / (rings - 1)))
          ..color = Color.fromRGBO(0, 0, 0, 1 / (rings - i))
          ..blendMode = BlendMode.dstOut,
      );
    }
    canvas.restore();
  }
}

class _Wiped extends SingleChildRenderObjectWidget {
  const _Wiped({
    super.key,
    required this.wipe,
    required this.frames,
    required this.opacity,
    required this.still,
    required this.stretch,
    required this.radius,
    required this.edge,
    required super.child,
  });

  final WipePath wipe;
  final HintFrames frames;
  final double Function() opacity;
  final ui.Picture? Function(Size size) still;
  final double stretch, radius, edge;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWiped(this);

  @override
  void updateRenderObject(BuildContext context, _RenderWiped renderObject) => renderObject.widget = this;
}

class _RenderWiped extends RenderProxyBox {
  _RenderWiped(this._widget);

  _Wiped _widget;
  set widget(_Wiped w) {
    if (attached) _listen(false);
    _widget = w;
    if (attached) _listen(true);
    markNeedsPaint();
  }

  void _listen(bool on) {
    for (final Listenable l in [_widget.wipe, _widget.frames]) {
      on ? l.addListener(markNeedsPaint) : l.removeListener(markNeedsPaint);
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _listen(true);
  }

  @override
  void detach() {
    _listen(false);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final w = _widget, opacity = w.opacity();
    if (opacity <= 0) return;
    final whole = w.wipe.isEmpty && opacity >= 1;
    // The child only paints: it has no layer of its own.
    final canvas = context.canvas;
    if (!whole) canvas.saveLayer(offset & size, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    final still = w.still(size);
    if (still == null) context.paintChild(child!, offset);
    canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    if (still != null) canvas.drawPicture(still);
    if (!w.wipe.isEmpty) w.wipe.erase(canvas, radius: w.radius, edge: w.edge, stretch: w.stretch);
    canvas.restore();
    if (!whole) canvas.restore();
  }
}
