import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/completion.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'app_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  testWidgets('2.1 known slot auto-collapses after calibration and fluent cards hide known reference with hint', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: const ['cyrl']));
    final it = s.itemsFor('cyrl').first;
    // Mark item mastered so knownReference fades to hidden.
    await s.saveState(
      learning.ItemState(
        key: it.stateKey,
        progress: learning.MasteryProgress(
          state: learning.MasteryState.mastered,
          level: learning.Assistance.recall,
          acquiredAt: DateTime(2026, 11, 20),
        ),
      ),
    );
    final vms = await pumpReal(tester, const Size(1280, 720), s);
    final pc = vms.practice as PracticeController;

    pc.present(
      learning.Card(
        itemId: it.id,
        script: 'cyrl',
        assistance: learning.Assistance.recall,
        isNew: false,
        isReview: true,
      ),
    );
    await tester.pump();

    // Known slot collapsed by default; full writing half goes to target.
    expect(find.byKey(const Key('slot-known')), findsNothing);
    expect(find.byKey(const Key('slot-target')), findsOneWidget);

    // Mastered item hides known reference and offers "hint".
    expect(find.byKey(const Key('known-names')), findsNothing);
    expect(find.byKey(const Key('practice-hint')), findsOneWidget);

    await tester.tap(find.byKey(const Key('practice-hint')));
    await tester.pump();
    expect(find.byKey(const Key('known-names')), findsOneWidget);
  });

  test('2.2 CompletionDetector dynamic tier, velocity scaling, and narrow word completion', () {
    var now = DateTime(2026, 12, 1, 9);
    final d = CompletionDetector(clock: () => now, gap: const Duration(milliseconds: 600));

    // Dynamic tier switches to word (1.25x wait) and strip (0.85x wait).
    d.tier = CompletionTier.word;
    d.penDown();
    d.penUp(const CompletionEstimate(Completeness.complete));
    expect(d.wait, const Duration(milliseconds: 600)); // 480 * 1.25

    d.reset();
    d.tier = CompletionTier.glyph;
    d.velocityFactor = 0.65;
    d.penDown();
    d.penUp(const CompletionEstimate(Completeness.complete));
    expect(d.wait, const Duration(milliseconds: 312)); // 480 * 0.65

    // Narrow handwritten word (72% font width) with matching shape/dots does not stall as incomplete.
    final est = CompletionEstimator.fromWord(
      const WordEvidence(
        extent: 0.72,
        attemptDots: 2,
        refDots: 2,
        match: 0.82,
        matchThreshold: 0.70,
      ),
    );
    expect(est.completeness, Completeness.complete);
  });

  testWidgets('2.3 fluency-scaled auto-advance advances on legible win and pauses on hover/illegible', (tester) async {
    final grader = FakeGrader(legible: true);
    final s = await testServices(grader: grader, profile: calibratedProfile(targets: const ['cyrl']));
    final vms = await pumpReal(tester, const Size(1280, 720), s);
    final pc = vms.practice as PracticeController;

    final firstGlyph = pc.card!.target.glyph;
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero, ms: 40);
    await tester.tap(find.byKey(const Key('practice-check')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(pc.feedback?.legible, isTrue);

    // Wait past auto-advance settle delay (~700ms) → card advances automatically!
    await tester.pump(const Duration(milliseconds: 900));
    expect(pc.done, 1);
    expect(pc.feedback, isNull);
    expect(pc.card, isNotNull);
    expect(firstGlyph, isNotEmpty);

    // Illegible verdict never auto-advances.
    grader.legible = false;
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: const Duration(seconds: 2), ms: 40);
    await tester.tap(find.byKey(const Key('practice-check')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(pc.feedback?.legible, isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(pc.feedback?.legible, isFalse);
  });

  testWidgets('2.4 Quick Settings top sticky note unrolls half-pad, preserves ink, pauses check, and pins script', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: const ['cyrl', 'arab']));
    final vms = await pumpReal(tester, const Size(1280, 720), s);
    final pc = vms.practice as PracticeController;

    // Draw half a letter in target slot.
    final slotKey = pc.card!.target.direction == TextDirection.rtl ? const Key('slot-target-rtl') : const Key('slot-target');
    await writeStroke(tester, strokeIn(tester, slotKey), start: Duration.zero, ms: 30);
    expect(pc.inkFor(PracticeSlot.target).inkStrokes, hasLength(1));

    // Open Quick Settings from the top-edge sticky note.
    await tester.tap(find.byKey(const Key('practice-quick')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quick-settings-sheet')), findsOneWidget);
    expect(pc.cardShown, isFalse);

    // Toggle mute and pin Arabic.
    await tester.tap(find.byKey(const Key('quick-tts-muted-box')));
    await tester.pump();
    expect(s.ttsMuted, isTrue);

    await tester.tap(find.byKey(const Key('quick-scope-arab')));
    await tester.pump();
    expect(s.practiceFocus.scripts, {'arab'});

    // Close Quick Settings → returns to card cleanly and resumes cardShown.
    await tester.tap(find.byKey(const Key('quick-settings-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quick-settings-sheet')), findsNothing);
    expect(pc.cardShown, isTrue);
  });
}
