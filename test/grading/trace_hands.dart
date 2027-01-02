/// A careful trace of the guide (`r4-marks`): the lines of what the font draws
/// in the box, and a tap on every dot, whatever the grader makes of them.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:escriba/grading/arabic_dots.dart' show isArabic;
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/input.dart';
import 'package:escriba/grading/reference_mask.dart' show dotsInComponent;
import 'package:escriba/grading/render/reference_renderer.dart' show renderWordReference;
import 'package:escriba/grading/word_shape.dart' show kWordEm;
import 'package:flutter/painting.dart';

import 'word_harness.dart' show joinUp;

const _em = 128.0;

/// The guide of a text: its lines and its dots, in letter sizes from the
/// middle of the text and its baseline.
class Guide {
  Guide._(this.lines, this.dots);

  static Future<Guide> of(String text, TextStyle style) async {
    if (isArabic(text) && text.runes.length > 1) return _arabicWord(text, style);
    final rtl = text.runes.any((r) => r >= 0x0590 && r <= 0x08FF);
    final painter = TextPainter(
      text: TextSpan(text: text, style: style.copyWith(fontSize: _em, color: const Color(0xFF000000), height: 1.0)),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    )..layout();
    final w = (painter.width + 2 * _em).ceil(), h = (3.4 * _em).ceil();
    final base = painter.computeDistanceToActualBaseline(TextBaseline.alphabetic), x0 = (w - painter.width) / 2, y0 = 2 * _em;
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder), Offset(x0, y0 - base));
    painter.dispose();
    final image = await recorder.endRecording().toImage(w, h);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
    final mask = Mask(w, h);
    for (var i = 0; i < w * h; i++) {
      if (bytes.getUint8(i * 4 + 3) > 100) mask.data[i] = 1;
    }
    P2 em(P2 p) => P2((p.x - w / 2) / _em, (p.y - y0) / _em);
    final arabic = text.runes.any((r) => r >= 0x0600 && r <= 0x06FF);
    final comps = connectedComponents(mask, eight: false).where((c) => c.length > 30).toList();
    final dots = <P2>[], body = Mask(w, h);
    for (final c in comps) {
      final pts = [for (final i in c) P2(i % w + 0.5, i ~/ w + 0.5)], b = Bounds.of(pts)!;
      final n = dotsInComponent(pts), side = math.max(b.width, b.height) / _em;
      final full = c.length >= 0.42 * (b.width + 1) * (b.height + 1);
      // Solid, where a hamza is a line.
      final inside = Mask(b.width.ceil() + 3, b.height.ceil() + 3)..data.fillRange(0, (b.width.ceil() + 3) * (b.height.ceil() + 3), 1);
      for (final p in pts) {
        inside.data[(p.y - b.minY).round() * inside.width + inside.width + (p.x - b.minX).round() + 1] = 0;
      }
      final thick = distanceTransform(inside).reduce(math.max);
      if (comps.length > 1 && !arabic && side < 0.14) {
        dots.add(em(centroid(pts)));
        continue;
      }
      if (comps.length > 1 && full && math.min(b.width, b.height) + 1 <= 4.4 * thick && (arabic ? n <= 3 && side < 0.34 && c.length < 0.035 * _em * _em * n : n == 1 && side < 0.22)) {
        final m = centroid(pts), a = principalAxisAngle(pts) ?? 0, u = P2(math.cos(a), math.sin(a));
        final along = [for (final p in pts) (p - m).dot(u)], lo = along.reduce(math.min), hi = along.reduce(math.max);
        for (var k = 0; k < n; k++) {
          dots.add(em(m + u * (lo + (hi - lo) * (k + 0.5) / n)));
        }
        continue;
      }
      for (final i in c) {
        body.data[i] = 1;
      }
    }
    final traced = [for (final l in traceSkeleton(zhangSuenThin(body))) if (l.length > 1) [for (final p in smoothPolyline(l)) em(p)]];
    return Guide._([
      for (final l in traced) if (pathLength(l) > 0.05) resample(l, math.max(3, (pathLength(l) / 0.03).ceil())),
    ], dots);
  }

  /// A word, whose dots may touch a letter (جزيرة): each letter's by itself.
  static Future<Guide> _arabicWord(String text, TextStyle style) async {
    final ref = await renderWordReference(text, style);
    P2 em(P2 p) => P2((p.x - ref.centreX) / kWordEm, (p.y - ref.baselineY) / kWordEm);
    return Guide._([
      for (final l in ref.lines) if (pathLength(l) > 0.05 * kWordEm) [for (final p in l) em(p)],
    ], [
      for (final d in ref.dots)
        for (var k = 0; k < d.count; k++)
          em(d.centre) + switch (d.count) { 1 => const P2(0, 0), 2 => P2(0.055 - 0.11 * k, -0.015 + 0.03 * k), _ => P2(0.055 - 0.055 * k, k == 1 ? -0.05 : 0.04) },
    ]);
  }

  /// The lines of [guide] with other [dots].
  factory Guide.withDots(Guide guide, List<P2> dots) => Guide._(guide.lines, dots);

  final List<List<P2>> lines;
  final List<P2> dots;

  /// Traced in [frame] by a careful hand, no more than [shake] off.
  List<GradingStroke> trace(GradingFrame frame, int seed, {double shake = 0.012}) {
    final r = math.Random(seed * 31 + 7), p1 = r.nextDouble() * 6.28, p2 = r.nextDouble() * 6.28;
    var t = 0;
    GPoint at(P2 p) => GPoint(
      frame.box.centerX + (p.x + shake * math.sin(p.y * 9 + p1)) * frame.unit,
      frame.baselineY + (p.y + shake * math.sin(p.x * 9 + p2)) * frame.unit,
      tMicros: t += 8000,
    );
    List<GradingStroke> lifted(List<GradingStroke> s) => joinUp(s, 0.04 * frame.unit);
    P2 near(P2 p) => p + P2((r.nextDouble() - 0.5) * 2 * shake, (r.nextDouble() - 0.5) * 2 * shake);
    return [
      // The pen stays on the glass where the lines meet.
      ...lifted([for (final l in lines) GradingStroke([for (final p in l) at(p)])]),
      for (final d in dots) GradingStroke([at(near(d)), if (seed.isOdd) at(d + const P2(0.02, 0.02))]),
    ];
  }
}
