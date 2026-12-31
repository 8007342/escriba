// "Known, untidy" (nf-pace-and-hands D4) may never be said of a wrong letter:
// under 1% of them per script, and none of a listed look-alike pair. A script
// that fails is left out of `PacingConfig.untidyScripts`.
//
// The usual run takes a sample; `--dart-define=UNTIDY_FULL=true` measures every
// letter twice (the rates in design.md).
import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'variant_harness.dart';
import 'word_harness.dart';

const _full = bool.fromEnvironment('UNTIDY_FULL');

void main() {
  for (final script in ['arab', 'cyrl', 'hebr', 'grek', 'deva', 'telu', 'hang', 'hans', 'hant', 'jpan', 'latn-en']) {
    testWidgets('$script: a wrong letter is never called untidy', (tester) async {
      await tester.runAsync(() async {
        await loadScriptFonts();
        final cat = await WordBench.loadCatalog();
        final grader = HandwritingGrader();
        final info = ScriptInfo.of(script);
        final frame = harnessFrame(square: info.cjk);
        final style = TextStyle(height: 1, fontFamily: info.trackStyle.fontFamily);
        final items = learningItemsFor(cat, script).map((i) => cat.item(i.id)!).where((i) => i.glyph.runes.length == 1).toList();
        final glyphs = [for (final i in items) i.glyph];
        final step = _full ? 1 : (items.length / 14).ceil();
        var wrong = 0, called = 0, refused = 0, caught = 0;
        for (var n = 0; n < items.length; n += step) {
          final it = items[n];
          final alike = [for (final c in cat.confusablesOf(it)) c.glyph];
          Future<Assessment?> grade(String written, Variant v) async {
            final ink = strokesFromMask(await grader.renderer.render(written, style, frame), frame, v);
            if (ink.isEmpty) return null;
            return grader.grade(
              strokes: ink,
              frame: frame,
              glyph: it.glyph,
              style: style,
              confusables: alike,
              competitors: glyphs,
              profile: StyleProfile.defaultFor(info.gradingKey),
            );
          }

          final others = {...alike, for (var k = 1; k <= (_full ? 12 : 5); k++) glyphs[(n + k * 7) % glyphs.length]}
            ..remove(it.glyph);
          for (final o in others) {
            for (var seed = 1; seed <= (_full ? 2 : 1); seed++) {
              final a = await grade(o, Variant('hand', natural(seed)));
              if (a == null) continue;
              wrong++;
              if (!knownUntidy(a, met: true)) continue;
              called++;
              expect(alike, isNot(contains(o)), reason: '$o for ${it.glyph}');
            }
          }
          if (!_full) continue;
          // The right letter, written very badly.
          for (var seed = 1; seed <= 3; seed++) {
            final a = await grade(it.glyph, Variant('bad', (p, c) {
              for (final s in [0, 20, 40, 60]) {
                p = natural(seed + s)(p, c);
              }
              return p;
            }));
            if (a == null || a.legible) continue;
            refused++;
            if (knownUntidy(a, met: true)) caught++;
          }
        }
        // ignore: avoid_print
        print('untidy $script: $called of $wrong wrong letters${_full ? ', $caught of $refused right ones refused' : ''}');
        if (const PacingConfig().untidyScripts.contains(info.gradingKey)) {
          expect(called / wrong, lessThan(0.01));
        }
      });
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
