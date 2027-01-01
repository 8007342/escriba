/// A joined Latin word that is neither clearly right nor clearly wrong:
/// compared by eye, counted as nothing (`nf-pace-and-hands` D7).
library;

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

/// Says of every attempt that only the eye can compare it, until [readable].
class EyeGrader extends FakeGrader {
  bool readable = false;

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
  }) async => readable
      ? super.grade(strokes: strokes, frame: frame, glyph: glyph, style: style)
      : const Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: [], judge: Assessment.eye);
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  Future<(PracticeController, dynamic, learning.Card)> open(WidgetTester tester, EyeGrader g) async {
    final s = await testServices(grader: g, profile: calibratedProfile(targets: ['latn-fr']));
    addTearDown(s.dispose);
    final p = (await pumpReal(tester, const Size(1180, 820), s)).practice as PracticeController..setAutoAdvance(false);
    final word = s.wordsFor('latn-fr').firstWhere((w) => w.text.length > 3);
    final card = learning.Card(
      itemId: word.item.id,
      script: 'latn-fr',
      assistance: learning.Assistance.copy,
      isNew: false,
      isReview: false,
      isWord: true,
    );
    p.present(card);
    await tester.pump(const Duration(milliseconds: 400));
    return (p, s, card);
  }

  Future<void> write(WidgetTester tester, PracticeController p, int second) async {
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration(seconds: second), ms: 100);
    await p.submitAttempt();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 3));
  }

  testWidgets('it is no pass and no failure, and nothing is kept', (tester) async {
    final (p, s, card) = await open(tester, EyeGrader());
    final before = Map.of(s.states as Map<String, learning.ItemState>);
    await write(tester, p, 1);
    expect(p.feedback!.compare, isTrue);
    expect(find.byKey(const Key('verdict-wrong')), findsNothing);
    expect(find.byKey(const Key('verdict-correct')), findsNothing);
    expect(p.reward, isNull);
    // It waits for the learner: nothing moves on by itself.
    expect(p.plannerCard, same(card));
    p.next();
    await tester.pump(const Duration(milliseconds: 400));
    expect(p.plannerCard, isNot(same(card)));
    expect(s.states, before);
    expect(await s.repo.attempts(), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('written again in a way that can be read, it is a first attempt', (tester) async {
    final g = EyeGrader();
    final (p, s, _) = await open(tester, g);
    await write(tester, p, 1);
    await tester.tap(find.byKey(const Key('ink-reset')));
    await tester.pump(const Duration(milliseconds: 300));
    g.readable = true;
    await write(tester, p, 8);
    expect(p.feedback!.legible, isTrue);
    expect(p.feedback!.compare, isFalse);
    expect(p.done, 1);
    final kept = await s.repo.attempts();
    expect(kept, hasLength(1));
    expect(kept.single.meta['retry'], isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('compared by eye, a word does not come back in the session', (tester) async {
    final s = await testServices(grader: EyeGrader(), profile: calibratedProfile(targets: ['latn-fr']));
    addTearDown(s.dispose);
    for (final i in s.itemsFor('latn-fr')) {
      await s.saveState(learning.ItemState.placed(i.stateKey, DateTime.now().subtract(const Duration(days: 40)),
          score: 0.9, scheduler: learning.ReviewScheduler(enableFuzzing: false)));
    }
    final p = (await pumpReal(tester, const Size(1180, 820), s)).practice as PracticeController..setAutoAdvance(false);
    Future<void> toCard(bool Function(learning.Card) f) async {
      for (var i = 0; i < 80 && (p.plannerCard == null || !f(p.plannerCard!)); i++) {
        p.plannerCard == null ? p.anotherRound() : p.recordForTest(p.plannerCard!, legible: true);
      }
      await tester.pump(const Duration(milliseconds: 400));
    }

    final seen = <String>{};
    for (var k = 0; k < 3; k++) {
      await toCard((c) => c.isWord);
      final id = p.plannerCard!.itemId;
      expect(seen, isNot(contains(id)));
      await write(tester, p, 1 + 7 * k);
      expect(p.feedback!.compare, isTrue);
      p.next();
      seen.add(id);
    }
    for (var i = 0; i < 60; i++) {
      if (p.plannerCard == null) p.anotherRound();
      if (p.plannerCard == null) break;
      expect(seen, isNot(contains(p.plannerCard!.itemId)));
      p.recordForTest(p.plannerCard!, legible: true);
    }
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
  });
}
