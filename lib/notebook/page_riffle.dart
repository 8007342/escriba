import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../audio/riffle_sound.dart' show RiffleTiming;
import '../notebook_ui/ruled.dart';
import '../notebook_ui/theme.dart';
import 'paper_painter.dart';

/// Many leaves of the notebook run past at once, and it lies open somewhere
/// else. Lies over the pages like `PageFlip`, with the same rectangles; the
/// new page is already there beneath. Runs once, takes every tap meanwhile,
/// then calls [onDone] to be removed: it leaves nothing running.
///
/// All leaves are one picture of blank ruled paper, painted at the start.
/// With reduced motion the old page fades instead, in 150 ms.
class PageRiffle extends StatefulWidget {
  /// [page]: the right page of a spread, or the only page. [left]: the left
  /// page of a spread. [leaving]: the page that lay there, on the first leaf.
  /// [mirrored]: an only page with its spiral on the right.
  /// [leavingLeft]: what lay on the left, until the first leaf lands on it.
  const PageRiffle({
    super.key,
    required this.page,
    this.left,
    this.leaving,
    this.leavingLeft,
    this.timing,
    this.mirrored = false,
    required this.onDone,
  });

  final Rect page;
  final Rect? left;
  final Widget? leaving, leavingLeft;
  final RiffleTiming? timing;
  final bool mirrored;
  final VoidCallback onDone;

  static const fade = Duration(milliseconds: 150);

  @override
  State<PageRiffle> createState() => _PageRiffleState();
}

