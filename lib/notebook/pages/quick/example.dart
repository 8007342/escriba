import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/section.dart' show PracticeLeaf;
import '../../../app/view_models.dart' hide MasteryState;
import '../../../axolotl/axolotl_ink.dart';
import '../../../axolotl/figure.dart';
import '../../../grading/completion.dart' show CheckPace, Completeness, CompletionTiming, GapEstimator, GapGroup;
import '../../../learning/learning.dart' show MasteryState;
import '../../../learning/hint_timing.dart';
import '../../../notebook_ui/drawn_icons.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../../../notebook_ui/rabbit.dart';
import '../../../scribbles/scribble_controller.dart';

/// What an example shows: the settings of its page, and the times they give.
@immutable
class ExampleSpec {
  const ExampleSpec({
    required this.leaf,
    required this.pen,
    this.size = WritingSize.auto,
    this.finger = false,
    this.checks = true,
    this.pace = CheckPaceOption.normal,
    this.cardGoes = true,
    this.scribbleGoes,
    this.hints = const HintPrefs(),
    this.notes,
    this.muted = false,
    this.rate = SpeechRateOption.normal,
  });

  factory ExampleSpec.of(PracticeViewModel vm, PracticeLeaf leaf) {
    final q = vm.quickSettings, c = vm.scribbles;
    return switch (leaf) {
      PracticeLeaf.hand => ExampleSpec(
        leaf: leaf,
        pen: q.pen,
        size: q.writingSize,
        finger: q.touchWriting,
      ),
      PracticeLeaf.pace => ExampleSpec(
        leaf: leaf,
        pen: q.pen,
        checks: q.autoCheck,
        pace: q.checkPace,
        cardGoes: q.autoAdvance,
        scribbleGoes: c?.nextScribble,
      ),
      PracticeLeaf.voice => ExampleSpec(leaf: leaf, pen: q.pen, muted: q.ttsMuted, rate: q.speechRate),
      PracticeLeaf.eye => ExampleSpec(leaf: leaf, pen: q.pen, hints: HintPrefs.of(vm.setting), notes: c?.hints),
      _ => ExampleSpec(leaf: leaf, pen: q.pen),
    };
  }

  /// The seconds before a check by itself, for who has just begun.
  static double waitOf(CheckPaceOption pace) =>
      const CompletionTiming().forClass(Completeness.plausible, GapEstimator.coldStartFor(GapGroup.memory)).inMilliseconds /
      1000 *
      CheckPace.values.byName(pace.name).factor;

  final PracticeLeaf leaf;
  final PenSettings pen;
  final WritingSize size;
  final bool finger, checks, cardGoes, muted;
  final CheckPaceOption pace;
  double get wait => waitOf(pace);

  /// Null: no Scribbles here.
  final NextScribble? scribbleGoes;
  final ScribbleHints? notes;
  final HintPrefs hints;
  final SpeechRateOption rate;

  /// How the rabbit waits for the check, and how it goes on.
  RabbitPose get waits => !checks
      ? RabbitPose.sit
      : switch (pace) {
          CheckPaceOption.quick => RabbitPose.dash,
          CheckPaceOption.normal => RabbitPose.hop,
          CheckPaceOption.patient => RabbitPose.sit,
        };
  RabbitPose get goesOn => switch (scribbleGoes) {
    NextScribble.fast => RabbitPose.dash,
    NextScribble.slow || NextScribble.off => RabbitPose.sit,
    null => cardGoes ? RabbitPose.hop : RabbitPose.sit,
  };

  // The steps of "pace", in seconds.
  static const written = 2.2;
  double get checked => written + (checks ? wait : 0.9);
  double get cardTurns => checked + 0.7;
  double get scribbleTurns => checked + (scribbleGoes?.wait?.inMilliseconds ?? 700) / 1000;

  // The steps of "help": those of a card with a letter still being learned.
  HintWaits get _waits => hintWaits(
    const HintInputs(state: MasteryState.learning, strokes: 4, characters: 1, known: 0.5, fullShown: 0, patience: Duration(milliseconds: 1800)),
  );
  double _s(Duration d) => d.inMilliseconds / 1000;
  double get flashAt => _s(_waits.blank) * hints.speed.waits;
  double get flashFor => _s(_waits.flash);
  double get shapeAt => flashAt + flashFor + _s(_waits.blankAgain) * hints.speed.waits;
  double get strokesAt => shapeAt + _s(_waits.fadeIn) + _s(_waits.full) * hints.speed.waits;

