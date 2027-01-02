/// The first page of a new notebook: an axolotl to draw, which shows without
/// a word how the app works (`r4-axolotl/design.md` D3).
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../axolotl/alive.dart';
import '../../axolotl/axolotl_ink.dart';
import '../../axolotl/figure.dart';
import '../../axolotl/first_launch.dart';
import '../../axolotl/judge.dart';
import '../../axolotl/tells.dart';
import '../../axolotl/words.dart';
import '../../ink/ink_surface.dart' show GuideKind, InkSurface;
import '../../ink/model.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'card/erased_ink.dart';
import 'card/rail.dart';
import 'card/rail_icons.dart';
import 'stroke_demo.dart';

/// Where the box and its icons lie on the page.
@immutable
class HelloLayout {
  const HelloLayout._(this.box, this.rail, this.railBelow);

  factory HelloLayout.of(Size page, RuleMetrics m, {required bool leftHanded}) {
    final l = m.lineSpacing, left = m.marginX + 10, right = page.width - 10;
    final low = page.height < 15 * l;
    final below = !low && right - left < 320;
    final top = (low ? 0.3 : page.width > page.height * 0.62 ? 2.5 : 3.5) * l;
    const gap = 12.0;
    final wide = right - left - (below ? 0 : _tap + gap);
    final high = page.height - top - (below ? _tap + gap : 0) - (low ? 0.2 : 3) * l;
    final side = math.max(80.0, math.min(math.min(wide, high), 400.0));
    final start = left + (right - left - side - (below ? 0 : _tap + gap)) / 2;
    final box = Rect.fromLTWH(start + (leftHanded && !below ? _tap + gap : 0), top, side, side);
    return HelloLayout._(
      box,
      below
          ? Rect.fromLTWH(box.center.dx - _tap * 1.5 - 8, box.bottom + gap, _tap * 3 + 16, _tap)
          // Clear of the way past, in the page's corner.
          : Rect.fromLTWH(leftHanded ? box.left - gap - _tap : box.right + gap, math.max(box.top, _tap + 4), _tap, math.min(side, _tap * 3 + 16)),
      below,
    );
  }

  static const double _tap = 44;

  final Rect box, rail;

  /// The icons lie under the box: a phone held upright.
  final bool railBelow;
}

class HelloPage extends StatelessWidget {
  const HelloPage({super.key, required this.hello, required this.vm, required this.side});

  final FirstLaunch hello;
  final PracticeViewModel vm;
  final PageSide side;

  @override
  Widget build(BuildContext context) => side == PageSide.left
      ? _Figure(hello: hello, pen: vm.quickSettings.pen)
      : HelloDrawing(key: const Key('hello-drawing'), hello: hello, vm: vm, portrait: side == PageSide.single);
}

/// The left page: what is to be drawn, in ink. It blinks once as the book
/// lies open.
class _Figure extends StatelessWidget {
  const _Figure({required this.hello, required this.pen});

  final FirstLaunch hello;
  final PenSettings pen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final m = RulesScope.of(context);
      final box = HelloLayout.of(c.biggest, m, leftHanded: false).box;
      return RuledSheet(
        child: Semantics(
          label: HelloWords.of(hello.language).figure,
          image: true,
          child: ValueListenableBuilder(
            valueListenable: hello.shown,
            builder: (context, shown, _) => _Greeting(box: box, pen: pen, awake: shown),
          ),
        ),
      );
    },
  );
}

/// The figure in ink, still until [awake], then blinking once.
class _Greeting extends StatefulWidget {
  const _Greeting({required this.box, required this.pen, required this.awake});

  final Rect box;
  final PenSettings pen;
  final bool awake;

  @override
  State<_Greeting> createState() => _GreetingState();
}

class _GreetingState extends State<_Greeting> {
  late List<InkStroke> _strokes = writtenInto(widget.box);

  @override
  void didUpdateWidget(_Greeting oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.box != widget.box) _strokes = writtenInto(widget.box);
  }

  @override
  Widget build(BuildContext context) {
    final brush = axolotlBrush(widget.pen, widget.box.width);
    return widget.awake
        ? AliveAxolotl(strokes: _strokes, brush: brush, blinkOnly: true)
        : CustomPaint(painter: AxolotlWriting(_strokes, brush), size: Size.infinite);
  }
}

/// What the page is doing.
enum HelloStep {
  /// The cover is still turning, or the axolotl blinks.
  hello,

