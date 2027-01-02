// What is said of a refused scribble: the same note, the same ladder, the note
// that stays while it is written again, remarks, and "but I wrote it right!"
// (`r4-feedback`).
import 'dart:convert';

import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import '../perf/idle_frames_test.dart' show expectIdle;
import 'scribble_app.dart';

const cat = 'es.home.5', arabic = 'ar.food.1';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  tearDown(() => ScribbleController.source = const ScribbleSource());

  late FakeGrader grader;
  late AppServices s;
  late ScribbleController c;

  /// The first stroke has a dashed part missing beside it.
  InkHighlight missing(List<GradingStroke> l) {
    final p = l.first.points.first;
    return InkHighlight(missing: [[P2(p.x + 20, p.y), P2(p.x + 60, p.y)]], model: [[P2(p.x, p.y), P2(p.x + 60, p.y)]]);
  }

  Future<void> open(WidgetTester tester, {Size size = ipad, bool Function(ScribbleSentence)? only, List<String> targets = const ['latn-es'], Map<String, Object?> settings = const {}}) async {
    ScribbleController.source = FileScribbles(only: only ?? sentenceOf(cat));
    grader = FakeGrader(legible: false, highlight: missing);
    s = await testServices(grader: grader, profile: calibratedProfile(targets: targets).copyWith(settings: {ScribbleKeys.deck: {'seed': 7}, ...settings}));
    final vms = await pumpReal(tester, size, s);
    c = scribblesOf(vms);
    await tester.pump(const Duration(milliseconds: 50));
    await toScribble(tester);
  }

  Future<void> refuse(WidgetTester tester) async {
    for (var i = 0; i < c.cells.length; i++) {
      await writeInBox(tester, c, cell: i);
    }
    await check(tester);
    expect(c.phase, ScribblePhase.wrong);
    // The grace of a check is over.
    await tester.pump(const Duration(milliseconds: 900));
  }

  Finder key(String k) => find.byKey(Key(k));
  String states() => jsonEncode({for (final e in s.states.entries) e.key: e.value.toJson()});

  testWidgets('the sentence stays, fainter, until the next check', (tester) async {
    for (final size in [ipad, portrait, phone]) {
      await open(tester, size: size);
      await refuse(tester);
      final said = c.feedback!.hints.single.text;
      final seen = <AttemptFeedbackView?>[];
      c.addListener(() {
        final v = c.feedback ?? c.keptFeedback;
        if (seen.isEmpty || !identical(seen.last, v)) seen.add(v);
      });
      // Another stroke beside the first.
      await writeInBox(tester, c, at: 0.7);
      expect(c.feedback, isNull);
      expect(c.keptFeedback!.hints.single.text, said);
      expect(key('feedback-kept'), findsOneWidget);
      expect(key('scribble-asked'), findsNothing);
      expect(key('scribble-after-refusal'), findsNothing);
      await check(tester);
      expect(c.feedback, isNotNull);
      expect(seen, hasLength(2), reason: 'the note kept, then the new one');
      await closeApp(tester, s);
    }
  });

  testWidgets('a mark goes with its strokes, the sentence does not; and nothing moves', (tester) async {
    await open(tester);
    await refuse(tester);
    await writeInBox(tester, c, at: 0.7);
    final said = c.keptFeedback!.hints.single.text;
    c.erase();
    await tester.pump();
    expect(c.keptFeedback!.hints.single.text, said);
    expect(c.keptFeedback!.highlight, isNull);
    await tester.pump(const Duration(seconds: 2));
    await expectIdle(tester, 'a kept note');
    c.next();
    await tester.pump();
    expect(c.keptFeedback, isNull);
    expect(key('scribble-asked'), findsOneWidget);
    await closeApp(tester, s);
  });

  testWidgets('the ladder: other words, the model to write over, and letting go', (tester) async {
    for (final size in [ipad, phone]) {
      await open(tester, only: (x) => x.id.startsWith('es.home.'), size: size);
      final was = c.sentence!.id, before = states(), said = <String>[];
      for (var i = 1; i <= 10; i++) {
        if (i > 1) {
          c.erase();
          await tester.pump();
        }
        await refuse(tester);
        said.add(c.feedback!.hints.first.text);
        expect(key('scribble-write-over'), i >= 3 && i < 10 ? findsOneWidget : findsNothing, reason: '$i');
        for (final k in ['scribble-write-over', 'scribble-dispute', 'scribble-let-go']) {
          if (key(k).evaluate().isEmpty) continue;
          expect(key(k).hitTestable(), findsOneWidget, reason: '$k $i $size');
          expect((Offset.zero & size).expandToInclude(tester.getRect(key(k))), Offset.zero & size);
        }
        if (i == 5) {
          await tester.tap(key('scribble-write-over'));
          await tester.pump(const Duration(milliseconds: 100));
          expect(c.ink.inkStrokes, isEmpty);
          expect(c.feedback, isNull);
          expect(c.keptFeedback, isNotNull);
        }
      }
      expect(said[2], 'I cannot tell what is off. Write over the model once.', reason: 'no fault was named');
      expect(said[4], 'Let us do this one together. Write over the model once.');
      expect(c.feedback!.help, FeedbackHelp.letGo);
      expect(key('verdict-wrong'), findsNothing);
      expect(states(), before);
      await tester.tap(key('scribble-let-go'));
      await landed(tester);
      expect(c.sentence!.id, isNot(was));
      expect(c.feedback, isNull);
      await closeApp(tester, s);
    }
  });

  testWidgets('leaving a scribble ends the count', (tester) async {
    await open(tester, only: (x) => x.id.startsWith('es.home.'));
    for (var i = 1; i <= 5; i++) {
      c.erase();
      await refuse(tester);
    }
    expect(c.feedback!.help, FeedbackHelp.writeOver);
    c.next();
    await tester.pump();
    await refuse(tester);
    expect(c.feedback!.help, isNull);
    await closeApp(tester, s);
  });

  testWidgets('"but I wrote it right!" keeps the writing here, and changes nothing else', (tester) async {
    await open(tester);
    await refuse(tester);
    final before = states();
    expect(key('scribble-dispute').hitTestable(), findsOneWidget);
    await tester.tap(key('scribble-dispute'));
    await tester.pump();
    expect(find.text('kept only on this device'), findsOneWidget);
    expect(key('scribble-dispute'), findsNothing);
    final r = s.disputes.records.single;
    expect((r.asked.toLowerCase(), r.track, r.strokes.length), (c.sentence!.answer.toLowerCase(), 'latn-es', 1));
    expect(r.result['legible'], isFalse);
    expect(c.phase, ScribblePhase.wrong);
    expect(states(), before);
    await closeApp(tester, s);
  });

  testWidgets('several boxes: one sentence, each box its own marks, all of the writing kept', (tester) async {
    await open(tester, size: portrait, only: sentenceOf('es.food.6'), settings: {ScribbleKeys.from: 'words', ScribbleKeys.next: 'off'});
    for (var i = 0; i < 40 && c.cells.length != 3; i++) {
      c.next();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(c.cells, hasLength(3));
    // The last letter of each word is not clear.
    grader.detail = (l) => AssessmentDetail(letters: [
      for (final (i, x) in ['a', 'b', 'c', 'd'].indexed)
        LetterDetail(x, [[for (final p in l.first.points) P2(p.x, p.y)]], Assessment(legible: i < 3, scores: const Stage0Scores(shape: .3, proportion: .3, position: .3, coverage: .3, extraInk: 0, match: .1), feedbackKeys: const [])),
    ]);
    await refuse(tester);
    expect(c.feedback!.hints, hasLength(1));
    expect([for (final x in c.cells) x.marks?.hasMarks], [true, true, true]);
    await tester.tap(key('scribble-dispute'));
    await tester.pump();
    expect(s.disputes.records.single.strokes, hasLength(3));
    // The second box is written again; the first keeps its marks.
    await writeInBox(tester, c, cell: 1, at: 0.8);
    expect([for (final x in c.cells) x.kept?.kept], [true, true, true]);
    c.cells[1].ink.undo();
    c.cells[1].ink.undo();
    await tester.pump();
    expect(c.cells[0].kept!.highlight, isNotNull);
    expect(c.cells[1].kept!.highlight, isNull);
    c.erase();
    expect([for (final x in c.cells) x.kept!.highlight], [null, null, null]);
    await closeApp(tester, s);
  });

  testWidgets('another word: no ladder, no marks; and it may be said to be right', (tester) async {
    await open(tester);
    grader.reads = {'casa', 'perro', 'mesa', 'pan'};
    for (var i = 0; i < 6; i++) {
      c.erase();
      await writeInBox(tester, c);
      await check(tester);
      if (c.feedback!.hints.first.text.startsWith('this reads')) {
        expect(c.feedback!.help, isNull);
        expect(c.canDispute, isTrue);
      }
      await tester.pump(const Duration(milliseconds: 900));
    }
    await closeApp(tester, s);
  });

  testWidgets('a named fault is said another way, and a remark comes at the third refusal', (tester) async {
    for (final size in [portrait, phone]) {
      await open(tester, only: (x) => x.answer == 'بيت', targets: ['arab'], size: size);
      Assessment letter(bool right) => Assessment(
        legible: right,
        scores: const Stage0Scores(shape: .8, proportion: .8, position: .8, coverage: .8, extraInk: 0, match: .8),
        feedbackKeys: const [],
        detail: AssessmentDetail(dots: right ? null : const DotDetail(fault: DotFault.misplaced, want: 2, have: 2, above: true, places: [P2(20, 20)])),
      );
      grader.detail = (l) => AssessmentDetail(letters: [for (final x in 'بيت'.split('')) LetterDetail(x, [[for (final p in l.first.points) P2(p.x, p.y)]], letter(x != 'ت'))]);
      final said = <String>[];
      for (var i = 1; i <= 3; i++) {
        c.erase();
        await refuse(tester);
        await tester.pump();
        said.add(c.feedback!.hints.single.text);
        expect(c.feedback!.help, isNull);
        expect(c.feedback!.remark?.id, i < 3 ? isNull : 'arab.tooth');
      }
      expect(said[1], isNot(said[0]));
      expect(tester.takeException(), isNull);
      // A phone keeps its two rules for the sentence, and the remark unseen.
      final there = size == portrait;
      expect(key('remark'), there ? findsOneWidget : findsNothing);
      expect(s.profile.settings['remarks'] ?? [], there ? contains('arab.tooth') : isNot(contains('arab.tooth')));
      await closeApp(tester, s);
    }
  });

  testWidgets('a remark met for the first time stands under what is asked, once', (tester) async {
    await open(tester, only: (x) => x.answer.contains('ب') && !x.answer.contains(' '), targets: ['arab'], size: portrait);
    final seen = <String>[];
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (c.remark case final r? when key('remark').evaluate().isNotEmpty) {
        seen.add(r.id);
        expect(key('scribble-asked'), findsOneWidget);
        expect(tester.getRect(key('remark')).overlaps(tester.getRect(key('scribble-asked'))), isFalse);
        expect(s.profile.settings['remarks'], contains(r.id));
      }
      c.next();
      await tester.pump();
    }
    expect(seen, isNotEmpty);
    expect(seen.toSet(), hasLength(seen.length));
    await closeApp(tester, s);
  });
}
