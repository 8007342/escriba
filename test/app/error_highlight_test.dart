// Error highlight after a check (practice-session spec, "Error highlight"
// and "Model on the attempt").
import 'package:escriba/app/view_models.dart' show FeedbackTone, InkHighlightView, InkMark, MarkForm;
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/notebook/pages/error_highlight.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

/// The first stroke's ink lies on the model, a part of which is missing
/// beside it.
InkHighlight fakeHighlight(List<GradingStroke> strokes) {
  final pts = [for (final p in strokes.first.points) P2(p.x, p.y)];
  final gap = [pts.first + const P2(20, 0), pts.last + const P2(20, 0)];
  return InkHighlight(missing: [gap], model: [pts, gap], fontTransform: const ModelTransform(1, 0, 1, 0, 0));
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  Future<void> writeAndCheck(WidgetTester tester, FakeGrader grader) async {
    final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['cyrl']));
    await pumpReal(tester, const Size(1280, 800), s);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await tester.tap(find.byKey(const Key('practice-check')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('feedback')), findsOneWidget);
  }

  ErrorHighlightPainter painter(WidgetTester tester) =>
      tester.widget<CustomPaint>(find.byKey(const Key('error-highlight'))).painter! as ErrorHighlightPainter;

  testWidgets('a wrong attempt is marked on the ink with the model over it, and the model can be hidden', (tester) async {
    await writeAndCheck(tester, FakeGrader(legible: false, feedbackKeys: [FeedbackKeys.shape], highlight: fakeHighlight));
    expect(find.byKey(const Key('error-highlight')), findsOneWidget);
    final p = painter(tester);
    expect([for (final m in p.highlight.marks) (m.form, m.tone)], [(MarkForm.ghost, FeedbackTone.problem)]);
    expect(find.byKey(const Key('feedback-note-0')), findsOneWidget, reason: 'the marks belong to a sentence');
    expect(p.showModel, isTrue, reason: 'the model shows at once on a not-legible attempt');
    expect(p.highlight.modelGlyph, isNotNull);
    // The highlight sits on the learner's ink, inside the target slot.
    final slot = tester.getRect(find.byKey(const Key('slot-target')));
    final ink = tester.getTopLeft(find.byKey(const Key('error-highlight'))) + p.highlight.marks.single.points.first;
    expect(slot.inflate(2).contains(ink), isTrue, reason: '$ink in $slot');

    await tester.tap(find.byKey(const Key('practice-model')));
    await tester.pump();
    expect(painter(tester).showModel, isFalse);
    expect(find.bySemanticsLabel('compare with the model'), findsOneWidget);
    expect(find.byKey(const Key('error-highlight')), findsOneWidget, reason: 'the place stays marked');
  });

  testWidgets('an attempt with nothing to say is not marked, and shows the model only on request', (tester) async {
    await writeAndCheck(tester, FakeGrader(highlight: fakeHighlight));
    expect(find.byKey(const Key('error-highlight')), findsNothing);
    await tester.tap(find.byKey(const Key('practice-model')));
    await tester.pump();
    final p = painter(tester);
    expect(p.showModel, isTrue);
    expect(p.highlight.marks, isEmpty);
  });

  testWidgets('no highlight without regions or a model', (tester) async {
    await writeAndCheck(tester, FakeGrader(legible: false, feedbackKeys: [FeedbackKeys.shape]));
    expect(find.byKey(const Key('error-highlight')), findsNothing);
    expect(find.byKey(const Key('practice-model')), findsNothing);
  });

  testWidgets('what could be better is marked in yellow on an attempt that passed', (tester) async {
    await writeAndCheck(tester, FakeGrader(detail: leaning));
    final m = painter(tester).highlight.marks.single;
    expect((m.form, m.tone), (MarkForm.swash, FeedbackTone.maybe));
  });

  testWidgets('every mark can be painted, at any size', (tester) async {
    for (final side in [40.0, 400.0]) {
      final line = [Offset(side * .2, side * .2), Offset(side * .7, side * .8)];
      await tester.pumpWidget(Center(
        child: CustomPaint(
          size: Size.square(side),
          painter: ErrorHighlightPainter(
            highlight: InkHighlightView(marks: [
              for (final f in MarkForm.values)
                for (final t in FeedbackTone.values) ...[
                  InkMark(f, line, tone: t),
                  InkMark(f, [line.first], tone: t, radius: 4, main: false),
                ],
            ]),
            box: Offset.zero & Size.square(side),
            unit: side,
            baselineY: side * .8,
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
    }
  });
}
