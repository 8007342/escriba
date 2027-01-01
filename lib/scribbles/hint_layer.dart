/// The hints of one page as they lie on it: notes and a drawing that fade in
/// one after another, and the icons that bring them (`r3-scribble-flow` D3,
/// D5). Once they lie, nothing asks for frames.
library;

import 'package:flutter/widgets.dart';

import '../notebook_ui/raster_paint.dart';
import 'hint_flow.dart';
import 'hint_icons.dart';
import 'hint_plan.dart';
import 'library.dart';
import 'notes_layout.dart';
import 'painter.dart';
import 'spec.dart';

class HintLayer extends StatefulWidget {
  const HintLayer({super.key, required this.plan, required this.shown, required this.onMore, this.picture, this.reduceMotion = false});

  final HintPlan plan;
  final ScribbleHints shown;

  /// An icon was tapped.
  final VoidCallback onMore;

  /// The drawing of the missing word, which comes with the Low notes, as the
  /// only part of its page, and the library it is from.
  final (ScribbleSpec, ScribbleLibrary)? picture;
  final bool reduceMotion;

  /// How long one note takes, and how far apart two begin.
  static const each = Duration(milliseconds: 900), apart = Duration(milliseconds: 450);

  @override
  State<HintLayer> createState() => _HintLayerState();
}

class _HintLayerState extends State<HintLayer> with TickerProviderStateMixin {
  /// What comes with Low, and with Full.
  late final AnimationController _low = AnimationController(vsync: this), _full = AnimationController(vsync: this);
  final Map<(AnimationController, int), Animation<double>> _steps = {};

  bool get _isLow => widget.shown.index >= ScribbleHints.low.index;
  bool get _isFull => widget.shown == ScribbleHints.full;

  /// The notes, the picture, and the icon that leads on.
  int get _lows => widget.plan.low.length + (widget.picture == null ? 0 : 1) + 1;

  @override
  void initState() {
    super.initState();
    // Here already when the page is opened (again): they do not come twice.
    _low.value = _isLow ? 1 : 0;
    _full.value = _isFull ? 1 : 0;
  }

  @override
  void didUpdateWidget(HintLayer old) {
    super.didUpdateWidget(old);
    if (!identical(old.plan, widget.plan)) _steps.clear();
    final wasLow = old.shown.index >= ScribbleHints.low.index, wasFull = old.shown == ScribbleHints.full;
    // The next scribble: as it starts.
    if (!identical(old.plan, widget.plan)) {
      _low.value = _isLow ? 1 : 0;
      _full.value = _isFull ? 1 : 0;
      return;
    }
    if (_isLow != wasLow) _run(_low, _isLow, _lows);
    if (_isFull != wasFull) _run(_full, _isFull, widget.plan.more.length);
  }

  void _run(AnimationController c, bool come, int n) {
    if (!come || n == 0 || widget.reduceMotion) {
      c.value = come ? 1 : 0;
      return;
    }
    _steps.removeWhere((k, _) => identical(k.$1, c));
    c
      ..duration = HintLayer.each + HintLayer.apart * (n - 1)
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _low.dispose();
    _full.dispose();
    super.dispose();
  }

  Animation<double> _step(AnimationController c, int i, int n) => _steps[(c, i)] ??= () {
    final all = HintLayer.each + HintLayer.apart * (n - 1);
    double at(Duration d) => (d.inMicroseconds / all.inMicroseconds).clamp(0.0, 1.0);
    final from = HintLayer.apart * i;
    return CurveTween(curve: Interval(at(from), at(from + HintLayer.each), curve: Curves.easeInOut)).animate(c);
  }();

  Widget _still(Turned place, Animation<double> opacity, CustomPainter Function(Offset origin) painter) {
    // A strike or a ring reaches a little over the edge.
    final r = place.bounds.inflate(6);
    return Positioned.fromRect(
      rect: r,
      child: IgnorePointer(
        child: FadeTransition(opacity: opacity, child: RasterizedPaint(painter: painter(r.topLeft))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan, picture = widget.picture;
    final notes = [if (_isLow) ...plan.low, if (_isFull) ...plan.more];
    final lows = _lows;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (notes.isNotEmpty)
          Positioned.fill(
            key: const Key('scribble-notes'),
            child: Semantics(
              label: [for (final n in notes) n.note.spoken].join('. '),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (i, n) in plan.low.indexed) _still(n.place, _step(_low, i, lows), (o) => NotePainter(n, o)),
                  if (_isFull)
                    for (final (i, n) in plan.more.indexed) _still(n.place, _step(_full, i, plan.more.length), (o) => NotePainter(n, o)),
                ],
              ),
            ),
          ),
        if (_isLow && picture != null)
          _still(picture.$1.parts.single.place, _step(_low, plan.low.length, lows), (o) => _PicturePainter(picture.$1, picture.$2, o)),
        for (final icon in plan.icons)
          Positioned.fromRect(
            key: ValueKey(icon),
            rect: icon.place.bounds,
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: widget.reduceMotion ? 0 : 350),
              child: widget.shown == (icon.toFull ? ScribbleHints.low : ScribbleHints.off)
                  ? FadeTransition(
                      opacity: icon.toFull ? _step(_low, lows - 1, lows) : kAlwaysCompleteAnimation,
                      child: _Icon(icon, onTap: widget.onMore),
                    )
                  : const SizedBox.expand(),
            ),
          ),
      ],
    );
  }
}

class _PicturePainter extends CustomPainter {
  const _PicturePainter(this.spec, this.library, this.origin);

  final ScribbleSpec spec;
  final ScribbleLibrary library;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(-origin.dx, -origin.dy);
    ScribblePainter(spec, library).paint(canvas, spec.size);
  }

  @override
  bool shouldRepaint(_PicturePainter old) => !identical(old.spec, spec) || old.origin != origin;
}

class _Icon extends StatelessWidget {
  const _Icon(this.icon, {required this.onTap});

  final PlacedIcon icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    key: Key(icon.toFull ? 'hint-icon-full' : 'hint-icon-${icon.doodle.name}'),
    button: true,
    label: icon.toFull ? 'show all hints' : 'show a few hints',
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: RasterizedPaint(painter: HintIconPainter(icon.doodle, icon.seed)),
    ),
  );
}
