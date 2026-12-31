import 'dart:math' as math;

import 'package:escriba/grading/word_letters.dart' show withoutMarks;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'word_harness.dart';

void main() {
  // Hebrew cursive letters stand apart; Russian ones join, and may also be
  // written with a lift after each.
  group('cursive words', () {
    testWordsApart('hebr', family: 'GveretLevin', hand: 'hebr-cursive', accept: 0.95, wrong: 0.1);
    testWordsApart('cyrl', family: 'MarckScript', hand: 'cyrl-cursive', accept: 0.95, wrong: 0.2);
    // Latin cursive, in the hand each language's schools teach.
    testWordsApart('latn-en', family: 'PlaywriteUSModern', hand: 'latn-cursive', accept: 0.95, wrong: 0.1);
    testWords('cyrl', family: 'MarckScript', hand: 'cyrl-cursive', accept: 0.95, wrong: 0.2);
    // Joined up, one wrong letter hides well: at most as many wrong words
    // are right as in the version before (4%, `nf-pace-and-hands` D7). The
    // doubtful ones are compared by eye, and most right ones pass.
    for (final (track, family) in const [('latn-en', 'PlaywriteUSModern'), ('latn-es', 'PlaywriteES'), ('latn-fr', 'PlaywriteFRModerne')]) {
      testWidgets('$track: joined words', (tester) async {
        await tester.runAsync(() async {
          await loadScriptFonts();
          final b = WordBench(await WordBench.loadCatalog(), track, family: family, hand: 'latn-cursive');
          final step = math.max(1, b.words.length ~/ 40);
          var n = 0, right = 0, open = 0, m = 0, passed = 0;
          for (var i = 0; i < b.words.length; i += step) {
            final w = b.words[i];
            if (w.length < 2) continue;
            for (var seed = 0; seed < 2; seed++) {
              final ink = joinUp(await b.write(w, seed), b.frameOf(w).unit * 0.05);
              final a = await b.grade(ink, w, w);
              n++;
              if (a.legible) right++;
              if (a.byEye) open++;
              expect(a.legible && a.byEye, isFalse);
              final r = math.Random(i * 31 + seed);
              for (var q = 0; q < 4; q++) {
                final cs = w.split('');
                final at = r.nextInt(cs.length);
                q == 0 && cs.length > 2 ? cs.removeAt(at) : cs[at] = b.letters[r.nextInt(b.letters.length)];
                if (withoutMarks(cs.join()) == withoutMarks(w)) continue;
                m++;
                if ((await b.grade(ink, w, cs.join())).legible) passed++;
              }
            }
          }
          // ignore: avoid_print
          print('$track joined: right $right/$n, compared by eye $open, one letter off accepted $passed/$m');
          expect(right / n, greaterThanOrEqualTo(0.82));
          expect((right + open) / n, greaterThanOrEqualTo(0.92));
          expect(passed / m, lessThanOrEqualTo(0.045));
        });
      }, timeout: const Timeout(Duration(minutes: 3)));
    }
  });
}
