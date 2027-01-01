// Print or cursive is right from the first card (nf-pace-and-hands D7), for
// every script with two hands, with the real grader and letters written in
// the font of the hand.
import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/card/breath_layer.dart' show BreathPainter;
import 'package:escriba/notebook_ui/notebook_ui.dart' show PenMark;
import 'package:escriba/storage/storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../grading/variant_harness.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'app_helpers.dart';

/// Grades every letter as if it had been written in [hand].
class _WrittenIn extends FakeGrader {
  _WrittenIn(this.hand);
  String hand;

  @override
  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    List<String> competitors = const [],
    String? styleKey,
    StyleProfile? profile,
    RefGlyph? reference,
    bool forReading = false,
  }) async {
    final a = await super.grade(strokes: strokes, frame: frame, glyph: glyph, style: style, styleKey: styleKey);
    return styleKey == hand ? a : a.copyWith(otherHand: hand);
  }
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  Future<AppServices> beginner(String script, {FakeGrader? grader, AgeBand age = AgeBand.adult}) async {
    final s = await testServices(grader: grader, profile: calibratedProfile(targets: [script]).copyWith(ageBand: age));
    await s.handFontsLoaded();
    return s;
  }

  for (final script in ['cyrl', 'hebr', 'latn-en', 'latn-es', 'latn-fr']) {
    testWidgets('$script: the first letters are right in cursive', (tester) async {
      await tester.runAsync(() async {
        final s = await beginner(script);
        final info = ScriptInfo.of(script);
        final second = s.secondHandOf(script)!;
        final grader = HandwritingGrader();
        final frame = harnessFrame();
        final print = s.modelStyle(script);
        final style = TextStyle(height: 1, fontFamily: print.fontFamily);
        final cursive = TextStyle(height: 1, fontFamily: second.styleFor(script).fontFamily);
        final items = learningItemsFor(s.catalog, script).take(10);
        final refused = <String>[];
        for (final i in items) {
          final g = s.catalog.item(i.id)!.glyph;
          if (g.runes.length != 1 || second.shapeOf(g) == null) continue;
          final ink = strokesFromMask(await grader.renderer.render(g, cursive, frame), frame, Variant('hand', natural(2)));
          final a = await grader.grade(
            strokes: ink,
            frame: frame,
            glyph: g,
            style: style,
            styleKey: print.id,
            otherHands: s.otherHandsOf(print.id, g, frame.unit),
            profile: StyleProfile.forStyle(print.id, info.gradingKey),
          );
          if (!a.legible) refused.add(g);
        }
        // The q of the French model is a g to the grader: neither clearly.
        expect(refused, script == 'latn-fr' ? anyOf(isEmpty, ['q']) : isEmpty);
      });
    });
  }

  for (final age in AgeBand.values) {
    testWidgets('${age.name}: the first card, written in cursive, is right and kept there', (tester) async {
      final s = (await tester.runAsync(() => beginner('cyrl', grader: _WrittenIn('cyrl-cursive'), age: age)))!;
      final p = (await pumpReal(tester, const Size(820, 1180), s)).practice as PracticeController;
      expect(p.card!.hand, isNotNull, reason: 'the tag is there from card one');
      expect(p.card!.hand!.name, 'print');
      expect(p.canSwitchHand, isTrue);
      final id = p.plannerCard!.itemId;
      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero, ms: 10);
      await tester.tap(find.byKey(const Key('practice-check')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(p.feedback!.legible, isTrue);
      expect(s.states.keys, contains('$id@cyrl-cursive'));
      expect(s.states[id], isNull, reason: 'nothing is noted against print');
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('two letters in cursive: the next card shows cursive', (tester) async {
    final s = (await tester.runAsync(() => beginner('cyrl', grader: _WrittenIn('cyrl-cursive'))))!;
    final p = (await pumpReal(tester, const Size(820, 1180), s)).practice as PracticeController;
    final models = <String?>[];
    for (var n = 0; n < 3; n++) {
      models.add(p.card!.target.modelFontFamily);
      if (n == 2) break;
      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero, ms: 10);
      await tester.tap(find.byKey(const Key('practice-check')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(p.card!.target.modelFontFamily, models.last, reason: 'never under the pen');
      p.next();
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(models, [ScriptFontFamilies.notoSans, ScriptFontFamilies.notoSans, ScriptFontFamilies.marckScript]);
    expect(p.card!.hand!.name, 'cursive');
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a change of hand fades the model in, within what the hints show', (tester) async {
    final s = (await tester.runAsync(() => beginner('cyrl')))!;
    final p = (await pumpReal(tester, const Size(820, 1180), s)).practice as PracticeController;
    BreathPainter painter() => tester.widget<CustomPaint>(find.byKey(const Key('breath-layer'))).painter! as BreathPainter;
    await tester.pump(const Duration(seconds: 1));
    expect(painter().shown, 1);
    p.switchHand();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(painter().shown, inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painter().shown, 1);
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpWidget(const SizedBox());
  });

  test('a tap on the tag chooses that hand, and it stays chosen', () async {
    final s = await beginner('hebr');
    final p = PracticeController(s);
    p.switchHand();
    expect(s.handChoice('hebr'), HandChoice.second);
    expect(p.card!.hand!.name, 'cursive');
    expect(PracticeController(s).card!.hand!.name, 'cursive');
  });

  test('the setting of before still counts: put off meant print', () async {
    final s = await beginner('cyrl');
    expect(s.handChoice('cyrl'), HandChoice.auto);
    await s.setSetting('hands', {'cyrl': 'paused'});
    expect(s.handChoice('cyrl'), HandChoice.first);
    await s.setHandChoice('cyrl', HandChoice.auto);
    expect(s.handChoice('cyrl'), HandChoice.auto);
  });

  for (final adult in [true, false]) {
    testWidgets(adult ? 'known, untidy: amber and not counted' : 'a child has two answers', (tester) async {
      final grader = _NearMiss();
      final s = (await tester.runAsync(() => beginner('cyrl', grader: grader, age: adult ? AgeBand.adult : AgeBand.child)))!;
      for (final i in s.itemsFor('cyrl').take(12)) {
        await s.saveState(learning.ItemState.placed(i.stateKey, DateTime.now().subtract(const Duration(days: 40)),
            score: 0.9, scheduler: learning.ReviewScheduler(enableFuzzing: false)));
      }
      final p = (await pumpReal(tester, const Size(820, 1180), s)).practice as PracticeController;
      while (p.plannerCard!.isWord || p.plannerCard!.assistance != learning.Assistance.recall) {
        p.recordForTest(p.plannerCard!, legible: true);
        if (p.plannerCard == null) p.anotherRound();
      }
      await tester.pump(const Duration(milliseconds: 500));
      final id = p.plannerCard!.itemId, before = '${s.states[id]!.toJson()}';
      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero, ms: 10);
      await tester.tap(find.byKey(const Key('practice-check')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(p.feedback!.untidy, adult);
      expect(p.reward, isNull);
      expect(find.byKey(const Key('verdict-untidy')), adult ? findsOneWidget : findsNothing);
      expect(tester.widget<PenMark>(find.byKey(const Key('attempt-mark'))).untidy, adult);
      expect(p.feedback!.legible, isFalse);
      expect(p.feedback!.verdictTone, adult ? FeedbackTone.maybe : FeedbackTone.problem);
      if (adult) expect('${s.states[id]!.toJson()}', before);
      await tester.pump(const Duration(seconds: 5));
    });
  }
}

/// Every letter is nearly there, and no other letter fits better.
class _NearMiss extends FakeGrader {
  @override
  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    List<String> competitors = const [],
    String? styleKey,
    StyleProfile? profile,
    RefGlyph? reference,
    bool forReading = false,
  }) async => const Assessment(
    legible: false,
    scores: Stage0Scores(shape: 0.65, proportion: 1, position: 1, coverage: 0.7, extraInk: 0.1, iou: 0, match: 0.65),
    feedbackKeys: [FeedbackKeys.shape],
  );
}
