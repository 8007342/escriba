/// What the demo teaches, the grader accepts: every letter with pen strokes of
/// its own, written the way they run by three hands.
library;

import 'package:escriba/app/script_info.dart';
import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'variant_harness.dart';
import 'word_harness.dart';

void main() => testWidgets(
  'letters written as their stroke demo shows are accepted',
  (t) async => t.runAsync(() async {
    await loadUiFonts();
    await loadScriptFonts();
    final cat = await WordBench.loadCatalog();
    final g = HandwritingGrader();
    for (final s in ['latn-en', 'latn-pt', 'latn-ro', 'latn-hr', 'latn-nah', 'cyrl', 'cyrl-mk', 'grek', 'hebr']) {
      final info = ScriptInfo.of(s);
      final style = TextStyle(
        fontFamily: (s.startsWith('latn-') ? info.trackStyle : info.styles.first).fontFamily,
        fontSize: 100,
      );
      var ok = 0, n = 0;
      final bad = <String>[], none = <String>[];
      for (final i in cat.itemsForScript(s)) {
        if (i.kind.toString().contains('word') || i.glyph.length > 1) continue;
        final ref = loadRef(i.glyph, info.refSets);
        if (ref == null) {
          none.add(i.glyph);
          continue;
        }
        for (var k = 0; k < 3; k++) {
          final f = harnessFrame();
          final a = await g.grade(
            strokes: strokesFromRef(ref, emFrame(f), Variant('h', natural(k))),
            frame: f,
            glyph: i.glyph,
            style: style,
            styleKey: style.fontFamily,
            reference: loadRef(i.glyph, ScriptInfo.refSetsForGrading(info.id)),
            scriptId: info.gradingKey,
          );
          n++;
          if (a.legible) {
            ok++;
          } else {
            bad.add('${i.glyph}${a.feedbackKeys}');
          }
        }
      }
      expect(n, greaterThan(50), reason: s);
      expect(none, isEmpty, reason: '$s: letters without a demo');
      expect(bad, isEmpty, reason: '$s: $ok of $n');
    }
  }),
  timeout: const Timeout(Duration(minutes: 1)),
);
