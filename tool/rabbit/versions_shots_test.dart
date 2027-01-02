// The rabbits that were drawn for the tab of "pace", large and at the real
// size on its tab (the one chosen is circled), and the three that run.
//   flutter test --no-pub --update-goldens tool/rabbit/versions_shots_test.dart
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:escriba/notebook_ui/rabbit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart' show loadUiFonts;

const _ink = NotebookPalette.ink, _rose = Color(0xFFFFB3C7);

void _draw(Canvas c, Path p, [double w = 1.7]) => c
  ..drawPath(p, Paint()..color = const Color(0xF2FFFFFF))
  ..drawPath(p, penPaint(_ink, width: w));

/// One ear folded over.
void _folded(Canvas c) {
  paintRabbit(c, RabbitPose.face, _ink);
  c.drawRect(const Rect.fromLTRB(16.2, 0, 32, 12.6), Paint()..color = NotebookPalette.mint);
  _draw(c, Path()..moveTo(18, 14)..cubicTo(17.4, 8, 18.6, 4.4, 22, 4.2)..cubicTo(25.4, 4.2, 24.6, 9, 23.2, 15));
  _draw(c, Path()..moveTo(18.8, 6.4)..cubicTo(22, 2, 28, 4.4, 29.4, 13)..cubicTo(26, 13.6, 23.2, 11, 18.8, 6.4));
}

/// Ears hanging down.
void _lop(Canvas c) {
  for (final k in const [-1.0, 1.0]) {
    c..save()..translate(16, 0)..scale(k, 1);
    _draw(c, Path()..moveTo(4, 9)..cubicTo(11, 5, 15, 12, 14.4, 22)..cubicTo(14, 27, 9.6, 26.4, 9, 20)..lineTo(8, 13));
    c.restore();
  }
  _draw(c, Path()..addOval(Rect.fromCenter(center: const Offset(16, 18.6), width: 18, height: 19)));
  final dot = Paint()..color = _ink;
  c
    ..drawCircle(const Offset(12.4, 18), 1.5, dot)
    ..drawCircle(const Offset(19.6, 18), 1.5, dot)
    ..drawOval(Rect.fromCenter(center: const Offset(16, 21), width: 2.8, height: 2), Paint()..color = _rose)
    ..drawPath(Path()..moveTo(13.4, 22.8)..quadraticBezierTo(14.6, 24.8, 16, 23)..quadraticBezierTo(17.4, 24.8, 18.6, 22.8), penPaint(_ink, width: 1.2));
}

final _faces = <(String, void Function(Canvas))>[
  ('ears up', (c) => paintRabbit(c, RabbitPose.face, _ink)),
  ('one folded', _folded),
  ('ears down', _lop),
  ('sitting', (c) => paintRabbit(c, RabbitPose.sit, _ink)),
  ('dashing', (c) => paintRabbit(c, RabbitPose.dash, _ink)),
];

class _Sheet extends CustomPainter {
  void _at(Canvas canvas, Offset o, double side, void Function(Canvas) draw) {
    canvas..save()..translate(o.dx, o.dy)..scale(side / 32);
    draw(canvas);
    canvas.restore();
  }

  void _text(Canvas canvas, String s, Offset at, double size, [Color color = NotebookPalette.pencil]) => (TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontFamily: NotebookFonts.hand, fontSize: size, color: color)),
    textDirection: TextDirection.ltr,
  )..layout()).paint(canvas, at);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(NotebookPalette.paper, BlendMode.src);
    for (final (i, (name, draw)) in _faces.indexed) {
      final x = 20.0 + i * 190;
      canvas.drawRect(Rect.fromLTWH(x, 34, 170, 170), Paint()..color = NotebookPalette.mint);
      _text(canvas, name, Offset(x, 6), 16);
      _at(canvas, Offset(x + 15, 50), 140, draw);
      // As on the edge: a tab of an iPad, and one of a small window.
      for (final (dx, w, h, side) in const [(0.0, 50.0, 50.0, 30.0), (70.0, 44.0, 43.0, 24.0)]) {
        final tab = Rect.fromLTWH(x + dx, 222, w, h);
        canvas.drawRect(tab, Paint()..color = NotebookPalette.mint);
        _at(canvas, Offset(tab.center.dx - side / 2, tab.top + 2), side, draw);
      }
    }
    canvas.drawPath(Hand.of('chosen').loop(const Rect.fromLTWH(14, 214, 64, 66)), penPaint(NotebookPalette.ink, width: 2));
    for (final (i, (name, pose)) in const [('patient, slowly', RabbitPose.sit), ('normal', RabbitPose.hop), ('quick, quickly', RabbitPose.dash)].indexed) {
      final x = 60.0 + i * 300;
      _text(canvas, name, Offset(x, 300), 16);
      for (final (dx, side) in const [(0.0, 120.0), (160.0, 44.0)]) {
        _at(canvas, Offset(x + dx, 330 + 120 - side), side, (c) {
          paintRabbit(c, pose, _ink);
          if (pose == RabbitPose.dash) paintWind(c, NotebookPalette.pencil);
        });
      }
    }
  }

  @override
  bool shouldRepaint(_Sheet old) => false;
}

void main() {
  setUpAll(loadUiFonts);
  testWidgets('versions', (t) async {
    t.view.devicePixelRatio = 2;
    t.view.physicalSize = const Size(980, 480) * 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(CustomPaint(painter: _Sheet(), size: Size.infinite));
    await expectLater(find.byType(CustomPaint), matchesGoldenFile('../../docs/ux/rabbit/versions.png'));
  });
}
