/// Ugly writing is read, and only when it is all there and the right word
/// (`r3-reading` D3). The rates per script: `tool/reading/reads_test.dart`.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:escriba/grading/grading.dart';
import 'package:escriba/grading/reading.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/reading/ugly.dart';
import '../../tool/uji/print_words.dart';
import '../helpers.dart';
import 'real_ink.dart';
import 'word_harness.dart';

void main() {
  test('each share must be reached, and no rival nearer', () {
    const good = Likeness(match: .7, worst: .6, coverage: .8, extra: .2, lead: .1);
    const limits = ReadingLimits(match: .6, worst: .5, coverage: .7, extra: .3);
    expect(good.passes(limits), isTrue);
    for (final bad in const [
      Likeness(match: .5, worst: .5, coverage: .8, extra: .2, lead: .1),
      Likeness(match: .7, worst: .4, coverage: .8, extra: .2, lead: .1),
      Likeness(match: .7, worst: .6, coverage: .6, extra: .2, lead: .1),
      Likeness(match: .7, worst: .6, coverage: .8, extra: .4, lead: .1),
      Likeness(match: .7, worst: .6, coverage: .8, extra: .2, lead: -.1),
      Likeness(match: .7, worst: .6, coverage: .8, extra: .2, lead: .1, dots: false),
    ]) {
      expect(bad.passes(limits), isFalse);
    }
  });

  test('a readable verdict is no longer for the eye and misses nothing', () {
    const a = Assessment(
      legible: false,
      scores: Stage0Scores.zero,
      feedbackKeys: [FeedbackKeys.missingParts, FeedbackKeys.confusable],
      confusedWith: 'x',
      judge: Assessment.eye,
    );
    expect(a.readable, isFalse);
    expect(a.byEye, isTrue);
    final b = a.asReadable;
    expect((b.readable, b.legible, b.byEye, b.confusedWith), (true, false, false, null));
    expect(b.feedbackKeys, [FeedbackKeys.shape]);
  });

  test('a look rests between its pieces, and ends at its limit or when nobody waits', () async {
    void work() {
      final c = Stopwatch()..start();
      while (c.elapsedMilliseconds < 10) {}
    }

    var beats = 0, stop = false;
    final pulse = Timer.periodic(Duration.zero, (_) => beats++);
    final look = Look(limit: const Duration(milliseconds: 60), cancelled: () => stop);
    work();
    await look.rest();
    await look.rest();
    expect(beats, greaterThan(0), reason: 'the page had its turn');
    stop = true;
    await expectLater(look.rest(), throwsA(isA<LookOver>()));
    stop = false;
    for (var i = 0; i < 6; i++) {
      work();
    }
    await expectLater(look.rest(), throwsA(isA<LookOver>()));
    pulse.cancel();
  });

  for (final (track, least) in const [('latn-es', .7), ('cyrl', .7), ('hebr', .6), ('arab', .75), ('deva', .6), ('hans', .7), ('jpan', .75), ('hang', .55)]) {
    testWidgets('$track: untidy words are read, unfinished and wrong ones are not', (tester) async {
      await tester.runAsync(() async {
        await loadScriptFonts();
        final b = WordBench(await WordBench.loadCatalog(), track), hands = handsOf(heldOut()).entries.toList();
        Future<Assessment> read(List<GradingStroke> ink, String written, String asked, {Look? look}) async => b.grader.read(
          await b.grade(ink, written, asked),
          strokes: ink,
          frame: b.frameOf(written),
          word: asked,
          style: b.style,
          script: b.info.gradingKey,
          track: track,
          // Nothing here depends on how busy the computer is.
          look: look ?? Look(limit: const Duration(minutes: 1)),
        );
        final words = [for (final w in b.words) if (w.runes.length > 1 && !w.contains(' ')) w];
        var n = 0, strict = 0, reads = 0, wrong = 0, wrongStrict = 0, asked = 0;
        for (var i = 0; i < 8; i++) {
          final w = words[i * words.length ~/ 8], f = b.frameOf(w);
          for (var seed = 0; seed < 2; seed++) {
            final r = math.Random(i * 10 + seed);
            var tidy = await b.write(w, i * 10 + seed);
            if (track == 'latn-es') {
              final MapEntry(key: id, value: hand) = hands[(i * 2 + seed) % hands.length];
              final ink = printWord(w, id, hand, r);
              if (ink == null) continue;
              final k = .536 / 5.2 * f.unit;
              tidy = [for (final l in ink.strokes) GradingStroke([for (final p in l) GPoint(f.box.centerX - f.unit + p.x * k, f.baselineY + p.y * k)])];
            }
            final ink = ugly(tidy, f.unit, .8, r);
            final a = await read(ink, w, w);
            expect(a.readable || !a.legible, isTrue, reason: 'what is right can be read');
            expect((await b.grade(ink, w, w)).readable, a.legible, reason: 'only Scribbles read');
            final given = await read(ink, w, w, look: Look(cancelled: () => true));
            expect(given.readable, a.legible, reason: 'given up, the plain verdict stands');
            n++;
            if (a.legible) strict++;
            if (a.readable) reads++;
            final cs = [for (final c in w.runes) String.fromCharCode(c)], other = b.letters[r.nextInt(b.letters.length)];
            for (final (ink, o) in [
              (cutShort(ink, .4), w),
              (ink, ([...cs]..insert(r.nextInt(cs.length + 1), other)).join()),
              if (!cs.contains(other)) (ink, ([...cs]..[r.nextInt(cs.length)] = other).join()),
              (scrawl(ink, r), w),
            ]) {
              final a = await read(ink, w, o);
              asked++;
              if (a.legible) wrongStrict++;
              if (a.readable) wrong++;
            }
          }
        }
        debugPrint('$track: right $strict > $reads of $n, wrong $wrongStrict > $wrong of $asked');
        expect(reads / n, greaterThanOrEqualTo(least));
        expect((wrong - wrongStrict) / asked, lessThanOrEqualTo(.07));
      });
    }, timeout: const Timeout(Duration(minutes: 4)));
  }
}