  /// The red strokes play, or have played.
  watch,

  /// The learner draws.
  draw,

  /// It is accepted, and alive.
  alive,
}

class HelloDrawing extends StatefulWidget {
  const HelloDrawing({super.key, required this.hello, required this.vm, required this.portrait});

  final FirstLaunch hello;
  final PracticeViewModel vm;

  /// The only page: the figure greets in the box itself.
  final bool portrait;

  /// The greeting; the rest after which a drawing with everything, or with
  /// enough, is taken; after which the missing parts are shown; and before
  /// the strokes play again for someone who only looks.
  static const Duration greeting = Duration(milliseconds: 1100),
      whenDone = Duration(milliseconds: 800),
      whenEnough = Duration(milliseconds: 2600),
      helpAfter = Duration(milliseconds: 4500),
      playAgain = Duration(seconds: 6);

  static const Duration perStroke = Duration(milliseconds: 950);

  @override
  State<HelloDrawing> createState() => HelloDrawingState();
}

class HelloDrawingState extends State<HelloDrawing> {
  final InkController ink = InkController();
  final PalmWatch _palm = PalmWatch();
  Timer? _timer;

  HelloStep get step => _step;
  HelloStep _step = HelloStep.hello;

  /// Times the strokes had to be shown again after ink.
  int get helps => _helps;
  int _helps = 0;
  int _plays = 0;

  /// The red strokes there now (null: none; empty is not used), counted up
  /// with every play.
  Set<AxolotlPart>? _red;
  int _run = 0;
  AutoCheckView? _pending;

  /// A mess on its way out.
  List<InkStroke> _going = const [];
  List<InkStroke> _own = const [];
  LessonFrame? _frame;

  HelloWords get _words => HelloWords.of(widget.hello.language);

  @override
  void initState() {
    super.initState();
    ink.onEvent = _inked;
    widget.hello.shown.addListener(_shown);
    if (widget.hello.shown.value) WidgetsBinding.instance.addPostFrameCallback((_) => _shown());
  }

  @override
  void dispose() {
    widget.hello.shown.removeListener(_shown);
    _timer?.cancel();
    ink.dispose();
    super.dispose();
  }

  void _after(Duration d, VoidCallback then) {
    _timer?.cancel();
    _timer = Timer(d, () => mounted ? then() : null);
  }

  void _shown() {
    if (!mounted) return;
    if (!widget.hello.shown.value) return _timer?.cancel();
    if (_step != HelloStep.hello) return;
    setState(() {});
    _after(reduceMotion(context) ? const Duration(milliseconds: 400) : HelloDrawing.greeting, () => _play(null));
  }

  /// Plays the strokes of [parts] (null: all).
  void _play(Set<AxolotlPart>? parts) {
    setState(() {
      if (_step == HelloStep.hello) _step = HelloStep.watch;
      _red = parts == null || parts.isEmpty ? {...AxolotlPart.values} : parts;
      _run++;
    });
    // Someone who only looks sees them three times; then the page is quiet.
    if (ink.inkStrokes.isEmpty && ++_plays < 3) {
      _after(HelloDrawing.perStroke * _red!.length + HelloDrawing.playAgain, () => _play(null));
    } else {
      _timer?.cancel();
    }
  }

  /// The eye: the strokes again, all of them.
  void playAgain() {
    _pendingOff();
    _plays = 3;
    _play(null);
  }

  void _pendingOff() {
    if (_pending != null) setState(() => _pending = null);
  }

  void _inked(InkEvent e) {
    if (_step == HelloStep.alive) return;
    switch (e) {
      case InkEvent.penDown:
        _timer?.cancel();
        _palm.penDown();
        widget.hello.begin();
        setState(() {
          _step = HelloStep.draw;
          _red = null;
          _pending = null;
          _going = const [];
        });
      case InkEvent.hover:
        // The pen is on its way: nothing is taken or shown meanwhile.
        if (_pending != null) _rested();
      default:
        _rested();
    }
  }

  List<List<Offset>> _drawn() => [for (final s in ink.inkStrokes) [for (final p in s.samples) Offset(p.x, p.y)]];

  AxolotlLook _look() => lookAt(_drawn(), relaxed: _helps >= 2);

