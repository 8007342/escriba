/// What lies over the notebook for Scribbles: the pages that run past to the
/// next one and the corner that lifts once a scribble is right (`nf-scribbles`
/// D2, D7); and the worn label that sticks out of the notebook's top edge.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../app/section.dart';
import '../app/view_models.dart' show PenSettings;
import '../audio/riffle_sound.dart' show RiffleTiming;
import '../notebook/notebook.dart';
import '../notebook/page_riffle.dart';
import '../notebook/pages/scribble_page.dart' show cornerAtLeft, kCornerTap;
import '../notebook/paper_painter.dart';
import '../notebook_ui/notebook_ui.dart';
import 'scribble_controller.dart';
import 'share/postcard.dart' show WrittenScribble;
import 'share/share_scribble.dart';

/// Above the pages.
List<Widget> scribblesOver(NotebookLayout layout, NotebookState notebook) {
  final c = notebook.widget.viewModels.practice.scribbles;
  if (c == null) return const [];
  return [
    Positioned.fill(
      key: const Key('scribbles-over'),
      child: _Over(layout: layout, notebook: notebook, c: c, section: notebook.section, leaf: notebook.practiceLeaf),
    ),
  ];
}

class _Over extends StatefulWidget {
  const _Over({required this.layout, required this.notebook, required this.c, required this.section, required this.leaf});

  final NotebookLayout layout;
  final NotebookState notebook;
  final ScribbleController c;

  /// Where the notebook lies open.
  final Section section;
  final PracticeLeaf leaf;

  @override
  State<_Over> createState() => _OverState();
}

class _OverState extends State<_Over> {
  /// The run of pages now under way, and what lay there before.
  Key? _run;
  RiffleTiming _timing = RiffleTiming.next;
  List<ui.Image?> _before = const [];

  ScribbleController get c => widget.c;
  bool get _here => widget.section == Section.practice && widget.leaf == PracticeLeaf.scribble;

  @override
  void initState() {
    super.initState();
    c.onTurn = _turn;
    unawaited(
      c.loadIndex().then((_) {
        // It opened on a scribble, but no language learned has any now.
        if (mounted && _here && c.index != null && !c.offered) widget.notebook.goTo(Section.practice, flip: false);
      }),
    );
  }

  @override
  void dispose() {
    c.onTurn = null;
    _forget();
    super.dispose();
  }

  void _forget() {
    for (final i in _before) {
      i?.dispose();
    }
    _before = const [];
  }

  /// To the next one, by the corner or by itself.
  void _turn({required bool asked}) => _riffle(RiffleTiming.next, gesture: asked);

  void _riffle(RiffleTiming timing, {required bool gesture}) {
    if (_run != null || !mounted || !_here) return;
    final spread = widget.layout.landscape;
    final dpr = math.min(2.0, MediaQuery.devicePixelRatioOf(context));
    final still = reduceMotion(context);
    if (!still) {
      c.playRiffle(timing, gesture: gesture);
    } else if (gesture) {
      c.s.speechScheduler.unlockFromGesture();
    }
    setState(() {
      _forget();
      _before = [
        if (spread) widget.notebook.pictureOf(PageSide.left, dpr),
        widget.notebook.pictureOf(spread ? PageSide.right : PageSide.single, dpr),
      ];
      _timing = timing;
      _run = UniqueKey();
    });
    c
      ..covered = true
      ..next();

  }

