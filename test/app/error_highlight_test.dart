// Error highlight after a check (practice-session spec, "Error highlight"
// and "Model on the attempt").
import 'package:escriba/app/practice_controller.dart' show highlightView;
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/notebook/pages/error_highlight.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

/// A highlight over the first stroke's ink (extra) with a missing part
/// beside it and the font model placed on the ink.
InkHighlight fakeHighlight(List<GradingStroke> strokes) {
  final pts = [for (final p in strokes.first.points) P2(p.x, p.y)];
  return InkHighlight(
    extra: [pts],
    missing: [
      [pts.first + const P2(20, 0), pts.last + const P2(20, 0)],
    ],
    model: [pts],
    fontTransform: const ModelTransform(1, 0, 1, 0, 0),
  );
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
    expect(p.highlight.extra, hasLength(1));
    expect(p.highlight.missing, hasLength(1));
    expect(p.highlight.hasErrors, isTrue);
    expect(p.showModel, isTrue, reason: 'the model shows at once on a not-legible attempt');
    expect(p.highlight.modelGlyph, isNotNull);
    // The highlight sits on the learner's ink, inside the target slot.
    final slot = tester.getRect(find.byKey(const Key('slot-target')));
    final ink = tester.getTopLeft(find.byKey(const Key('error-highlight'))) + p.highlight.extra.first.first;
    expect(slot.inflate(2).contains(ink), isTrue, reason: '$ink in $slot');

    await tester.tap(find.byKey(const Key('practice-model')));
    await tester.pump();
    expect(painter(tester).showModel, isFalse);
    expect(find.bySemanticsLabel('compare with the model'), findsOneWidget);
    expect(find.byKey(const Key('error-highlight')), findsOneWidget, reason: 'the errors stay marked');
  });

  testWidgets('a legible attempt shows no error marks, and the model only on request', (tester) async {
    await writeAndCheck(tester, FakeGrader(highlight: fakeHighlight));
    expect(find.byKey(const Key('error-highlight')), findsNothing);
    await tester.tap(find.byKey(const Key('practice-model')));
    await tester.pump();
    final p = painter(tester);
    expect(p.showModel, isTrue);
    expect(p.highlight.hasErrors, isFalse);
    expect(p.highlight.extra, isEmpty, reason: 'regions are only kept for a not-legible attempt');
  });

  testWidgets('no highlight without regions or a model', (tester) async {
    await writeAndCheck(tester, FakeGrader(legible: false, feedbackKeys: [FeedbackKeys.shape]));
    expect(find.byKey(const Key('error-highlight')), findsNothing);
    expect(find.byKey(const Key('practice-model')), findsNothing);
  });

  test('a right letter of its own shape has no error marks, and offers the model without laying it on', () {
    const h = InkHighlight(extra: [[P2(0, 0), P2(9, 9)]], missing: [[P2(0, 0), P2(9, 9)]], model: [[P2(0, 0), P2(9, 9)]]);
    final v = highlightView(
      const Assessment(legible: true, scores: Stage0Scores.zero, feedbackKeys: [], highlight: h, ownShape: true),
      const [],
      'a',
    )!;
    expect((v.hasErrors, v.hasModel, v.ownShape), (false, true, true));
  });

  test('highlightView keeps rejected strokes on any attempt, regions only when not legible', () {
    final strokes = [
      const GradingStroke([GPoint(0, 0), GPoint(10, 10)]),
      const GradingStroke([GPoint(20, 0), GPoint(20, 30)]),
    ];
    final h = fakeHighlight(strokes).withStrokes(const [1]);
    const scores = Stage0Scores(shape: .9, proportion: .9, position: .9, coverage: .9, extraInk: 0);
    final ok = highlightView(Assessment(legible: true, scores: scores, feedbackKeys: const [], highlight: h), strokes, 'а')!;
    expect(ok.extra, isEmpty);
    expect(ok.missing, isEmpty);
    expect(ok.strokes.single, [const Offset(20, 0), const Offset(20, 30)]);
    expect(ok.modelTransform, (1.0, 0.0, 1.0, 0.0, 0.0));
    final bad = highlightView(Assessment(legible: false, scores: scores, feedbackKeys: const [], highlight: h), strokes, 'а')!;
    expect(bad.extra, hasLength(1));
    expect(bad.missing, hasLength(1));
    expect(bad.hasErrors, isTrue);
    expect(
      highlightView(const Assessment(legible: false, scores: scores, feedbackKeys: []), strokes, 'а'),
      isNull,
    );
  });
}