  /// The pen was lifted, or ink was rubbed out.
  void _rested() {
    if (ink.inkStrokes.isEmpty) {
      _pendingOff();
      _plays = 2;
      return _after(HelloDrawing.helpAfter, () => _play(null));
    }
    final look = _look();
    if (look.passes) {
      final wait = look.state == DrawingState.done ? HelloDrawing.whenDone : HelloDrawing.whenEnough;
      setState(() => _pending = AutoCheckView(since: clock.now(), wait: wait));
      _after(wait, _accept);
    } else {
      _pendingOff();
      _after(HelloDrawing.helpAfter, _help);
    }
  }

  /// The tick.
  void check() {
    if (ink.inkStrokes.isEmpty || _step == HelloStep.alive) return;
    _look().passes ? _accept() : _help();
  }

  /// Not yet: what is missing is shown again. Nothing is marked wrong.
  void _help() {
    final look = _look();
    _helps++;
    _say(_words.missing);
    if (look.state == DrawingState.mess) {
      final gone = ink.inkStrokes;
      ink.clear();
      _timer?.cancel();
      _going = gone;
    }
    _pendingOff();
    _play(look.state == DrawingState.mess ? null : look.missing);
  }

  void _accept() {
    _timer?.cancel();
    setState(() {
      _pending = null;
      _red = null;
      _step = HelloStep.alive;
      _own = ink.inkStrokes;
    });
    _say(_words.done);
  }

  void _say(String text) => SemanticsService.sendAnnouncement(View.of(context), text, Directionality.of(context));

  /// On to the first card: with the axolotl when it is drawn.
  void _goOn() {
    final f = _frame;
    if (_step != HelloStep.alive || f == null) return widget.hello.passBy();
    widget.hello.drawn([
      for (final s in _own) _thin([for (final p in s.samples) Offset((p.x - f.left) / f.width, (p.y - f.top) / f.height)]),
    ], DrawingTells.of(_own, side: f.width, palm: _palm));
  }

  static List<Offset> _thin(List<Offset> s) {
    final out = <Offset>[];
    for (final (i, p) in s.indexed) {
      if (out.isEmpty || i == s.length - 1 || (p - out.last).distance > 0.012) out.add(p);
    }
    return out;
  }

