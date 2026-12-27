// The Arabic writing box sits on the left, and every letter's model (tails
// and dots below the line included) fits inside it.
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/content/content.dart';
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/render/reference_renderer.dart';
import 'package:escriba/notebook/pages/practice_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  test('the lesson box is on the left for every script', () {
    for (final chars in [1, 4]) {
      final f = slotFrame(const Size(600, 160), reach: arabicReach('ح'), chars: chars, ems: 1.2, maxSide: 142);
      expect(f.left, lessThan(30));
      expect(f.left + f.width, lessThan(600));
    }
  });

  testWidgets('no Arabic letter or word is cut by its box', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
      final letters = learningItemsFor(cat, 'arab');
      const style = TextStyle(fontFamily: 'Amiri', height: 1.0);
      final texts = [
        for (final l in letters) cat.item(l.id)!.glyph,
        for (final w in wordEntriesFor(cat, 'arab', letters)) w.text,
      ];
      final cut = <String>[];
      for (final t in texts) {
        final ems = FitLine.widthOf(t, style.copyWith(fontSize: 100), TextDirection.rtl) / 100;
        final f = gradingFrame(slotFrame(const Size(700, 160), reach: arabicReach(t), chars: t.runes.length, ems: ems, maxSide: 142));
        final mask = await renderGlyphMask(t, style, f, factor: 4);
        final m = GridMapping(f, size: mask.width);
        final b = mask.bounds!;
        // A single letter's box is the whole raster: touching its edge means cut.
        if (b.minY < math.max(1, m.gy(f.box.top)) || b.maxY > math.min(mask.height - 1, m.gy(f.box.bottom))) {
          cut.add('$t ${m.gy(f.box.top).round()} < ${b.minY}–${b.maxY} < ${m.gy(f.box.bottom).round()}');
        }
      }
      expect(cut, isEmpty);
    });
  });
}
