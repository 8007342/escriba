import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:escriba/ink/model.dart';
import 'package:escriba/scribbles/face.dart';
import 'package:flutter/painting.dart';

/// The middle lines of [text] as a pen would write them in [frame], in any
/// script: the letters painted, thinned to one pixel and traced.
/// Call it in `runAsync`.
Future<List<InkStroke>> writeText(String text, LessonFrame frame, String font, {bool rtl = false}) async {
  const tall = 110;
  final p = TextPainter(
    text: TextSpan(text: text, style: scribbleStyle(font, 80, color: const Color(0xFF000000))),
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
  )..layout();
  final w = p.width.ceil() + 20, h = math.max(tall, p.height.ceil() + 50);
  final recorder = ui.PictureRecorder();
  p.paint(Canvas(recorder), const Offset(10, 25));
  final image = await recorder.endRecording().toImage(w, h);
  final data = (await image.toByteData())!;
  image.dispose();
  final on = [for (var i = 0; i < w * h; i++) data.getUint8(i * 4 + 3) > 110];
  for (var i = 0; i < w; i++) {
    on[i] = on[(h - 1) * w + i] = false;
  }
  for (var j = 0; j < h; j++) {
    on[j * w] = on[j * w + w - 1] = false;
  }
  final ring = [-w, -w + 1, 1, w + 1, w, w - 1, -1, -w - 1];
  // Zhang and Suen's thinning.
  for (var changed = true; changed;) {
    changed = false;
    for (final odd in [true, false]) {
      final gone = <int>[];
      for (var i = w; i < w * (h - 1); i++) {
        if (!on[i]) continue;
        final n = [for (final d in ring) on[i + d]];
        final b = n.where((x) => x).length;
        if (b < 2 || b > 6) continue;
        var a = 0;
        for (var k = 0; k < 8; k++) {
          if (!n[k] && n[(k + 1) % 8]) a++;
        }
        if (a != 1) continue;
        if (odd ? (n[0] && n[2] && n[4]) || (n[2] && n[4] && n[6]) : (n[0] && n[2] && n[6]) || (n[0] && n[4] && n[6])) continue;
        gone.add(i);
      }
      for (final i in gone) {
        on[i] = false;
        changed = true;
      }
    }
  }
  final strokes = <List<Offset>>[];
  Iterable<int> next(int i) => [0, 2, 4, 6, 1, 3, 5, 7].map((k) => i + ring[k]).where((j) => on[j]);
  while (true) {
    var from = -1;
    for (var i = w; i < w * (h - 1); i++) {
      if (!on[i]) continue;
      if (from < 0) from = i;
      if (next(i).length == 1) {
        from = i;
        break;
      }
    }
    if (from < 0) break;
    final path = <Offset>[];
    for (int? i = from; i != null; i = next(i).firstOrNull) {
      on[i] = false;
      path.add(Offset((i % w).toDouble(), (i ~/ w).toDouble()));
    }
    if (path.length > 3 || strokes.isEmpty) strokes.add(path);
  }
  final scale = math.min(frame.width * 0.86 / w, frame.height * 0.92 / h);
  final at = Offset(frame.centerX - w * scale / 2, frame.centerY - h * scale / 2);
  var t = 0;
  return [
    for (final s in strokes)
      InkStroke(
        InkPointerKind.pen,
        samples: [
          for (final (i, q) in s.indexed)
            if (i % 3 == 0 || i == s.length - 1)
              InkSample(
                x: at.dx + q.dx * scale + math.sin(t / 9e4),
                y: at.dy + q.dy * scale + math.cos(t / 7e4),
                tMicros: t += 9000,
                pressure: 0.45 + 0.25 * math.sin(i / 9),
              ),
        ],
      ),
  ];
}

/// The box [box] as the page gives it to the pen.
LessonFrame frameOf(Size box) => LessonFrame(
  left: box.height * 0.1,
  top: box.height * 0.1,
  width: box.width,
  height: box.height,
  baselineY: box.height * 0.8,
  unit: box.height * 0.6,
);
