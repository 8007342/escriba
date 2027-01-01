// Whole words made of letters by real writers (UJI, the 20 held-out writers),
// against the word grader (`r2-scribbles` D3a):
//   flutter test --no-pub tool/scribbles/real_words_test.dart
//
// Each word is by one writer in one session: their own single letters, set on
// one baseline at one scale (x-height as in Noto Sans, `inFrame`), a fixed
// gap between the ink of neighbours, centred in the word's frame. Nobody
// wrote them as words: rhythm, joins and spacing are not theirs.
import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/real_ink.dart';
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;
import '../uji/uji.dart' show UjiSample;
import 'sentence_grading_test.dart' show line;

/// [parts] one after the other in time, [lift] between two letters.
List<List<GradingStroke>> inTime(List<List<GradingStroke>> parts, {int lift = 250000}) {
  var from = 0;
  return [
    for (final p in parts)
      () {
        final out = [
          for (final s in p) GradingStroke([for (final q in s.points) GPoint(q.x, q.y, tMicros: from + q.tMicros)]),
        ];
        from = out.last.points.last.tMicros + lift;
        return out;
      }(),
  ];
}

void main() {
  testWidgets('words of real letters', (t) async {
    await t.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final b = WordBench(await WordBench.loadCatalog(), 'latn-en');
      final real = <String, Map<String, UjiSample>>{};
      for (final s in heldOut()) {
        (real['${s.writer}/${s.session}'] ??= {})[s.char] = s;
      }
      // ignore: avoid_print
      print('model font ${b.style.fontFamily}, ${real.length} hands');
      for (final (gap, timed) in const [(0.1, false), (0.1, true), (0.04, true), (0.2, true)]) {
        // ignore: avoid_print
        print('gap $gap em, ${timed ? 'letters one after the other in time' : 'every letter begins at time 0'}');
        for (final w in const ['on', 'cat', 'sea', 'milk', 'water', 'garden', 'tomatoes']) {
          final f = b.frameOf(w);
          var ok = 0, n = 0, letters = 0, m = 0;
          final keys = <String, int>{};
          for (final h in real.values) {
            if (!w.split('').every(h.containsKey)) continue;
            var parts = [for (final c in w.split('')) inFrame(h[c]!, f)];
            if (timed) parts = inTime(parts);
            final a = await b.grade(line(parts, (_) => gap * f.unit, f, rtl: false), w, w);
            n++;
            if (a.legible) ok++;
            for (final l in a.letters ?? const <bool>[]) {
              m++;
              if (l) letters++;
            }
            for (final k in a.legible ? const <String>[] : a.feedbackKeys) {
              keys[k] = (keys[k] ?? 0) + 1;
            }
          }
          // ignore: avoid_print
          print('  "$w" accepted $ok/$n, letters read $letters/$m where split, refused for $keys');
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 9)));
}
