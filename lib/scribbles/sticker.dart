/// What lies over the notebook for Scribbles: the sticker at its top left,
/// the pages that run past, and the corner that lifts once a scribble is
/// right (`nf-scribbles` D1, D2, D7).
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../app/section.dart';
import '../app/view_models.dart' show PenSettings;
import '../app/writing_size.dart' show kPhoneShortestSide;
import '../audio/riffle_sound.dart' show RiffleTiming;
import '../notebook/notebook.dart';
import '../notebook/page_riffle.dart';
import '../notebook/pages/common.dart' show StickerRoom;
import '../notebook/pages/scribble_page.dart' show cornerAtLeft, kCornerTap;
import '../notebook/paper_painter.dart';
import '../notebook_ui/notebook_ui.dart';
import 'scribble_controller.dart';
import 'share/postcard.dart' show WrittenScribble;
import 'share/share_scribble.dart';

/// Above the pages and below the quick settings.
List<Widget> scribbleSticker(NotebookLayout layout, NotebookState notebook) {
  final c = notebook.widget.viewModels.practice.scribbles;
  if (c == null) return const [];
  return [
    Positioned.fill(
      key: const Key('scribbles-over'),
      child: _Over(layout: layout, notebook: notebook, c: c, section: notebook.section, leaf: notebook.practiceLeaf),
    ),
  ];
}

/// The first page, [on] which the sticker lies: titles keep clear of it.
Widget underSticker(NotebookState notebook, {required bool on, required Widget child}) {
  final c = on ? notebook.widget.viewModels.practice.scribbles : null;
  if (c == null) return child;
  return Builder(
    builder: (context) {
      final layout = NotebookLayout.of(MediaQuery.sizeOf(context));
      final room = stickerPlace(layout).tape.right - layout.pages.first.left + 6;
      return ListenableBuilder(
        listenable: c,
        child: child,
        builder: (context, child) => StickerRoom(width: c.offered ? room : 0, child: child!),
      );
    },
  );
}

