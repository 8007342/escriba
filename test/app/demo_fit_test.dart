import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/demo_fit.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../grading/variant_harness.dart' show loadRef;
import '../helpers.dart';
import 'app_helpers.dart';

/// The red strokes of the demo run on the grey letter.
void main() {
  test('strokes move onto the ink; a flat one keeps its slope', () {
    final fitted = fitStrokes([
      [const Offset(.2, .2), const Offset(.6, .6)],
    ], const Rect.fromLTRB(.3, .1, .8, .6));
    expect(fitted.single.first, offsetMoreOrLessEquals(const Offset(.3, .1), epsilon: 1e-6));
    expect(fitted.single.last, offsetMoreOrLessEquals(const Offset(.8, .6), epsilon: 1e-6));
    final flat = fitStrokes([
      [const Offset(.1, .5), const Offset(.9, .46)],
    ], const Rect.fromLTRB(.1, .55, .9, .56));
    expect(flat.single.first.dy - flat.single.last.dy, closeTo(.04, 1e-6));
  });

  testWidgets('kana, kanji and hanzi demos lie on their model letters', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      installScriptFonts();
      final repo = MemoryRepository();
      await repo.open();
      final s = AppServices.open;
      final services = await s(catalog: await testCatalog(), repo: repo);
      for (final track in ['jpan', 'hans', 'hant']) {
        final info = ScriptInfo.of(track);
        var before = 0.0, after = 0.0, worst = 0.0, n = 0;
        for (final l in learningItemsFor(services.catalog, track)) {
          final glyph = services.catalog.item(l.id)!.glyph;
          final ref = loadRef(glyph, info.refSets);
          if (ref == null || ref.isCellSpace) continue;
          final ink = await services.modelInk(glyph, info.styles.first.fontFamily);
          if (ink == null) continue;
          double off(List<List<Offset>> st) {
            final all = [for (final x in st) ...x];
            final r = all.fold(Rect.fromPoints(all.first, all.first), (r, p) => r.expandToInclude(Rect.fromPoints(p, p)));
            return (r.center - ink.center).distance;
          }

          final raw = [for (final st in ref.strokes) [for (final p in st.median) Offset(p.x, p.y)]];
          final now = off(fitStrokes(raw, ink));
          before += off(raw);
          after += now;
          if (now > worst) worst = now;
          n++;
        }
        // ignore: avoid_print
        print('$track: $n letters, centre off by ${(before / n).toStringAsFixed(3)} em before, ${(after / n).toStringAsFixed(3)} after');
        expect(n, greaterThan(50));
        expect(worst, lessThan(0.02), reason: track);
      }
    });
  }, timeout: const Timeout(Duration(minutes: 2)));
}