  void _landed() {
    if (!mounted) return;
    setState(() {
      _run = null;
      _forget();
    });
    c.covered = false;
  }

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        Widget? picture(int i) =>
            i < 0 || i >= _before.length || _before[i] == null ? null : RawImage(image: _before[i], fit: BoxFit.fill);
        return Listener(
          behavior: HitTestBehavior.translucent,
          // A hand on the page: it stays.
          onPointerDown: (_) => c.holdTurn(),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (_here && _run == null && c.phase == ScribblePhase.right) ...[
                _corner(context),
                if (c.answer case final answer?) _share(answer),
              ],
              if (_run != null)
                Positioned.fill(
                  child: PageRiffle(
                    key: _run,
                    page: layout.pages.last,
                    left: layout.landscape ? layout.pages.first : null,
                    leaving: picture(_before.length - 1),
                    leavingLeft: picture(_before.length - 2),
                    timing: _timing,
                    mirrored: layout.mirrored,
                    onDone: _landed,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  PenSettings get _pen => widget.notebook.widget.viewModels.practice.quickSettings.pen;

  /// The page with the corner, and whether that is the left one.
  (Rect, bool) get _cornerPage {
    final layout = widget.layout;
    final atLeft = cornerAtLeft(leftHanded: _pen.leftHanded);
    return (atLeft ? layout.pages.first : layout.pages.last, atLeft);
  }

  /// Beside the corner once it is right (`r4-page` D6).
  Widget _share(ScribbleAnswer answer) {
    final (page, atLeft) = _cornerPage;
    final style = c.writing.style;
    return Positioned(
      left: atLeft ? page.left + kCornerTap : page.right - kCornerTap - ShareScribble.tap,
      top: page.bottom - ShareScribble.tap,
      child: ShareScribble(
        level: answer.level,
        scribble: WrittenScribble(
          sentence: answer.sentence,
          seed: answer.seed,
          template: answer.template,
          strokes: answer.strokes,
          frame: answer.frame,
          font: c.family,
          brush: _pen.brushOn(unit: answer.frame.unit, nibWidth: style.nibWidth, nibAngle: style.nibAngle),
        ),
        library: c.library!,
        languages: c.s.understood,
        onHold: (least) {
          if (least == null) c.sharing(open: true);
        },
        onClosed: () => c.sharing(open: false),
      ),
    );
  }

  /// The way on: the page's corner, lifted.
  Widget _corner(BuildContext context) {
    final (page, atLeft) = _cornerPage;
    final curl = page.width < 420 ? 44.0 : 56.0;
    return Positioned(
      key: const Key('scribble-corner'),
      left: atLeft ? page.left : page.right - kCornerTap,
      top: page.bottom - kCornerTap,
      width: kCornerTap,
      height: kCornerTap,
      child: Semantics(
        identifier: 'scribble-corner',
        button: true,
        label: 'turn to another scribble',
        onTap: () => _turn(asked: true),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () => _turn(asked: true),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: reduceMotion(context) ? 0 : 300),
            curve: Curves.easeOut,
            builder: (context, v, _) => CustomPaint(painter: CurlPainter(curl * v, atLeft: atLeft)),
          ),
        ),
      ),
    );
  }
}

/// The bottom corner of a page curled up by [curl], with the next page's
/// paper beneath.
class CurlPainter extends CustomPainter {
  const CurlPainter(this.curl, {this.atLeft = false});

  final double curl;
  final bool atLeft;

  @override
  void paint(Canvas canvas, Size size) {
    if (curl < 1) return;
    if (atLeft) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final w = size.width, h = size.height;
    final a = Offset(w - curl, h), b = Offset(w, h - curl);
    canvas.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(w - curl * 0.42, h - curl * 0.42, b.dx, b.dy)
        ..lineTo(w, h)
        ..close(),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(NotebookPalette.paper, const Color(0xFF6B5D45), 0.45)!, NotebookPalette.paper],
        ).createShader(Rect.fromPoints(Offset(w - curl * 0.6, h - curl * 0.6), Offset(w, h))),
    );
    final tip = Offset(w - curl * 0.8, h - curl * 0.8);
    final flap = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(w - curl * 0.95, h - curl * 0.28, tip.dx, tip.dy)
      ..quadraticBezierTo(w - curl * 0.28, h - curl * 0.95, b.dx, b.dy)
      ..quadraticBezierTo(w - curl * 0.42, h - curl * 0.42, a.dx, a.dy)
      ..close();
    canvas
      ..drawPath(
        flap.shift(const Offset(-1.5, -1)),
        Paint()
          ..color = const Color(0x33201810)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawPath(
        flap,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFDF8), Color(0xFFEFEADF), Color(0xFFD8D1C2)],
            stops: [0, 0.5, 1],
          ).createShader(Rect.fromPoints(tip, Offset(w - curl * 0.4, h - curl * 0.4))),
      )
      ..drawPath(flap, penPaint(const Color(0x40503C28), width: 0.8));
  }

  @override
  bool shouldRepaint(CurlPainter old) => old.curl != curl || old.atLeft != atLeft;
}

