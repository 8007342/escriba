import 'dart:math' as math;

import 'package:escriba/app/script_info.dart';
import 'package:escriba/ink/model.dart';
import 'package:escriba/ink/render/brushes.dart';
import 'package:escriba/ink/render/filters.dart';
import 'package:escriba/ink/render/pen.dart';
import 'package:escriba/ink/render/shimmer.dart';
import 'package:flutter_test/flutter_test.dart';

const _scripts = ['latn', 'cyrl', 'grek', 'telu', 'arab', 'hans', 'hant', 'jpan', 'hebr', 'deva', 'hang'];

BroadNibBrush reed(String script, {double unit = 125}) {
  final s = ScriptInfo.of(script).styles.first;
  return const PenSettings().brushOn(unit: unit, nibWidth: s.nibWidth, nibAngle: s.nibAngle) as BroadNibBrush;
}

List<InkPoint> level(double pressure, {double tilt = 0}) => [
  for (var i = 0; i <= 20; i++) InkPoint(i * 5.0, 0, i * 8000, pressure, tilt),
];

double height(Brush b, List<InkPoint> points) => b.outline(points).getBounds().height;

void main() {
  test('the naskh nib is thick along the line and thin down an alif, as in the model font', () {
    final b = reed('arab');
    // Amiri: 0.087 em along the line, 0.034 to 0.045 em downwards.
    expect(b.widthFor(0) / b.widthFor(math.pi / 2), inInclusiveRange(1.8, 2.6));
    expect(b.widthFor(30 * math.pi / 180), greaterThan(b.widthFor(-50 * math.pi / 180)));
  });

  test('a tap leaves a square dot, not a sliver', () {
    final b = reed('arab').outline(const [InkPoint(50, 50, 0, 0.5)]).getBounds();
    expect(b.width, greaterThan(9));
    expect(b.height, greaterThan(9));
    expect(b.center.dx, closeTo(50, 0.01));
  });

  test('each script has its own thick and thin', () {
    double across(String s) => reed(s).widthFor(0);
    double down(String s) => reed(s).widthFor(math.pi / 2);
    for (final s in ['latn', 'cyrl', 'grek', 'hans', 'hant', 'jpan', 'hang']) {
      expect(down(s), greaterThan(across(s) * 1.2), reason: '$s: thick stems');
    }
    for (final s in ['arab', 'hebr']) {
      expect(across(s), greaterThan(down(s) * 1.2), reason: '$s: thick along the line');
    }
    // Han: the falling stroke to the right is the thickest.
    expect(reed('hans').widthFor(math.pi / 4), greaterThan(down('hans')));
  });

  test('every tip gets finer with the letters and leaves room between strokes', () {
    for (final script in _scripts) {
      final s = ScriptInfo.of(script).styles.first;
      for (final tip in PenTip.values) {
        final sizes = [
          for (final u in [30.0, 60.0, 90.0, 120.0, 240.0])
            PenSettings(tip: tip).brushOn(unit: u, nibWidth: s.nibWidth, nibAngle: s.nibAngle).size,
        ];
        for (var i = 1; i < sizes.length; i++) {
          expect(sizes[i], greaterThan(sizes[i - 1]), reason: '$script $tip');
        }
        expect(sizes.first, lessThanOrEqualTo(30 * 0.1), reason: '$script $tip');
      }
    }
  });

  test('pressure and tilt widen the line only when they are on', () {
    for (final tip in PenTip.values) {
      Brush pen({required bool pressure, required bool tilt}) =>
          PenSettings(tip: tip, pressure: pressure, tilt: tilt).brushOn(unit: 120, nibWidth: 0.08, nibAngle: -0.6);
      final on = pen(pressure: true, tilt: true), off = pen(pressure: false, tilt: false);
      expect(height(on, level(0.9)), greaterThan(height(on, level(0.2)) + 0.5), reason: '$tip');
      expect(height(off, level(0.9)), closeTo(height(off, level(0.2)), 0.01), reason: '$tip');
      expect(height(on, level(0.5, tilt: 1.3)), greaterThan(height(on, level(0.5)) + 0.5), reason: '$tip');
      expect(height(off, level(0.5, tilt: 1.3)), closeTo(height(off, level(0.5)), 0.01), reason: '$tip');
    }
  });

  test('the pen is stored whole, and an unknown value is the usual one', () {
    const mine = PenSettings(
      tip: PenTip.brush,
      size: TipSize.broad,
      color: InkColor.teal,
      shimmer: Shimmer.gold,
      leftHanded: true,
      pressure: false,
      tilt: true,
    );
    expect(PenSettings.fromJson(mine.toJson()), mine);
    expect(PenSettings.fromJson(null), const PenSettings());
    expect(PenSettings.fromJson({'tip': 'quill', 'tilt': 'yes', 'color': 'sepia'}), const PenSettings(color: InkColor.sepia));
  });

  test('sparkles stay where they are while the stroke goes on', () {
    final samples = [
      for (var i = 0; i < 80; i++)
        InkSample(x: i * 3.0, y: 40 + 20 * math.sin(i / 8), tMicros: i * 8000, pressure: 0.5),
    ];
    final early = flakePlaces(displayPoints(samples.sublist(0, 40)), 9);
    final late = flakePlaces(displayPoints(samples), 9);
    expect(early.length, greaterThan(10));
    expect(late.length, greaterThan(early.length));
    expect(late.sublist(0, early.length), early);
  });
}