  void _pointer(PointerEvent e) {
    final pen = e.kind == PointerDeviceKind.stylus || e.kind == PointerDeviceKind.invertedStylus;
    if (pen) {
      if (e is PointerMoveEvent) _palm.pen(e.localPosition);
    } else if (e.kind == PointerDeviceKind.touch) {
      _palm.palm(e.pointer, e is PointerUpEvent || e is PointerCancelEvent ? null : e.localPosition);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context), pen = widget.vm.quickSettings.pen;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _pointer,
      onPointerMove: _pointer,
      onPointerUp: _pointer,
      onPointerCancel: _pointer,
      child: LayoutBuilder(
        builder: (context, c) {
          final layout = HelloLayout.of(c.biggest, m, leftHanded: pen.leftHanded);
          return RuledSheet(
            clearings: [RuleClearing(layout.box.inflate(6))],
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // The whole page takes the pen: who is new to it goes astray.
                Positioned.fill(child: _paper(context, layout, c.biggest, pen)),
                Positioned.fromRect(rect: layout.rail, child: _rail(layout)),
                BringBack.beside(layout.box, ink: ink, marginX: m.marginX),
                Positioned(
                  top: 0,
                  left: pen.leftHanded ? m.marginX + 2 : null,
                  right: pen.leftHanded ? null : 2,
                  child: Semantics(
                    sortKey: const OrdinalSortKey(-1),
                    child: RailButton(
                      id: 'hello-go-on',
                      label: _words.goOn,
                      icon: RailIcon.arrow,
                      color: _helps >= 2 || _step == HelloStep.alive ? NotebookPalette.ink : NotebookPalette.pencil.withValues(alpha: 0.6),
                      onTap: _goOn,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _paper(BuildContext context, HelloLayout layout, Size page, PenSettings pen) {
    final box = layout.box, still = reduceMotion(context);
    final frame = _frame = LessonFrame(left: box.left, top: box.top, width: box.width, height: box.height, baselineY: box.bottom, unit: box.height * axolotlEm);
    final brush = axolotlBrush(pen, box.width);
    final alive = _step == HelloStep.alive, hello = _step == HelloStep.hello;
    Duration fade(int ms) => Duration(milliseconds: still ? 0 : ms);
    final red = _red;
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: RepaintBoundary(
            child: AnimatedOpacity(
              opacity: alive ? 0.25 : 1,
              duration: fade(400),
              child: CustomPaint(painter: _BoxPainter(box)),
            ),
          ),
        ),
        // The model, in the faint grey of every card.
        IgnorePointer(
          child: RepaintBoundary(
            child: AnimatedOpacity(
              key: const Key('hello-model'),
              opacity: alive || hello && widget.portrait ? 0 : 1,
              duration: fade(alive ? 250 : 500),
              child: CustomPaint(painter: _ModelPainter(box)),
            ),
          ),
        ),
        if (widget.portrait)
          IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedOpacity(
                opacity: hello ? 1 : 0,
                duration: fade(500),
                child: _Greeting(box: box, pen: pen, awake: widget.hello.shown.value && _step == HelloStep.hello || _run > 0 && !hello),
              ),
            ),
          ),
        AbsorbPointer(
          absorbing: alive,
          child: Opacity(
            opacity: alive ? 0 : 1,
            child: InkSurface(
              controller: ink,
              brush: brush,
              guide: GuideKind.none,
              frame: frame,
              semanticsLabel: _words.draw,
              semanticsIdentifier: 'hello-box',
            ),
          ),
        ),
        if (_going.isNotEmpty)
          IgnorePointer(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_helps),
              tween: Tween(begin: 1, end: 0),
              duration: fade(600),
              builder: (context, v, child) => Opacity(opacity: v, child: child),
              child: CustomPaint(painter: AxolotlWriting(_going, brush)),
            ),
          ),
        IgnorePointer(
          child: AnimatedSwitcher(
            duration: fade(150),
            layoutBuilder: (now, before) => Stack(fit: StackFit.expand, children: [...before, ?now]),
            child: red == null
                ? const SizedBox.expand(key: ValueKey(0))
                : () {
                    final d = axolotlDemo(box, red);
                    return StrokeOrderDemo(key: ValueKey(_run), demo: d.demo, box: d.box, perStroke: HelloDrawing.perStroke);
                  }(),
          ),
        ),
        if (alive) ...[
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: _goOn,
            child: AliveAxolotl(key: const Key('hello-alive'), strokes: _own, brush: brush, onDone: _goOn),
          ),
          Positioned(
            left: pen.leftHanded ? box.right - 34 : box.left - 14,
            top: box.top - 16,
            child: const IgnorePointer(child: PenMark(key: Key('hello-tick'), correct: true, size: 52)),
          ),
        ],
      ],
    );
  }

  Widget _rail(HelloLayout layout) {
    final alive = _step == HelloStep.alive;
    return ListenableBuilder(
      listenable: ink,
      builder: (context, _) {
        final has = ink.inkStrokes.isNotEmpty;
        Widget quiet(bool there, Widget child) => AnimatedOpacity(
          opacity: there ? 1 : 0,
          duration: Duration(milliseconds: reduceMotion(context) ? 0 : 300),
          child: IgnorePointer(ignoring: !there, child: ExcludeSemantics(excluding: !there, child: child)),
        );
        return Flex(
          direction: layout.railBelow ? Axis.horizontal : Axis.vertical,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            quiet(
              has && !alive,
              PendingCheckArc(
                pending: _pending,
                child: RailButton(id: 'hello-check', label: _words.check, icon: RailIcon.tick, color: NotebookPalette.ink, onTap: check),
              ),
            ),
            quiet(has && !alive, RailButton(id: 'hello-erase', label: _words.erase, icon: RailIcon.eraser, onTap: ink.clear)),
            quiet(
              _run > 0 && !alive,
              RailButton(
                id: 'hello-strokes',
                label: _words.again,
                icon: _red == null ? RailIcon.openEye : RailIcon.pencil,
                color: _red == null ? NotebookPalette.pencil : NotebookPalette.redPen,
                onTap: playAgain,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BoxPainter extends CustomPainter {
  _BoxPainter(this.box);

  final Rect box;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    box,
    Paint()
      ..color = const Color(0x553E6FB0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );

  @override
  bool shouldRepaint(_BoxPainter old) => old.box != box;
}

/// The grey model to draw over.
class _ModelPainter extends CustomPainter {
  _ModelPainter(this.box);

  final Rect box;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = const Color(0xFFCFCFCD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = box.width * 0.024
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    for (final s in axolotlStrokes) {
      path.addPolygon([for (final p in s) box.topLeft + Offset(p.dx * box.width, p.dy * box.height)], false);
    }
    canvas.drawPath(path, pen);
  }

  @override
  bool shouldRepaint(_ModelPainter old) => old.box != box;
}
