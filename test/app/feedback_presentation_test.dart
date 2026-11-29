// Feedback tones on screen and the feedback line's fit at common sizes
// (notepad-shell / practice-session "Immediate feedback" tones).
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

const sizes = {
  'laptop 1280×720': Size(1280, 720),
  'desktop 1920×1080': Size(1920, 1080),
  'tablet portrait 800×1280': Size(800, 1280),
  'phone 390×844': Size(390, 844),
};

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  Future<void> check(WidgetTester tester, Size size, FakeGrader grader, {int ms = 120}) async {
    final s = await testServices(
      grader: grader,
      profile: calibratedProfile(targets: ['cyrl']),
    );
    await pumpReal(tester, size, s);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero, ms: ms);
    await tester.tap(find.byKey(const Key('practice-check')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('feedback')), findsOneWidget);
  }

  Color noteColor(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).style!.color!;
  PenMark mark(WidgetTester tester, String key) => tester.widget<PenMark>(find.byKey(Key(key)));

  for (final MapEntry(key: label, value: size) in sizes.entries) {
    testWidgets('legible with things to improve: green ✓, amber notes, nothing clipped ($label)', (tester) async {
      await check(tester, size, FakeGrader(feedbackKeys: [FeedbackKeys.baseline, FeedbackKeys.slant]));
      expect(tester.takeException(), isNull);
      expect(mark(tester, 'verdict-correct').tone, FeedbackTone.good);
      expect(mark(tester, 'attempt-mark').tone, FeedbackTone.good, reason: 'the attempt itself is marked too');
      expect(noteColor(tester, 'sit it on the line'), FeedbackInk.amber);
      // The verdict and pace line has the full width; it shrinks rather
      // than running under the thumbs (it was clipped there at 1280×720).
      final fb = tester.getRect(find.byKey(const Key('feedback')));
      final verdict = tester.getRect(find.byKey(const Key('feedback-verdict')));
      final up = tester.getRect(find.byKey(const Key('rate-up')));
      final down = tester.getRect(find.byKey(const Key('rate-down')));
      expect(verdict.right, lessThanOrEqualTo(fb.right + 0.5), reason: '$verdict in $fb');
      expect(verdict.overlaps(up) || verdict.overlaps(down), isFalse, reason: 'verdict $verdict, thumbs $up');
      final note = tester.getRect(find.byKey(const Key('feedback-note-0')));
      expect(note.overlaps(up), isFalse, reason: 'note $note, thumbs $up');
      expect((Offset.zero & size).contains(down.bottomRight - const Offset(1, 1)), isTrue);
      // The whole line is laid out: no text cut off or faded at the end.
      final p = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.byKey(const Key('feedback-verdict')), matching: find.byType(RichText)),
      );
      expect(p.getMaxIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5));
      final text = tester.widget<Text>(find.byKey(const Key('feedback-verdict'))).textSpan!.toPlainText();
      expect(text, startsWith('good!'));
    });
  }

  testWidgets('illegible: red ✗ and red circled notes', (tester) async {
    await check(
      tester,
      const Size(1280, 720),
      FakeGrader(legible: false, feedbackKeys: [FeedbackKeys.strokeOrder, FeedbackKeys.shape]),
    );
    expect(mark(tester, 'verdict-wrong').tone, FeedbackTone.problem);
    expect(mark(tester, 'attempt-mark').correct, isFalse);
    expect(noteColor(tester, 'stroke order: watch the demo'), FeedbackInk.red);
    expect(noteColor(tester, 'look at the model again'), FeedbackInk.red);
    expect(find.byKey(const Key('rate-up')), findsNothing);
  });

  testWidgets('clean and beautiful: blue ✓ with a star and a blue note', (tester) async {
    await check(tester, const Size(1920, 1080), FakeGrader(beauty: 0.9));
    expect(mark(tester, 'verdict-correct').tone, FeedbackTone.excellent);
    expect(noteColor(tester, 'lovely shape'), FeedbackInk.blue);
    expect(find.textContaining('excellent!'), findsOneWidget);
  });

  testWidgets('clean and legible: a green note', (tester) async {
    await check(tester, const Size(390, 844), FakeGrader(beauty: 0.5));
    expect(mark(tester, 'verdict-correct').tone, FeedbackTone.good);
    expect(noteColor(tester, 'easy to read'), FeedbackInk.green);
  });
}