  // The steps of "voice".
  static const words = 4;
  double get perWord => switch (rate) {
    SpeechRateOption.slow => 0.95,
    SpeechRateOption.normal => 0.6,
    SpeechRateOption.brisk => 0.38,
  };

  /// How long it plays.
  double get length => switch (leaf) {
    PracticeLeaf.hand => written + 0.3,
    PracticeLeaf.pace => math.max(cardTurns, scribbleTurns) + 1,
    PracticeLeaf.voice => muted ? 0.6 : words * perWord + 0.5,
    PracticeLeaf.eye => switch (hints.progress) {
      HintProgress.tap => 0.6,
      HintProgress.glimpse => shapeAt,
      HintProgress.letter => shapeAt + 1.2,
      HintProgress.strokes => strokesAt + 2.4,
    },
    _ => 1.8,
  };

  Object get _all => (leaf, pen, size, finger, checks, pace, cardGoes, scribbleGoes, hints.speed, hints.progress, notes, muted, rate);

  @override
  bool operator ==(Object other) => other is ExampleSpec && other._all == _all;

  @override
  int get hashCode => _all.hashCode;
}

/// A tiny axolotl that shows what the settings of a page do (`r4-journeys`
/// D6), without a word. It plays once when the page opens and once after each
/// change, or on a tap, and then lies still. What a pen does is
/// `AxolotlSample`'s, on the page of the ink.
class MenuExample extends StatefulWidget {
  const MenuExample(this.spec, {super.key});

  final ExampleSpec spec;

  @override
  State<MenuExample> createState() => _MenuExampleState();
}

class _MenuExampleState extends State<MenuExample> with SingleTickerProviderStateMixin {
  late final AnimationController _play = AnimationController(vsync: this, value: 1);

  /// It waits for the page to lie, or for the circle to be drawn.
  double _lead = 0.9;

  /// What was changed last is about going on, so that is where the rabbit ends.
  bool _goingOn = false;
  bool _begun = false;

  void _start(double lead) {
    _lead = lead;
    if (reduceMotion(context)) {
      _play.value = 1;
      return;
    }
    _play
      ..duration = Duration(milliseconds: ((lead + widget.spec.length) * 1000).round())
      ..forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    _start(0.9);
  }

  @override
  void didUpdateWidget(MenuExample old) {
    super.didUpdateWidget(old);
    final a = old.spec, b = widget.spec;
    if (a == b) return;
    if (a.checks != b.checks || a.pace != b.pace) _goingOn = false;
    if (a.cardGoes != b.cardGoes || a.scribbleGoes != b.scribbleGoes) _goingOn = true;
    _start(0.3);
  }

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _start(0.1),
      child: RepaintBoundary(
        child: CustomPaint(
          key: const Key('menu-example'),
          size: Size.infinite,
          painter: ExamplePainter(widget.spec, _play, _lead, goingOn: _goingOn),
        ),
      ),
    ),
  );
}

class ExamplePainter extends CustomPainter {
  ExamplePainter(this.spec, this.play, this.lead, {this.goingOn = false}) : super(repaint: play);

  final ExampleSpec spec;
  final Animation<double> play;
  final double lead;
  final bool goingOn;

  @override
  void paint(Canvas canvas, Size size) {
    final t = play.value * (lead + spec.length) - lead;
    switch (spec.leaf) {
      case PracticeLeaf.hand:
        _hand(canvas, size, t);
      case PracticeLeaf.pace:
        _pace(canvas, size, t);
      case PracticeLeaf.voice:
        _voice(canvas, size, t);
      case PracticeLeaf.eye:
        _help(canvas, size, t);
      default:
        break;
    }
  }

  static double _step(double t, double from, double over) => ((t - from) / over).clamp(0.0, 1.0);