/// "scribbles" in black felt pen on a label the notebook has had for years:
/// a strip of yellowed masking tape, torn and creased, with a coffee ring, an
/// old swash of highlighter and a newer bit of tape that keeps it on.
class ScribblesLabelPainter extends CustomPainter {
  const ScribblesLabelPainter({this.open = false, this.under = 10});

  /// Its page is open: the highlighter is fresh.
  final bool open;

  /// Pixels tucked under the page.
  final double under;

  static const _word = 'sCriBbLes';

  /// Of each letter: its size, its drop and its turn.
  static const _hand = [
    (1.02, 0.02, -0.06), (0.86, -0.02, 0.05), (1.08, 0.03, -0.04), (1.0, -0.03, 0.06), (0.9, 0.02, -0.05), //
    (1.04, 0.0, 0.04), (0.84, 0.03, -0.07), (1.1, 0.0, 0.05), (1.04, 0.1, 0.2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height - under;
    final rough = math.Random(5);
    double r(double a) => rough.nextDouble() * a;
    // Askew: the left end stands higher. The foot is under the page.
    final tl = Offset(w * 0.012, h * 0.03), tr = Offset(w * 0.985, h * 0.13);
    final foot = size.height + 2;
    final tape = Path()..moveTo(tl.dx, tl.dy + 3);
    const nicks = 22;
    for (var i = 0; i <= nicks; i++) {
      final p = Offset.lerp(tl, tr, i / nicks)!;
      // A long tear near the right end.
      final tear = i == 17 ? h * 0.13 : 0.0;
      tape.lineTo(p.dx + r(1.4), p.dy + r(1.7) + tear);
    }
    // Torn ends, ragged like masking tape.
    const teeth = 9;
    for (var i = 1; i <= teeth; i++) {
      tape.lineTo(tr.dx + w * 0.006 - (i.isOdd ? 0 : 3.2) - r(2), tr.dy + (foot - tr.dy) * i / teeth);
    }
    for (var i = teeth; i > 0; i--) {
      tape.lineTo(tl.dx + (i.isOdd ? 0 : 3.0) + r(2.2), tl.dy + (foot - tl.dy) * i / teeth);
    }
    tape.close();
    final all = Rect.fromLTRB(0, 0, w, foot);
    canvas
      ..drawShadow(tape, const Color(0xFF000000), open ? 4.5 : 3, false)
      ..drawPath(
        tape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF1DFAE), Color(0xFFF8ECC8), Color(0xFFEBD49C), Color(0xFFD9BC7E)],
            stops: [0, 0.35, 0.72, 1],
          ).createShader(all),
      )
      ..save()
      ..clipPath(tape);
    // The crepe of the tape.
    final crepe = Paint()
      ..color = const Color(0x1A7A5522)
      ..strokeWidth = 0.8;
    for (var x = 0.0; x < w; x += 2.4 + r(2.4)) {
      canvas.drawLine(Offset(x, 0), Offset(x + r(2) - 1, foot), crepe);
    }
    // Years of highlighter: an old pale swash, a later one across it.
    final lime = Paint()..blendMode = BlendMode.multiply;
    canvas
      ..drawPath(
        Hand.of('scribbles').swash(Rect.fromLTRB(w * 0.05, h * 0.34, w * 0.93, h * 0.92)),
        lime..color = NotebookPalette.lime.withValues(alpha: open ? 0.95 : 0.6),
      )
      ..drawPath(
        Hand.of('scribbles-again').swash(Rect.fromLTRB(w * 0.09, h * 0.62, w * 0.7, h * 0.98)),
        lime..color = NotebookPalette.lime.withValues(alpha: open ? 0.7 : 0.45),
      );
    // The ring of a cup, and drops beside it.
    final ring = Offset(w * 0.86, h * 0.98), cup = h * 0.5;
    canvas
      ..drawArc(Rect.fromCircle(center: ring, radius: cup), 2.6, 3.6, false, penPaint(const Color(0x3D6B3F14), width: h * 0.05))
      ..drawArc(Rect.fromCircle(center: ring, radius: cup * 1.04), 3.1, 2.1, false, penPaint(const Color(0x4A5A320E), width: 1))
      ..drawCircle(Offset(w * 0.67, h * 0.17), h * 0.022, Paint()..color = const Color(0x4A5A320E))
      ..drawCircle(Offset(w * 0.7, h * 0.23), h * 0.013, Paint()..color = const Color(0x4A5A320E));
    // Creases, dark on one side and light on the other, and a grubby edge.
    for (final (a, b) in [
      (Offset(w * 0.3, 0), Offset(w * 0.24, foot)),
      (Offset(w * 0.0, h * 0.3), Offset(w * 0.13, 0)),
      (Offset(w * 0.77, h * 0.08), Offset(w * 0.82, foot)),
    ]) {
      canvas
        ..drawLine(a, b, penPaint(const Color(0x3A6A4A1E), width: 0.9))
        ..drawLine(a.translate(1.2, 0.4), b.translate(1.2, 0.4), penPaint(const Color(0x88FFFBEE), width: 0.9));
    }
    canvas
      ..drawPath(
        tape,
        penPaint(const Color(0x557A5522), width: h * 0.09)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawPath(tape, penPaint(const Color(0xB3FFFBF0), width: 1.8))
      ..restore();
    _write(canvas, w, h);
    // The newer tape across the lifted corner: clear, with a dull shine.
    canvas
      ..save()
      ..translate(w * 0.035, h * 0.2)
      ..rotate(-0.72);
    final clear = Rect.fromCenter(center: Offset.zero, width: h * 0.58, height: h * 0.24);
    canvas
      ..drawRect(clear, Paint()..color = const Color(0x80FFFFFF))
      ..drawRect(clear, penPaint(const Color(0x33806A40), width: 0.7))
      ..drawLine(clear.topLeft + const Offset(3, 2.5), clear.topRight + const Offset(-4, 2.5), penPaint(const Color(0x99FFFFFF), width: 1.2))
      ..restore();
  }

  /// The word, as large as the label allows, and a star after it.
  void _write(Canvas canvas, double w, double h) {
    const ink = Color(0xFF1C1812);
    final base = h * 0.8;
    final letters = [
      for (final (i, ch) in _word.characters.indexed)
        TextPainter(
          text: TextSpan(
            text: ch,
            style: TextStyle(fontFamily: NotebookFonts.title, fontWeight: FontWeight.w700, fontSize: base * _hand[i].$1, height: 1, color: ink),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    final long = letters.fold(0.0, (a, p) => a + p.width);
    final star = math.min(h * 0.24, w * 0.1);
    final k = math.min(1.15, (w * 0.87 - star * 0.7) / long);
    canvas
      ..save()
      ..translate(w * 0.055, h * 0.57)
      ..rotate(0.022)
      ..scale(k, math.min(1, k * 1.18));
    var x = 0.0;
    for (final (i, p) in letters.indexed) {
      // The strokes of a mirrored letter begin where others end.
      if (_word[i] == 'e') x += base * 0.15;
      canvas
        ..save()
        ..translate(x + p.width / 2, _hand[i].$2 * base)
        ..rotate(_hand[i].$3);
      if (_word[i] == 'e') canvas.scale(-1, 1);
      final at = Offset(-p.width / 2, -p.height / 2);
      // A felt pen: laid down twice, a hair apart.
      p.paint(canvas, at);
      p.paint(canvas, at + Offset(base * 0.03, base * 0.015));
      canvas.restore();
      x += p.width - (_word[i] == 'e' ? base * 0.2 : 0);
      p.dispose();
    }
    canvas
      ..restore()
      ..drawPath(handStar(Hand.of('scribbles-star'), Offset(w * 0.925, h * 0.36), star / 2), penPaint(ink, width: 1.6));
  }

  @override
  bool shouldRepaint(ScribblesLabelPainter old) => old.open != open || old.under != under;
}
