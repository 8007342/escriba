/// "The axolotl drawn with these settings": the live example of the quick
/// settings (requests 71 and 72, `openspec/changes/r4-axolotl/design.md` D7).
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../ink/model.dart' show InkStroke;
import '../ink/render/pen.dart' show PenSettings;
import '../notebook/pages/card/rail_icons.dart';
import '../notebook/pages/stroke_demo.dart' show StrokeDemoPainter;
import '../notebook_ui/notebook_ui.dart';
import 'axolotl_ink.dart';
import 'figure.dart';

/// What the sample shows.
@immutable
class AxolotlSettings {
  const AxolotlSettings({this.strokeSpeed = 1, this.boxSide, this.pen = const PenSettings(), this.autoAdvance = true});

  /// How fast the red strokes play: 1 is usual, 2 twice as fast. For a
  /// `HintSpeed` it is `1 / speed.waits`.
  final double strokeSpeed;

  /// The writing box's side in logical px, as `writingCellPx` gives it. Null:
  /// as large as there is room. It never grows out of its room.
  final double? boxSide;

  /// Tip, size, ink, shimmer and hand.
  final PenSettings pen;

  /// The next card comes by itself; else an arrow waits beside the tick.
  final bool autoAdvance;

  AxolotlSettings copyWith({double? strokeSpeed, double? boxSide, PenSettings? pen, bool? autoAdvance}) => AxolotlSettings(
    strokeSpeed: strokeSpeed ?? this.strokeSpeed,
    boxSide: boxSide ?? this.boxSide,
    pen: pen ?? this.pen,
    autoAdvance: autoAdvance ?? this.autoAdvance,
  );

  @override
  bool operator ==(Object other) =>
      other is AxolotlSettings &&
      other.strokeSpeed == strokeSpeed &&
      other.boxSide == boxSide &&
      other.pen == pen &&
      other.autoAdvance == autoAdvance;

  @override
  int get hashCode => Object.hash(strokeSpeed, boxSide, pen, autoAdvance);
}

/// Fills its room, which must be bounded; the box stands in the middle.
///
/// Plays once when it appears (unless not [autoplay]), on a tap, and when the
/// stroke speed or auto-advance changes: red strokes, ink over them, the tick,
/// and the next one coming or the arrow waiting. A new pen, ink or box size
/// shows at once. At rest, and with reduced motion, it draws no frames.
class AxolotlSample extends StatefulWidget {
  const AxolotlSample({super.key, this.settings = const AxolotlSettings(), this.autoplay = true, this.label = 'an example, tap to play it again'});

  final AxolotlSettings settings;
  final bool autoplay;

  /// What a screen reader says.
  final String label;

  @override
  State<AxolotlSample> createState() => AxolotlSampleState();
}

class AxolotlSampleState extends State<AxolotlSample> with SingleTickerProviderStateMixin {
  /// It rests at the end, which looks as the finished figure does.
  late final AnimationController _c = AnimationController(vsync: this, value: 1);

  // The parts of a play, in milliseconds.
  double get _red => 3600 / widget.settings.strokeSpeed.clamp(0.25, 4);
  static const double _ink = 1900, _tick = 450, _wait = 450, _go = 600;
  double get _all => _red + _ink + _tick + _wait + _go;

  bool get playing => _c.isAnimating;

  void play() {
    if (reduceMotion(context)) return;
    _c
      ..duration = Duration(milliseconds: _all.round())
      ..forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    if (widget.autoplay) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? play() : null);
  }

  @override
  void didUpdateWidget(AxolotlSample oldWidget) {
    super.didUpdateWidget(oldWidget);
    final a = oldWidget.settings, b = widget.settings;
    if (a.strokeSpeed != b.strokeSpeed || a.autoAdvance != b.autoAdvance) play();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    onTap: play,
    child: GestureDetector(
      key: const Key('axolotl-sample'),
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: play,
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, c) => CustomPaint(size: c.biggest, painter: _SamplePainter(this, widget.settings, c.biggest, _c)),
        ),
      ),
    ),
  );
}

