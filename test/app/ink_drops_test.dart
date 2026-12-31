// The inks as squiggly lines, and the accents as drops of the chosen ink
// (nf-ink-and-bling D1).
import 'dart:math' as math;

import 'package:escriba/app/view_models.dart' show InkColor, PenSettings, Shimmer;
import 'package:escriba/notebook/pages/ink_drop.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'app_helpers.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return math.max(x, y) / math.min(x, y);
}

/// CIE L*a*b*, D65.
List<double> lab(Color c) {
  double lin(double v) => v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  final r = lin(c.r), g = lin(c.g), b = lin(c.b);
  double f(double t) => t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
  final x = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047);
  final y = f(0.2126 * r + 0.7152 * g + 0.0722 * b);
  final z = f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883);
  return [116 * y - 16, 500 * (x - y), 200 * (y - z)];
}

double deltaE(Color a, Color b) {
  final p = lab(a), q = lab(b);
  return math.sqrt([for (var i = 0; i < 3; i++) math.pow(p[i] - q[i], 2)].reduce((a, b) => a + b));
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  test('sixteen inks, each seen well on the paper, and none like a colour with a meaning', () {
    expect(InkColor.values, hasLength(16));
    const light = {InkColor.mint, InkColor.sky, InkColor.blossom};
    const taken = {
      'red pen': FeedbackInk.red,
      'green pen': FeedbackInk.green,
      'amber': FeedbackInk.amber,
      'second ink': Color(0xFF3B82C4),
      'excellent': FeedbackInk.blue,
    };
    for (final ink in InkColor.values) {
      expect(
        contrast(ink.color, const Color(0xFFFFFEFB)),
        greaterThanOrEqualTo(light.contains(ink) ? 2.2 : 3.5),
        reason: ink.name,
      );
      for (final MapEntry(:key, :value) in taken.entries) {
        expect(deltaE(ink.color, value), greaterThanOrEqualTo(12), reason: '${ink.name} and $key');
      }
    }
  });

  test('the six inks there were keep their stored names and their colours', () {
    const old = {
      'black': 0xFF16161A,
      'blueBlack': 0xFF1F2E5A,
      'sepia': 0xFF5A3A22,
      'teal': 0xFF0E5563,
      'violet': 0xFF4B2A7B,
      'plum': 0xFF6A1F4A,
    };
    for (final MapEntry(:key, :value) in old.entries) {
      final json = PenSettings(color: InkColor.values.byName(key)).toJson();
      expect(json.values, contains(key));
      final pen = PenSettings.fromJson(json);
      expect(pen.color.color.toARGB32(), value);
      expect(pen.brushOn(unit: 100, nibWidth: 0.1, nibAngle: 0.6).color, pen.color.color);
    }
    expect(const PenSettings().color, InkColor.blueBlack);
  });

  for (final (size, width) in const [(Size(1180, 820), 30.0), (Size(820, 1180), 44.0), (Size(390, 844), 28.0)]) {
    testWidgets('sixteen lines in rows and drops of the chosen ink below, easy to tap, at $size', (tester) async {
      final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
      await pumpReal(tester, size, s);
      await tester.tap(find.byKey(const Key('tab-practice-pen')));
      await finishFlip(tester);
      final page = tester.getRect(find.byType(InkLines));
      final areas = <Rect>[];
      for (final ink in InkColor.values) {
        final drop = find.byKey(Key('pen-ink-${ink.label}'));
        final r = tester.getRect(drop);
        expect(r.width, greaterThanOrEqualTo(width), reason: ink.label);
        expect(r.height, greaterThanOrEqualTo(44), reason: ink.label);
        expect(r.right, lessThanOrEqualTo(page.right + 0.5), reason: ink.label);
        expect(areas.every((a) => !a.deflate(0.1).overlaps(r)), isTrue, reason: ink.label);
        areas.add(r);
        final paint = tester.widget<CustomPaint>(find.descendant(of: drop, matching: find.byType(CustomPaint)).first);
        expect(paint.foregroundPainter, ink == InkColor.blueBlack ? isNotNull : isNull);
      }

      await tester.ensureVisible(find.byKey(const Key('pen-ink-mint')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('pen-ink-mint')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(s.pen.color, InkColor.mint);

      // Every drop is of the ink just chosen, each with its own accent.
      final lines = tester.getRect(find.byType(InkLines));
      for (final v in Shimmer.values) {
        final drop = find.byKey(Key('pen-shimmer-${v.label}'));
        final r = tester.getRect(drop);
        expect(r.top, greaterThanOrEqualTo(lines.bottom), reason: v.label);
        expect(r.width, greaterThanOrEqualTo(44), reason: v.label);
        expect(r.height, greaterThanOrEqualTo(44), reason: v.label);
        final painters = [
          for (final p in tester.widgetList<CustomPaint>(find.descendant(of: drop, matching: find.byType(CustomPaint)))) p.painter,
        ].whereType<InkDropPainter>();
        expect([for (final p in painters) (p.ink, p.shimmer)], [(InkColor.mint, v)]);
      }
      await tester.ensureVisible(find.byKey(const Key('pen-shimmer-gold')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('pen-shimmer-gold')));
      await tester.pump(const Duration(milliseconds: 500));
      expect((s.pen.color, s.pen.shimmer), (InkColor.mint, Shimmer.gold));
      expect(tester.takeException(), isNull);
    });
  }
}
