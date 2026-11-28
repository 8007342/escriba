import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/input.dart';
import 'package:flutter/services.dart';

/// Test fonts (OFL subsets in test/grading/fonts).
const latinCyrillicFamily = 'GradingNotoSans';
const arabicFamily = 'GradingAmiri';

bool _fontsLoaded = false;

/// Loads the test fonts; call inside `tester.runAsync`.
Future<void> loadGradingFonts() async {
  if (_fontsLoaded) return;
  Future<ByteData> bytes(String name) async =>
      ByteData.view(Uint8List.fromList(File('test/grading/fonts/$name').readAsBytesSync()).buffer);
  await (FontLoader(latinCyrillicFamily)..addFont(bytes('NotoSans-Subset.ttf'))).load();
  await (FontLoader(arabicFamily)..addFont(bytes('Amiri-Subset.ttf'))).load();
  _fontsLoaded = true;
}

/// A 200×200 slot; the glyph em is 140 with its baseline at 150.
const latinFrame = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 150, unit: 140);

/// Arabic: Amiri has tall ascenders and dots below, so a smaller em.
const arabicFrame = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 125, unit: 110);

/// A strokes-in-canvas helper: polylines of (x, y) with timestamps 8 ms apart.
List<GradingStroke> canvasStrokes(List<List<List<double>>> polys) {
  var t = 0;
  return [
    for (final poly in polys)
      GradingStroke([
        for (final p in poly) GPoint(p[0], p[1], tMicros: (t += 8000)),
      ]),
  ];
}

/// Jitters a grid point deterministically (small hand tremor + slight scale).
P2 Function(P2) jitter(int seed, {double amount = 0.4, double scale = 0.97, P2 shift = const P2(0.6, -0.4)}) {
  final rnd = math.Random(seed);
  return (p) => P2(
    32 + (p.x - 32) * scale + shift.x + (rnd.nextDouble() - 0.5) * 2 * amount,
    32 + (p.y - 32) * scale + shift.y + (rnd.nextDouble() - 0.5) * 2 * amount,
  );
}