class _SamplePainter extends CustomPainter {
  _SamplePainter(this.of, this.settings, Size room, this.at) : box = _boxIn(room, settings.boxSide), super(repaint: at);

  static Rect _boxIn(Size room, double? want) {
    final most = math.max(1.0, math.min(room.width - _rail * 2, room.height) - 4);
    return Rect.fromCenter(center: room.center(Offset.zero), width: math.min(want ?? most, most), height: math.min(want ?? most, most));
  }

  /// Room for the tick and the arrow beside the box, and as much on the other
  /// side so that it stands in the middle.
  static const double _rail = 34;

  final AxolotlSampleState of;
  final AxolotlSettings settings;
  final Rect box;
  final Animation<double> at;

  late final List<InkStroke> strokes = writtenInto(box);

  @override
  void paint(Canvas canvas, Size size) {
    final ms = at.value * of._all, rest = at.value >= 1;
    final inked = ms - of._red, ticked = inked - AxolotlSampleState._ink;
    final going = ticked - AxolotlSampleState._tick - AxolotlSampleState._wait;
    final brush = axolotlBrush(settings.pen, box.width);
    final goes = settings.autoAdvance && !rest && going > 0;
    final away = goes ? Curves.easeInOut.transform((going / AxolotlSampleState._go).clamp(0, 1)) : 0.0;

    void card(double dx, {required bool fresh}) {
      canvas
        ..save()
        ..translate(dx, 0);
      _frame(canvas);
      if (fresh) {
        AxolotlWriting(strokes, brush).paint(canvas, size);
      } else {
        if (!rest && inked < AxolotlSampleState._ink) {
          final d = axolotlDemo(box);
          final fade = (1 - inked / AxolotlSampleState._ink).clamp(0.0, 1.0);
          canvas.saveLayer(Offset.zero & size, Paint()..color = Color.fromRGBO(0, 0, 0, inked <= 0 ? 1 : fade * 0.6));
          StrokeDemoPainter(d.demo, d.box, (ms / of._red).clamp(0, 1)).paint(canvas, size);
          canvas.restore();
        }
        if (rest || inked > 0) {
          AxolotlWriting(strokes, brush, shown: rest ? 1 : (inked / AxolotlSampleState._ink).clamp(0, 1)).paint(canvas, size);
        }
      }
      canvas.restore();
    }

    card(-away * (box.right + 8), fresh: false);
    if (goes) card((1 - away) * (size.width - box.left + 8), fresh: true);
    if (rest || ticked > 0) _signs(canvas, rest ? 1 : (ticked / AxolotlSampleState._tick).clamp(0, 1), 1 - away);
  }

  void _frame(Canvas canvas) => canvas.drawRect(
    box,
    Paint()
      ..color = const Color(0x553E6FB0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );

  /// The tick, and the arrow that waits for a tap.
  void _signs(Canvas canvas, double shown, double opacity) {
    final left = settings.pen.leftHanded;
    final x = left ? box.left - _rail + 2 : box.right + 4;
    final tick = Rect.fromLTWH(x, box.top + 2, 26, 26);
    if (opacity > 0) {
      SketchPainter(
        build: (s) => Hand(21).tick(Offset.zero & s),
        color: FeedbackInk.green.withValues(alpha: opacity),
        width: 3,
        progress: shown,
      ).paintAt(canvas, tick);
    }
    if (settings.autoAdvance || shown < 1) return;
    canvas
      ..save()
      ..translate(x, tick.bottom + 10);
    const RailIconPainter(RailIcon.arrow, NotebookPalette.ink).paint(canvas, const Size.square(28));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SamplePainter old) => old.settings != settings || old.box != box;
}

extension on SketchPainter {
  void paintAt(Canvas canvas, Rect r) {
    canvas
      ..save()
      ..translate(r.left, r.top);
    paint(canvas, r.size);
    canvas.restore();
  }
}
