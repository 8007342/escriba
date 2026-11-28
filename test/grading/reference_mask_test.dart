import 'package:escriba/grading/render/reference_renderer.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('renders ب and Ж reference masks with coverage and a skeleton', (tester) async {
    await tester.runAsync(() async {
      await loadGradingFonts();
      final r = ReferenceMaskRenderer();
      final ba = await r.render('ب', const TextStyle(fontFamily: arabicFamily), arabicFrame);
      final zhe = await r.render('Ж', const TextStyle(fontFamily: latinCyrillicFamily), latinFrame);
      for (final m in [ba, zhe]) {
        // ignore: avoid_print
        print('${m.glyph}: ink ${m.mask.count}, skeleton ${m.skeleton.count}, dots ${m.dots}, '
            'width ${m.strokeWidth.toStringAsFixed(2)}\n${m.mask.toAscii()}\n${m.skeleton.toAscii()}');
        expect(m.mask.count, greaterThan(60));
        expect(m.skeleton.count, greaterThan(20));
        expect(m.skeleton.count, lessThan(m.mask.count));
      }
      expect(ba.dots, 1, reason: 'ب has one dot below');
      expect(zhe.dots, 0);
      // Cache hit returns the same instance.
      expect(identical(await r.render('Ж', const TextStyle(fontFamily: latinCyrillicFamily), latinFrame), zhe), isTrue);
      expect(r.cachedCount, 2);
    });
  });
}
