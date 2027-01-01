// Feedback tones on screen and the feedback line's fit at common sizes
// (notepad-shell / practice-session "Immediate feedback" tones).
import 'package:escriba/app/note_texts.dart';
import 'package:escriba/app/rewards.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/app/view_models.dart' show FeedbackNote;
import 'package:escriba/notebook/pages/card/teacher_note.dart';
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
    await Rewards.loadPraise();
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

  RenderParagraph sentence(WidgetTester tester) => tester.renderObject<RenderParagraph>(
    find.descendant(of: find.byKey(const Key('feedback-note-0')), matching: find.byType(RichText)),
  );
  TextSpan spanOf(RenderParagraph p, String text) {
    TextSpan? found;
    // Its style is that of the span round it.
    void look(InlineSpan s) {
      if (s is! TextSpan) return;
      if (s.style != null && s.toPlainText() == text) found = s;
      s.children?.forEach(look);
    }

    look(p.text);
    return found!;
  }

  for (final MapEntry(key: label, value: size) in sizes.entries) {
    testWidgets('legible with something to improve: green ✓, one yellow sentence, whole and readable ($label)', (tester) async {
      await check(tester, size, FakeGrader(beauty: 0.5, detail: leaning));
      expect(tester.takeException(), isNull);
      expect(mark(tester, 'verdict-correct').tone, FeedbackTone.good);
      expect(mark(tester, 'attempt-mark').tone, FeedbackTone.good, reason: 'the attempt itself is marked too');
      final p = sentence(tester);
      expect(p.text.toPlainText(), contains(noteTexts['leansRight']!));
      expect(spanOf(p, noteTexts['leansRight']!).style!.color, FeedbackInk.amber);
      // Two rules at the most, no word cut, and no text too small to read.
      final fb = tester.getRect(find.byKey(const Key('feedback')));
      final m = RulesScope.of(tester.element(find.byKey(const Key('feedback'))));
      expect(p.didExceedMaxLines, isFalse, reason: '${p.size} ${p.text.toStringDeep()}');
      final size0 = spanOf(p, noteTexts['leansRight']!).style!.fontSize!;
      expect(size0, greaterThanOrEqualTo(m.smallSize * 0.88));
      final note = tester.getRect(find.byKey(const Key('feedback-note-0')));
      expect(note.height, lessThanOrEqualTo(2 * m.lineSpacing + 1));
      expect(note.right, lessThanOrEqualTo(fb.right + 0.5));
      final up = tester.getRect(find.byKey(const Key('rate-up')));
      final down = tester.getRect(find.byKey(const Key('rate-down')));
      expect(note.overlaps(up), isFalse, reason: 'note $note, thumbs $up');
      expect((Offset.zero & size).contains(down.bottomRight - const Offset(1, 1)), isTrue);
    });
  }

  testWidgets('illegible: red ✗ and one red sentence', (tester) async {
    await check(
      tester,
      const Size(1280, 720),
      FakeGrader(legible: false, feedbackKeys: [FeedbackKeys.shape]),
    );
    expect(mark(tester, 'verdict-wrong').tone, FeedbackTone.problem);
    expect(mark(tester, 'attempt-mark').correct, isFalse);
    final p = sentence(tester);
    expect(p.text.toPlainText(), noteTexts['different']);
    expect(spanOf(p, noteTexts['different']!).style!.color, FeedbackInk.red);
    expect(find.byKey(const Key('rate-up')), findsNothing);
  });

  testWidgets('every sentence fits on a phone, whole', (tester) async {
    await check(tester, const Size(390, 844), FakeGrader(legible: false, feedbackKeys: [FeedbackKeys.shape]));
    final context = tester.element(find.byKey(const Key('feedback-note-0')));
    final m = RulesScope.of(context), red = tester.getSize(find.byKey(const Key('feedback-note-0'))).width;
    final strip = tester.getSize(find.byKey(const Key('feedback'))).width - 1.4 * m.lineSpacing;
    expect(red, lessThanOrEqualTo(strip + 1));
    const yellow = {'larger', 'smaller', 'tooHigh', 'tooLow', 'centre', 'wider', 'narrower', 'leansRight', 'leansLeft', 'headlineShort', 'movement', 'strokeDirection', 'strokeOrder', 'strokeCount'};
    for (final MapEntry(:key, :value) in noteTexts.entries) {
      final text = value.replaceAll(RegExp('{(asked|letter|other)}'), 'щ').replaceAll(RegExp('{(want|have)}'), '12').replaceAll('{where}', ' above');
      final width = yellow.contains(key.split('.').first) ? strip - m.lineSpacing : strip;
      await tester.pumpWidget(RulesScope(
        metrics: m,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: SizedBox(width: width, child: SentenceOnRules(FeedbackNote(text, FeedbackTone.maybe)))),
        ),
      ));
      expect(sentence(tester).didExceedMaxLines, isFalse, reason: '$text in $width');
    }
  });

  testWidgets('a woah: blue ✓ with a star, and the praise in blue across both lines', (tester) async {
    await check(tester, const Size(1920, 1080), FakeGrader(even: 0.97));
    expect(mark(tester, 'verdict-correct').tone, FeedbackTone.excellent);
    final praise = find.byKey(const Key('praise-woah'));
    expect(tester.widget<Text>(praise).style!.color, FeedbackInk.blue);
    expect(find.textContaining('good!'), findsNothing);
  });

  testWidgets('good, with something to improve: the praise comes first where there is room', (tester) async {
    for (final size in const [Size(1180, 820), Size(390, 844)]) {
      await check(tester, size, FakeGrader(even: 0.92, detail: leaning));
      expect(mark(tester, 'verdict-correct').tone, FeedbackTone.good);
      final p = sentence(tester), said = p.text.toPlainText();
      expect(said, endsWith(noteTexts['leansRight']!));
      if (size.width > 1000) expect(said.length, greaterThan(noteTexts['leansRight']!.length), reason: 'praised as well');
    }
  });

  testWidgets('clean and legible: a green note', (tester) async {
    await check(tester, const Size(390, 844), FakeGrader(beauty: 0.5));
    expect(mark(tester, 'verdict-correct').tone, FeedbackTone.good);
    expect(noteColor(tester, 'easy to read'), FeedbackInk.green);
  });
}
