import 'package:escriba/app/script_info.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/grading/handwriting_grader.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'ref_loader_test.dart' show SpaFallbackBundle;
import 'word_harness.dart';

/// 我 國 學: the Traditional track shows the Taiwan order and accepts the
/// mainland one too; the Simplified track knows the mainland order only.
void main() {
  final loader = RefGlyphLoader(bundle: SpaFallbackBundle());
  Future<RefGlyph> ref(String track, String g) async => (await loader.find(g, ScriptInfo.of(track).refSets))!;

  /// The accepted order of the Taiwan strokes, which is the mainland's.
  List<T> mainland<T>(RefGlyph r, List<T> strokes) => [for (final i in r.acceptedOrders.single) strokes[i]];

  /// The middle of a stroke, to tell strokes apart across two drawings.
  P2 middle(RefStroke s) => resample(s.median, 9)[4];

  test('the Taiwan order comes first, and the accepted one is that of the mainland data', () async {
    for (final g in ['我', '國', '學']) {
      final tw = await ref('hant', g), cn = (await loader.load('han', g))!;
      expect(tw.source, contains('Taiwan order'));
      expect(tw.strokes, hasLength(cn.strokes.length));
      expect(tw.acceptedOrders.single.toSet(), hasLength(tw.strokes.length));
      final same = mainland(tw, tw.strokes);
      for (final (i, s) in same.indexed) {
        expect(middle(s).distanceTo(middle(cn.strokes[i])), lessThan(0.12), reason: '$g stroke $i');
      }
    }
    // The dot of 我 before the last falling stroke; the crosses of 學 first.
    final wo = await ref('hant', '我');
    expect(wo.strokes[5].length, lessThan(wo.strokes[6].length));
    // The rest is shared with the Simplified track.
    expect((await ref('hant', '花')).strokes, hasLength(7));
    expect((await ref('hant', '人')).source, contains('Make Me a Hanzi'));
  });

  test('the track decides whose order is looked up', () {
    expect(ScriptInfo.refSetsForGrading('hant').first, 'hant');
    expect(ScriptInfo.refSetsForGrading('hans'), isNot(contains('hant')));
    expect(ScriptInfo.refSetsForGrading('hani'), ScriptInfo.refSetsForGrading('hans'));
    for (final shownOnly in ['hebr', 'arab', 'latn', 'cyrl', 'cyrl-mk', 'latn-en']) {
      expect(ScriptInfo.refSetsForGrading(shownOnly), isEmpty, reason: shownOnly);
    }
  });

  testWidgets('both orders pass on the Traditional track, alone and in a word', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      installScriptFonts();
      final cat = await WordBench.loadCatalog();
      final hant = WordBench(cat, 'hant'), hans = WordBench(cat, 'hans');
      Future<List<String>> notes(WordBench b, String w, List<GradingStroke> ink) async {
        final a = await b.grade(ink, w, w);
        expect(a.legible, isTrue, reason: w);
        expect((await b.estimate(ink, w)).completeness, Completeness.complete, reason: w);
        return a.feedbackKeys;
      }

      for (final (g, w) in [('我', '我人'), ('國', '國人'), ('學', '學人')]) {
        final r = await ref('hant', g);
        final n = r.strokes.length;
        for (final text in [g, w]) {
          final ink = await hant.write(text, 1);
          final cn = [...mainland(r, ink.take(n).toList()), ...ink.skip(n)];
          expect(await notes(hant, text, ink), isNot(contains(FeedbackKeys.strokeOrder)), reason: 'Taiwan $text');
          expect(await notes(hant, text, cn), isNot(contains(FeedbackKeys.strokeOrder)), reason: 'mainland $text');
          // Any other order still gets the note.
          final other = [ink[1], ink[0], ...ink.skip(2)];
          expect(await notes(hant, text, other), contains(FeedbackKeys.strokeOrder), reason: 'neither $text');
        }
      }
      final ink = await hans.write('我人', 1);
      expect(await notes(hans, '我人', ink), isNot(contains(FeedbackKeys.strokeOrder)));
      expect(await notes(hans, '我人', [...ink.take(5), ink[6], ink[5], ...ink.skip(7)]), contains(FeedbackKeys.strokeOrder));
    });
  });

  testWidgets('a single card of 我 accepts both', (tester) async {
    await tester.runAsync(() async {
      final r = await ref('hant', '我');
      const frame = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 164, unit: 160);
      final ink = [
        for (final s in r.strokes)
          GradingStroke([for (final (k, p) in resample(s.median, 24).indexed) GPoint(20 + p.x * 160, 23.2 + p.y * 160, tMicros: k * 8000)]),
      ];
      const matcher = StrokeOrderMatcher();
      for (final order in [ink, mainland(r, ink)]) {
        expect(matcher.match(order, frame, r).orderErrors, isEmpty);
      }
      expect(matcher.match([ink[1], ink[0], ...ink.skip(2)], frame, r).orderErrors, isNotEmpty);
    });
  });
}