  /// The figure in the learner's own ink as far as [part], and where the pen is.
  Offset _figure(Canvas canvas, Rect r, double part) {
    final strokes = writtenInto(r), p = part.clamp(0.0, 1.0);
    AxolotlWriting(strokes, axolotlBrush(spec.pen, r.width), shown: p).paint(canvas, r.size);
    final all = [for (final s in strokes) ...s.samples], at = all[((all.length - 1) * p).round()];
    return Offset(at.x, at.y);
  }

  /// The figure in plain lines, as the model and its strokes are.
  void _lines(Canvas canvas, Rect r, double part, Paint paint) {
    var left = part.clamp(0.0, 1.0) * axolotlStrokes.fold(0, (n, s) => n + s.length);
    for (final s in axolotlStrokes) {
      if (left <= 0) return;
      final path = Path();
      for (final (i, q) in s.take(left.ceil()).indexed) {
        final x = r.left + q.dx * r.width, y = r.top + q.dy * r.height;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
      left -= s.length;
    }
  }

  void _box(Canvas canvas, Rect r) {
    canvas
      ..drawRect(r, Paint()..color = const Color(0xFFFFFFFF))
      ..drawPath(Hand.of('example').box(r, wobble: 0.6), penPaint(NotebookPalette.rule, width: 1.4))
      ..drawLine(Offset(r.left, r.top + r.height * 0.76), Offset(r.right, r.top + r.height * 0.76), penPaint(NotebookPalette.rule, width: 1));
  }

  void _icon(Canvas canvas, DrawnIcon icon, Offset at, double side, {bool mirrored = false, Color color = NotebookPalette.ink}) {
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    if (mirrored) canvas.scale(-1, 1);
    DrawnIconPainter(icon, color).paint(canvas, Size.square(side));
    canvas.restore();
  }

  // ------------------------------------------------------------------ hand

  /// The box in its size, and what may write in it, from its own side.
  void _hand(Canvas canvas, Size size, double t) {
    final h = math.min(size.height, size.width * 0.5), top = (size.height - h) / 2, left = spec.pen.leftHanded;
    final side = h * switch (spec.size) { WritingSize.small => 0.5, WritingSize.medium => 0.72, WritingSize.large => 1.0, WritingSize.auto => 0.86 };
    final tool = h * 0.4, x0 = left ? size.width - h : 0.0;
    final box = Rect.fromLTWH(x0 + (h - side) / 2, top + (h - side) / 2, side, side);
    _box(canvas, box);
    final part = t / ExampleSpec.written, at = _figure(canvas, box.deflate(side * 0.06), part);
    final writes = part > 0 && part < 1, k = left ? -1 : 1;
    // Where it lies when nobody writes.
    final rest = Offset(left ? x0 - h * 0.14 : x0 + h * 1.14, top + h * (spec.finger ? 0.08 : 0.3));
    _icon(canvas, DrawnIcon.pen, writes ? at + Offset(-k * tool * 0.15, -tool * 0.86) : rest, tool, mirrored: left);
    if (spec.finger) _icon(canvas, DrawnIcon.hand, Offset(rest.dx, top + h * 0.56), tool * 0.9, mirrored: left);
  }

  // ------------------------------------------------------------------ pace

  void _pace(Canvas canvas, Size size, double t) {
    // Below it all runs the rabbit.
    const lane = 0.46;
    final h = math.min(size.height / (1 + lane), size.width * 0.38), top = (size.height - h * (1 + lane)) / 2, left = spec.pen.leftHanded;
    final side = h * 0.94;
    final tick = h * 0.4, page = Size(h * 0.36, h * 0.45);
    final gap = math.min(h * 0.28, (size.width - h - tick - page.width) / 2);
    // A card is laid out the other way round for a left hand.
    final wide = h + tick + page.width + 2 * gap, x0 = left ? size.width - wide : 0.0;
    double x(double from, double w) => left ? x0 + wide - from - w : x0 + from;
    final box = Rect.fromLTWH(x(0, h) + (h - side) / 2, top + (h - side) / 2, side, side);
    _box(canvas, box);
    final part = t / ExampleSpec.written, at = _figure(canvas, box.deflate(side * 0.06), part);
    // The pen from its own side.
    if (part > 0 && part < 1) _icon(canvas, DrawnIcon.pen, at + Offset((left ? 1 : -1) * h * 0.055, -h * 0.31), h * 0.36, mirrored: left);
    _rabbit(
      canvas,
      [for (final p in [h * 0.5, h + gap + tick / 2, h + tick + 2 * gap + page.width / 2]) left ? x0 + wide - p : x0 + p],
      top + h * (1 + lane),
      h * 0.5,
      t,
    );

    // The wait, or a fingertip on the tick.
    final tickAt = Rect.fromLTWH(x(h + gap, tick), top + (h - tick) / 2, tick, tick);
    final done = t >= spec.checked, green = done ? FeedbackInk.green : NotebookPalette.pencil;
    canvas.drawPath(Hand.of('example tick').tick(tickAt.deflate(tick * 0.27)), penPaint(green, width: done ? 3 : 2));
    if (spec.checks) {
      final arc = _step(t, ExampleSpec.written, spec.wait);
      if (arc > 0) canvas.drawArc(tickAt.deflate(2), -math.pi / 2, 2 * math.pi * arc, false, penPaint(green, width: 1.8));
    } else {
      _tap(canvas, tickAt.center + Offset(0, tick * 0.2), tick, _step(t, ExampleSpec.written + 0.3, 0.6));
    }

    // The next card, and the next Scribble.
    final pages = [(spec.cardGoes, spec.cardTurns, false), if (spec.scribbleGoes case final n?) (n.wait != null, spec.scribbleTurns, true)];
    final all = pages.length * page.height + (pages.length - 1) * h * 0.1;
    for (final (i, (goes, turnsAt, scribble)) in pages.indexed) {
      final r = Rect.fromLTWH(x(h + tick + 2 * gap, page.width), top + (h - all) / 2 + i * (page.height + h * 0.1), page.width, page.height);
      _page(canvas, r, scribble: scribble);
      if (goes) {
        _turn(canvas, r, Curves.easeInOut.transform(_step(t, turnsAt, 0.7)));
      } else {
        _tap(canvas, r.center + Offset(0, r.height * 0.1), tick, done ? _step(t, spec.checked + 0.2, 0.5) : 0);
      }
    }
  }

  /// It goes from the box to the tick while the check waits, and, after a
  /// change of what comes next, on to the pages: dashing, hopping, or sitting
  /// there all the time. [stops]: its three places on the [ground].
  void _rabbit(Canvas canvas, List<double> stops, double ground, double side, double t) {
    final on = goingOn && t >= spec.checked;
    final pose = on ? spec.goesOn : spec.waits, from = stops[on ? 1 : 0], to = stops[on ? 2 : 1];
    final way = on
        ? _step(t, spec.checked, math.max(0.35, (spec.scribbleGoes == null ? spec.cardTurns : spec.scribbleTurns) - spec.checked))
        : _step(t, ExampleSpec.written, spec.wait);
    final sits = pose == RabbitPose.sit, hops = 3 * way, moves = way > 0 && way < 1;
    final high = pose == RabbitPose.hop && moves ? hopAt(hops - hops.floor()) : 0.0;
    final x = sits ? to : from + (to - from) * way;
    canvas
      ..save()
      ..translate(x, ground - side - high * side * 0.3);
    if (to < from) canvas.scale(-1, 1);
    canvas
      ..translate(-side / 2, 0)
      ..scale(side / 32);
    // It waits sitting until it goes.
    final shown = way == 0 ? RabbitPose.sit : pose;
    if (shown == RabbitPose.dash) paintWind(canvas, NotebookPalette.pencil);
    paintRabbit(canvas, shown, NotebookPalette.ink);
    canvas.restore();
  }

  /// The learner does it: a finger, and the ring of its tap.
  void _tap(Canvas canvas, Offset at, double side, double part) {
    _icon(canvas, DrawnIcon.hand, at + Offset(-side * 0.33, -side * 0.02), side * 0.75);
    if (part > 0) canvas.drawCircle(at + Offset(0, side * 0.06), side * (0.1 + 0.16 * part), penPaint(NotebookPalette.ink.withValues(alpha: 1 - 0.7 * part), width: 1.4));
  }

  void _page(Canvas canvas, Rect r, {required bool scribble}) {
    final hand = Hand.of('example page $scribble');
    canvas
      ..drawRect(r, Paint()..color = const Color(0xFFFFFFFF))
      ..drawPath(hand.box(r, wobble: 0.5), penPaint(NotebookPalette.ink, width: 1.3));
    final thin = penPaint(NotebookPalette.secondInk, width: 1.1);
    if (scribble) {
      // A scribbled star and a line of writing.
      final c = r.topLeft + Offset(r.width * 0.36, r.height * 0.34), p = Path();
      for (var i = 0; i <= 5; i++) {
        final q = c + Offset.fromDirection(-math.pi / 2 + i * 4 * math.pi / 5, r.width * 0.2);
        i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(p, thin);
      _squiggle(canvas, Offset(r.left + r.width * 0.18, r.top + r.height * 0.72), r.width * 0.6, thin);
    } else {
      canvas.drawRect(Rect.fromLTRB(r.left + r.width * 0.2, r.top + r.height * 0.32, r.left + r.width * 0.7, r.top + r.height * 0.72), thin);
    }
  }

  void _squiggle(Canvas canvas, Offset from, double width, Paint paint, [double high = 2.4]) {
    final p = Path()..moveTo(from.dx, from.dy), n = math.max(2, (width / (high * 3)).round()), w = width / n;
    for (var i = 0; i < n; i++) {
      p.relativeQuadraticBezierTo(w / 2, i.isEven ? -high * 2 : high * 2, w, 0);
    }
    canvas.drawPath(p, paint);
  }

  /// The page turns over its left edge as far as its corner stands up; that it
  /// went by itself is still seen in the end.
  void _turn(Canvas canvas, Rect r, double part) {
    if (part <= 0) return;
    final k = part < 0.5 ? part * 2 : 2 - part * 2, c = r.width * (0.42 + 0.5 * k);
    final a = Offset(r.right - c, r.bottom), b = Offset(r.right, r.bottom - c), fold = Offset(r.right - c * 0.92, r.bottom - c * 0.92);
    canvas
      ..drawPath(Path()..addPolygon([a, b, Offset(r.right + 1, r.bottom + 1)], true), Paint()..color = NotebookPalette.paper)
      ..drawPath(Path()..addPolygon([a, b, fold], true), Paint()..color = NotebookPalette.lime)
      ..drawPath(Path()..addPolygon([a, b, fold], true), penPaint(NotebookPalette.ink, width: 1.3));
  }

  // ------------------------------------------------------------------ help

  void _help(Canvas canvas, Size size, double t) {
    final h = math.min(size.height, size.width * 0.42), top = (size.height - h) / 2;
    final box = Rect.fromLTWH(0, top, h, h), figure = box.deflate(h * 0.07);
    _box(canvas, box);
    final p = spec.hints, over = play.isCompleted;
    double alpha = 0;
    if (p.upTo(HintProgress.glimpse)) {
      if (t >= spec.flashAt && t < spec.flashAt + spec.flashFor + 0.15) alpha = 0.5;
      // Its memory, so that the last picture tells it from "nothing".
      if (over && p.progress == HintProgress.glimpse) alpha = 0.16;
    }
    if (p.upTo(HintProgress.letter)) alpha = math.max(alpha, 0.5 * _step(t, spec.shapeAt, 0.9));
    if (alpha > 0) _lines(canvas, figure, 1, penPaint(NotebookPalette.pencil.withValues(alpha: alpha), width: h * 0.045));
    if (p.upTo(HintProgress.strokes)) _lines(canvas, figure, _step(t, spec.strokesAt, 2.2), penPaint(NotebookPalette.redPen, width: h * 0.022));
    if (p.progress == HintProgress.tap) _tap(canvas, box.center, h * 0.4, _step(t, 0, 0.6));

    // A Scribble as it opens.
    final notes = spec.notes;
    if (notes == null) return;
    final page = Rect.fromLTWH(h * 1.35, top + h * 0.06, math.min(h * 1.1, size.width - h * 1.35 - 2), h * 0.88);
    canvas
      ..drawRect(page, Paint()..color = const Color(0xFFFFFFFF))
      ..drawPath(Hand.of('example scribble').box(page, wobble: 0.6), penPaint(NotebookPalette.ink, width: 1.3));
    Offset on(double x, double y) => page.topLeft + Offset(x * page.width, y * page.height);
    final w = page.width;
    _squiggle(canvas, on(0.24, 0.5), w * 0.16, penPaint(NotebookPalette.ink, width: 1.6));
    canvas.drawRect(Rect.fromPoints(on(0.44, 0.4), on(0.62, 0.56)), penPaint(NotebookPalette.secondInk, width: 1.2));
    _squiggle(canvas, on(0.66, 0.5), w * 0.14, penPaint(NotebookPalette.ink, width: 1.6));
    const places = [(0.1, 0.18, 0.2), (0.66, 0.82, -0.15), (0.6, 0.16, -0.1), (0.08, 0.72, -0.2), (0.38, 0.84, 0.1), (0.36, 0.22, 0.1), (0.74, 0.3, 0.25)];
    const colours = [FeedbackInk.green, NotebookPalette.redPen, Color(0xFF7A5BC0)];
    for (final (i, (x, y, lean)) in places.take(switch (notes) { ScribbleHints.off => 0, ScribbleHints.low => 2, ScribbleHints.full => 7 }).indexed) {
      final q = on(x, y);
      canvas
        ..save()
        ..translate(q.dx, q.dy)
        ..rotate(lean);
      _squiggle(canvas, Offset.zero, w * 0.18, penPaint(colours[i % 3], width: 1.2), 1.7);
      canvas.restore();
    }
    // Without notes a drawing leads to them.
    if (notes == ScribbleHints.off) _icon(canvas, DrawnIcon.bulb, on(0.7, 0.08), h * 0.22);
  }

  // ----------------------------------------------------------------- voice

  void _voice(Canvas canvas, Size size, double t) {
    final h = math.min(size.height, size.width * 0.4), top = (size.height - h) / 2;
    final ink = penPaint(NotebookPalette.ink, width: h * 0.022);
    _lines(canvas, Rect.fromLTWH(0, top, h, h), 1, ink);
    final x0 = h * 1.08, mid = top + h * 0.56;
    if (spec.muted) {
      final p = Path(), hand = Hand.of('example muted');
      for (final (i, r) in const [0.06, 0.12, 0.18].indexed) {
        canvas.drawArc(Rect.fromCircle(center: Offset(x0, mid), radius: h * r * 1.2), -0.7, 1.4, false, penPaint(NotebookPalette.pencil.withValues(alpha: 0.7 - i * 0.15), width: 1.6));
      }
      hand.line(p, Offset(x0 - h * 0.05, mid + h * 0.24), Offset(x0 + h * 0.3, mid - h * 0.24), wobble: 1, overshoot: 1);
      canvas.drawPath(p, penPaint(NotebookPalette.redPen, width: 2.2));
      return;
    }
    final now = (t / spec.perWord).floor().clamp(-1, ExampleSpec.words);
    for (final (i, r) in const [0.06, 0.12, 0.18].indexed) {
      canvas.drawArc(Rect.fromCircle(center: Offset(x0, mid), radius: h * r * 1.2), -0.7, 1.4, false, penPaint(NotebookPalette.ink.withValues(alpha: 0.9 - i * 0.25), width: 1.6));
    }
    final from = x0 + h * 0.34, w = (size.width - from) / 2;
    for (var i = 0; i < ExampleSpec.words; i++) {
      final at = Offset(from + (i % 2) * w, mid + (i < 2 ? -h * 0.16 : h * 0.2)), long = math.min(w * 0.78, h * (i.isEven ? 0.5 : 0.62));
      // The marker goes along; in the end it lies on all that was read.
      if (i == now || now >= ExampleSpec.words) {
        canvas.drawPath(
          Hand.of('example word $i').swash(Rect.fromLTRB(at.dx - 4, at.dy - h * 0.1, at.dx + long + 4, at.dy + h * 0.09)),
          Paint()..color = NotebookPalette.yellow.withValues(alpha: i == now ? 0.9 : 0.45),
        );
      }
      _squiggle(canvas, at, long, penPaint(NotebookPalette.ink, width: 1.8), h * 0.024);
    }
  }

  @override
  bool shouldRepaint(ExamplePainter old) => old.spec != spec || old.lead != lead || old.goingOn != goingOn;
}