/// The sticker's place on the first page: its size, and what a finger finds.
({Rect tape, Rect touch}) stickerPlace(NotebookLayout layout) {
  final page = layout.pages.first;
  final phone = page.shortestSide < kPhoneShortestSide * 0.8 && !layout.landscape || page.height < 420;
  final size = phone
      ? const Size(104, 44)
      : layout.landscape
      ? const Size(156, 62)
      : const Size(132, 54);
  final tape = page.topLeft + const Offset(6, 2) & size;
  return (tape: tape, touch: tape.topLeft & Size(size.width, math.max(48, size.height)));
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

  void _sticker() => _riffle(widget.layout.landscape ? RiffleTiming.landscape : RiffleTiming.single, gesture: true);

  void _riffle(RiffleTiming timing, {required bool gesture}) {
    if (_run != null || !mounted) return;
    final spread = widget.layout.landscape;
    final dpr = math.min(2.0, MediaQuery.devicePixelRatioOf(context));
    final still = reduceMotion(context);
    if (!still) {
      c.playRiffle(timing, gesture: gesture);
    } else if (gesture) {
      c.s.speechScheduler.unlockFromGesture();
    }
    widget.notebook.toggleQuickSettings(false);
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
    if (!_here) widget.notebook.openPracticeLeaf(PracticeLeaf.scribble, flip: false);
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
        final place = stickerPlace(layout);
        final practice = widget.section == Section.practice;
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
                    onDone: _landed,
                  ),
                ),
              if (practice && c.offered) ...[
                Positioned.fromRect(
                  rect: place.tape,
                  child: IgnorePointer(child: _slidesIn(place.tape, const RasterizedPaint(painter: StickerPainter()))),
                ),
                Positioned.fromRect(
                  rect: place.touch,
                  child: Semantics(
                    key: const Key('scribble-sticker'),
                    identifier: 'scribble-sticker',
                    button: true,
                    label: _here ? 'another scribble' : 'scribbles',
                    onTap: _sticker,
                    child: GestureDetector(behavior: HitTestBehavior.opaque, excludeFromSemantics: true, onTap: _sticker),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// From above the screen, while the cover opens.
  Widget _slidesIn(Rect place, Widget child) {
    final reveal = widget.notebook.widget.reveal;
    if (reveal == null) return child;
    return AnimatedBuilder(
      animation: reveal,
      child: child,
      builder: (context, child) => Transform.translate(offset: Offset(0, -(place.bottom + 8) * (1 - reveal.value)), child: child),
    );
  }

  PenSettings get _pen => widget.notebook.widget.viewModels.practice.quickSettings.pen;

  /// The page with the corner, and whether that is the left one.
  (Rect, bool) get _cornerPage {
    final layout = widget.layout;
    final atLeft = cornerAtLeft(landscape: layout.landscape, leftHanded: _pen.leftHanded);
    return (atLeft ? layout.pages.first : layout.pages.last, atLeft);
  }

  /// Beside the corner after a "woah!" (`nf-share-scribble`).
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
          if (least == null) c.holdTurn();
        },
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

/// "scribbles" in black felt pen on a torn strip of masking tape: uneven
/// letters, the e the wrong way round, the last s off the line.
class StickerPainter extends CustomPainter {
  const StickerPainter();

  static const _word = 'sCriBbLes';

  /// Of each letter: its size, its drop and its turn.
  static const _hand = [
    (1.02, 0.02, -0.06), (0.86, -0.02, 0.05), (1.08, 0.03, -0.04), (1.0, -0.03, 0.06), (0.9, 0.02, -0.05), //
    (1.04, 0.0, 0.04), (0.84, 0.03, -0.07), (1.1, 0.0, 0.05), (1.04, 0.16, 0.22),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..rotate(-7 * math.pi / 180);
    // Turned, it still lies within its place.
    final w = size.width * 0.96, h = size.height * 0.66;
    final r = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    final rough = math.Random(5);
    final tape = Path()..moveTo(r.left, r.top + 1);
    tape.lineTo(r.right - 2, r.top);
    const teeth = 9;
    for (var i = 1; i <= teeth; i++) {
      tape.lineTo(r.right - (i.isOdd ? 0 : 3.5) - rough.nextDouble() * 2.5, r.top + h * i / teeth);
    }
    tape.lineTo(r.left + 2, r.bottom - 0.5);
    for (var i = teeth - 1; i > 0; i--) {
      tape.lineTo(r.left + (i.isOdd ? 0 : 3.5) + rough.nextDouble() * 2.5, r.top + h * i / teeth);
    }
    tape.close();
    canvas
      ..drawPath(
        tape.shift(const Offset(0.8, 1.8)),
        Paint()
          ..color = const Color(0x3A2A1E10)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
      )
      ..drawPath(
        tape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFBF3DC), Color(0xFFF3E7C6), Color(0xFFEBDDB6)],
          ).createShader(r),
      );
    // The crepe of the tape, and its white torn ends.
    canvas
      ..save()
      ..clipPath(tape);
    final crepe = Paint()
      ..color = const Color(0x14806030)
      ..strokeWidth = 0.8;
    for (var x = r.left; x < r.right; x += 2.6 + rough.nextDouble() * 2.4) {
      canvas.drawLine(Offset(x, r.top), Offset(x + rough.nextDouble() * 2 - 1, r.bottom), crepe);
    }
    canvas
      ..drawPath(tape, penPaint(const Color(0xCCFFFFFF), width: 2.6))
      ..restore();
    final lime = Rect.fromLTRB(r.left + w * 0.06, r.top + h * 0.3, r.right - w * 0.1, r.bottom - h * 0.1);
    canvas.drawPath(
      Hand.of('scribbles').swash(lime),
      Paint()
        ..color = NotebookPalette.lime.withValues(alpha: 0.75)
        ..blendMode = BlendMode.multiply,
    );
    // The word, fitted between the ends.
    const ink = Color(0xFF17140F);
    final base = h * 0.82;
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
    final star = base * 0.4;
    final k = math.min(1.25, (w * 0.86 - star) / long);
    canvas.save();
    canvas.translate(r.left + w * 0.07, r.top + h * 0.47);
    canvas.scale(k, math.min(k, 1.1));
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
    canvas.restore();
    canvas.drawPath(
      handStar(Hand.of('scribbles-star'), Offset(r.right - w * 0.02 - star * 0.75, r.top + h * 0.3), star / 2),
      penPaint(ink, width: 1.6),
    );
  }

  @override
  bool shouldRepaint(StickerPainter old) => false;
}