class _PageRiffleState extends State<PageRiffle> with SingleTickerProviderStateMixin {
  late final RiffleTiming _timing =
      widget.timing ?? (widget.left == null ? RiffleTiming.single : RiffleTiming.landscape);
  late final AnimationController _run = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });
  bool _started = false, _still = false;
  ui.Image? _front, _back;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _still = reduceMotion(context);
    if (!_still) {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final scale = PaperScale.of(context);
      final spread = widget.left != null;
      _front = _blank(spread ? PageSide.right : widget.mirrored ? PageSide.left : PageSide.single, widget.page.size, dpr, scale, tabs: widget.mirrored);
      _back = spread ? _blank(PageSide.left, widget.left!.size, dpr, scale) : null;
    }
    _run
      ..duration = _still ? PageRiffle.fade : _timing.length
      ..forward();
  }

  static ui.Image _blank(PageSide side, Size size, double dpr, double textScale, {bool tabs = false}) {
    final m = RuleMetrics.forPage(size, spiralEdge: tabs || side != PageSide.left, textScale: textScale);
    final recorder = ui.PictureRecorder();
    // A leaf in motion needs no more than two dots to a pixel.
    final k = math.min(dpr, 2.0);
    final canvas = Canvas(recorder)..scale(k);
    PaperPainter(side: side, marginX: m.marginX).paint(canvas, size);
    canvas.translate(0, m.lineSpacing * 0.5);
    RulesPainter(spacing: m.lineSpacing).paint(canvas, Size(size.width, size.height - m.lineSpacing * 1.6));
    final picture = recorder.endRecording();
    final image = picture.toImageSync((size.width * k).ceil(), (size.height * k).ceil());
    picture.dispose();
    return image;
  }

  @override
  void dispose() {
    _run.dispose();
    _front?.dispose();
    _back?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leaving = widget.leaving, leavingLeft = widget.left == null ? null : widget.leavingLeft;
    return AbsorbPointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Takes the taps, over the whole notebook.
          const Positioned.fill(child: ColoredBox(color: Color(0x00000000))),
          if (_still) ...[
            for (final (rect, old) in [(widget.page, leaving), (widget.left, leavingLeft)])
              if (old != null)
                Positioned.fromRect(
                  rect: rect!,
                  child: FadeTransition(opacity: ReverseAnimation(_run), child: RepaintBoundary(child: old)),
                ),
          ] else ...[
            if (leavingLeft != null)
              Positioned.fromRect(
                rect: widget.left!,
                child: AnimatedBuilder(
                  animation: _run,
                  child: RepaintBoundary(child: leavingLeft),
                  builder: (context, child) => Visibility(visible: _angle(_timing, 0, _run.value) < math.pi, child: child!),
                ),
              ),
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _Leaves(
                    run: _run,
                    timing: _timing,
                    page: widget.page,
                    left: widget.left,
                    front: _front!,
                    back: _back,
                    firstToo: leaving == null,
                    mirrored: widget.mirrored,
                  ),
                ),
              ),
            ),
            if (leaving != null)
              Positioned.fromRect(
                rect: widget.page,
                child: AnimatedBuilder(
                  animation: _run,
                  child: RepaintBoundary(child: leaving),
                  builder: (context, child) {
                    final a = _angle(_timing, 0, _run.value);
                    return Visibility(
                      visible: a < math.pi / 2,
                      child: Transform(
                        alignment: widget.mirrored ? Alignment.centerRight : Alignment.centerLeft,
                        transform: _tilt(widget.mirrored ? -a : a),
                        child: child,
                      ),
                    );
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// The turn of leaf [i] at [t] (0 to 1) of the whole: 0 flat on the right, π
/// flat on the left.
double _angle(RiffleTiming timing, int i, double t) {
  final s = timing.length.inMicroseconds / 1e6;
  return math.pi * Curves.easeInOut.transform(((t * s - timing.start(i)) / timing.leafSeconds).clamp(0.0, 1.0));
}

Matrix4 _tilt(double angle) => Matrix4.identity()
  ..setEntry(3, 2, 0.00042)
  ..rotateY(angle);

class _Leaves extends CustomPainter {
  _Leaves({
    required this.run,
    required this.timing,
    required this.page,
    required this.left,
    required this.front,
    required this.back,
    required this.firstToo,
    required this.mirrored,
  }) : super(repaint: run);

  final Animation<double> run;
  final RiffleTiming timing;
  final Rect page;
  final Rect? left;
  final ui.Image front;
  final ui.Image? back;

  /// The first leaf is blank too, and not somebody's page.
  final bool firstToo;
  final bool mirrored;

  static final _paper = Paint()..filterQuality = FilterQuality.low;

  void _leaf(Canvas canvas, ui.Image image, Rect rect, {double angle = 0, bool toRight = true}) {
    final from = Offset.zero & Size(image.width.toDouble(), image.height.toDouble());
    if (angle == 0) {
      canvas.drawImageRect(image, from, rect, _paper);
      return;
    }
    canvas.save();
    canvas.translate(toRight ? rect.left : rect.right, rect.center.dy);
    canvas.transform(_tilt(angle).storage);
    final to = Rect.fromLTWH(toRight ? 0 : -rect.width, -rect.height / 2, rect.width, rect.height);
    canvas.drawImageRect(image, from, to, _paper);
    // Away from the light.
    canvas.drawRect(to, Paint()..color = Color.fromRGBO(30, 24, 16, 0.2 * math.sin(angle).abs()));
    canvas.restore();
  }

  void _shadow(Canvas canvas, Rect on, double strength, {required bool fromLeft}) {
    if (strength <= 0) return;
    canvas.drawRect(
      on,
      Paint()
        ..shader = LinearGradient(
          begin: fromLeft ? Alignment.centerLeft : Alignment.centerRight,
          end: fromLeft ? Alignment.centerRight : Alignment.centerLeft,
          colors: [Color.fromRGBO(0, 0, 0, 0.18 * strength), const Color(0x00000000)],
        ).createShader(on),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = run.value;
    if (t >= 1) return;
    final n = timing.leaves;
    final angles = [for (var i = 0; i < n; i++) _angle(timing, i, t)];
    final lift = angles.map(math.sin).reduce(math.max);
    // Leaves that still lie there hide the new page; those that have landed
    // hide the left one.
    if (angles.any((a) => a == 0)) _leaf(canvas, front, page);
    _shadow(canvas, page, lift, fromLeft: !mirrored);
    final l = left;
    if (l != null) {
      if (angles.any((a) => a >= math.pi)) _leaf(canvas, back!, l);
      _shadow(canvas, l, lift, fromLeft: false);
    }
    for (var i = n - 1; i >= 0; i--) {
      if (angles[i] > 0 && angles[i] < math.pi / 2 && (i > 0 || firstToo)) {
        _leaf(canvas, front, page, angle: mirrored ? -angles[i] : angles[i], toRight: !mirrored);
      }
    }
    if (l == null) return;
    for (var i = 0; i < n; i++) {
      if (angles[i] >= math.pi / 2 && angles[i] < math.pi) {
        _leaf(canvas, back!, l, angle: angles[i] - math.pi, toRight: false);
      }
    }
  }

  @override
  bool shouldRepaint(_Leaves old) => old.page != page || old.left != left || !identical(old.front, front);
}
