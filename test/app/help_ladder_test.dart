// What a learner is told and offered after several refusals, what stays on
// the page while they rewrite, and "but I wrote it right!" (`r4-feedback`).
import 'package:escriba/app/adapters.dart' show localIdIn;
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/remarks.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

const ipad = Size(1366, 1024);

/// A refusal whose dashed part is missing.
InkHighlight _missing(List<GradingStroke> s) => const InkHighlight(missing: [[P2(200, 200), P2(260, 200)]], model: [[P2(150, 150), P2(260, 200)]]);

Assessment _refused({List<List<P2>> missing = const []}) => Assessment(
  legible: false,
  scores: const Stage0Scores(shape: .5, proportion: .5, position: .9, coverage: .6, extraInk: 0, match: .5),
  feedbackKeys: const [FeedbackKeys.shape],
  highlight: InkHighlight(missing: missing),
  detail: AssessmentDetail(home: const Bounds(0, 0, 100, 100), footY: 100, inkLength: 300, modelLength: 300),
);

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  group('the ladder', () {
    const ink = [[P2(0, 0), P2(0, 100)], [P2(100, 0), P2(100, 100)]];
    const bar = [[P2(0, 50), P2(100, 50)]];
    TeacherVerdict check(NoteMemory m, {bool named = true, bool counts = true, Remark? remark}) => TeacherVerdict.of(
      _refused(missing: named ? bar : const []),
      context: NoteContext(text: 'н', script: 'cyrl', ink: ink, memory: m, itemKey: 'н', counts: counts),
      remarkOn: (_) => remark,
    );

    test('the second time it is said another way', () {
      final m = NoteMemory();
      final first = check(m).hint!.text, second = check(m).hint!.text;
      expect(first, isNot(second));
      expect(second, 'The dashed part is still missing. Add it.');
    });

    test('a remark at the third, writing over at the fifth, letting go at the tenth', () {
      final m = NoteMemory();
      final r = remarks.firstWhere((r) => r.id == 'cyrl.hat');
      final all = [for (var i = 1; i <= 11; i++) check(m, remark: r)];
      expect([for (final v in all) v.help], [null, null, null, null, for (var i = 5; i < 10; i++) FeedbackHelp.writeOver, FeedbackHelp.letGo, FeedbackHelp.letGo]);
      expect([for (final v in all) v.remark?.id], [null, null, r.id, r.id, null, r.id, r.id, r.id, r.id, null, null]);
      expect(all[4].note!.id, NoteId.traceOnce);
      expect(all[9].note!.id, NoteId.letGo);
      for (final v in [all[4], all[9]]) {
        expect(v.hint!.tone, FeedbackTone.maybe, reason: 'no red, no blame');
      }
    });

    test('three times nothing to say: it says so and offers the model', () {
      final m = NoteMemory();
      final all = [for (var i = 1; i <= 3; i++) check(m, named: false)];
      expect([for (final v in all) v.note!.id], [NoteId.different, NoteId.different, NoteId.cannotTell]);
      expect(all.last.help, FeedbackHelp.writeOver);
    });

    test('a pass, leaving the card, or writing on within the grace ends or stops the count', () {
      final m = NoteMemory();
      for (var i = 0; i < 4; i++) {
        check(m);
      }
      m.reopened('н');
      expect(m.refusals('н'), 3);
      check(m, named: false, counts: false);
      expect(m.refusals('н'), 3, reason: 'it only looked unfinished');
      check(m, counts: false);
      expect(m.refusals('н'), 4, reason: 'unfinished, and told what is missing');
      m.leave();
      expect(m.refusals('н'), 0);
      check(m);
      chooseNote(const Assessment(legible: true, scores: Stage0Scores(shape: .9, proportion: .9, position: .9, coverage: .9, extraInk: 0, match: .9), feedbackKeys: []),
          NoteContext(text: 'н', script: 'cyrl', ink: ink, memory: m, itemKey: 'н'));
      expect(m.refusals('н'), 0);
    });
  });

  group('which fault, and for how long', () {
    const ink = [[P2(0, 0), P2(0, 100)], [P2(100, 0), P2(100, 100)], [P2(50, 120), P2(52, 120)]];
    final a = _refused();
    NoteContext about(NoteMemory m, {bool unread = false}) => NoteContext(text: 'ب', script: 'arab', ink: ink, memory: m, itemKey: 'ب', unread: unread);
    Cause dot(CauseId id) => Cause(id, by: .3, gain: .1, ink: [ink[2]], goal: const [[P2(50, 90), P2(52, 90)]]);
    final narrow = Cause(CauseId.narrow, by: .4, gain: .2, ink: ink, goal: ink);

    test('the earlier rank first, though the other repair helps more', () {
      expect(chooseNote(a, about(NoteMemory()), causes: [narrow, dot(CauseId.marksLow)])!.id, NoteId.marksLow);
    });

    test('the same fault stays, in other words, and its dot, place and way are marked', () {
      final m = NoteMemory();
      final first = chooseNote(a, about(m), causes: [dot(CauseId.marksLow)])!;
      expect([for (final x in first.marks) x.form], [MarkForm.ring, MarkForm.place, MarkForm.arrow]);
      final second = chooseNote(a, about(m), causes: [dot(CauseId.marksLow)])!;
      expect((second.id, second.again, second.lead), (NoteId.marksLow, true, null));
    });

    test('ink that was not read is said first', () {
      expect(chooseNote(a, about(NoteMemory(), unread: true), causes: [dot(CauseId.marksLow)])!.id, NoteId.unreadInk);
    });
  });

  /// [planned]: the card the planner has chosen.
  Future<(AppServices, PracticeController, FakeGrader)> card(WidgetTester tester, {bool planned = false}) async {
    final grader = FakeGrader(legible: false, completeness: Completeness.complete)..highlight = _missing;
    final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['cyrl']));
    await s.setSetting(SettingKeys.autoAdvance, false);
    final p = (await pumpReal(tester, ipad, s)).practice as PracticeController;
    if (planned) return (s, p, grader);
    final item = s.catalog.itemsForScript('cyrl').firstWhere((i) => i.glyph == 'н');
    p.present(learning.Card(itemId: localIdIn(s.catalog, item, 'cyrl'), script: 'cyrl', assistance: learning.Assistance.copy, isNew: false, isReview: true));
    await tester.pump(const Duration(milliseconds: 100));
    return (s, p, grader);
  }

  Future<void> write(WidgetTester tester, double dx, int at) async {
    final origin = tester.getTopLeft(find.descendant(of: find.byKey(const Key('slot-target')), matching: find.byType(InkSurface)));
    await writeStroke(tester, [for (var i = 0; i < 6; i++) origin + Offset(60 + dx, 50 + i * 15)], start: Duration(seconds: at), ms: 30);
  }

  Future<void> wait(WidgetTester tester, [int tenths = 20]) async {
    for (var i = 0; i < tenths; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('the sentence stays, fainter, while the learner rewrites, and changes once', (tester) async {
    final (_, p, _) = await card(tester);
    await write(tester, 0, 0);
    await write(tester, 60, 1);
    p.submit();
    await wait(tester, 3);
    expect(p.feedback!.legible, isFalse);
    final said = p.feedback!.hints.single.text;
    final note = find.byKey(const Key('feedback-note-0'));
    expect(note, findsOneWidget);
    final seen = <AttemptFeedbackView?>[];
    p.addListener(() => seen.add(p.feedback ?? p.keptFeedback));
    p.inkFor(PracticeSlot.target).undo();
    await wait(tester, 2);
    expect(p.feedback, isNull);
    expect(p.keptFeedback!.kept, isTrue);
    expect(p.keptFeedback!.hints.single.text, said);
    expect(find.byKey(const Key('feedback-kept')), findsOneWidget);
    expect(note, findsOneWidget);
    expect(find.byKey(const Key('attempt-mark')), findsNothing, reason: 'no verdict on ink that is being written');
    expect(find.byKey(const Key('card-ask')).hitTestable(), findsNothing);
    await write(tester, 60, 4);
    p.submit();
    await wait(tester, 3);
    expect(p.feedback, isNotNull);
    final views = <AttemptFeedbackView?>[];
    for (final v in seen) {
      if (views.isEmpty || !identical(views.last, v)) views.add(v);
    }
    expect(views, hasLength(2), reason: 'the note kept, then the new one: one change for the check');
    await wait(tester, 30);
  });

  testWidgets('a page at rest with a kept note draws no frames', (tester) async {
    final (_, p, _) = await card(tester);
    await write(tester, 0, 0);
    p.submit();
    await wait(tester, 3);
    p.resetInk();
    await wait(tester, 10);
    expect(p.keptFeedback, isNotNull);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('"but I wrote it right!" keeps the writing here, and changes nothing else', (tester) async {
    final (s, p, grader) = await card(tester);
    await write(tester, 0, 0);
    p.submit();
    await wait(tester, 3);
    final before = {for (final e in s.states.entries) e.key: e.value.toJson().toString()};
    expect(find.byKey(const Key('practice-dispute')), findsOneWidget);
    await tester.tap(find.byKey(const Key('practice-dispute')));
    await wait(tester, 3);
    expect(find.textContaining('only on this device'), findsOneWidget);
    expect(find.byKey(const Key('practice-dispute')), findsNothing);
    final r = s.disputes.records.single;
    expect((r.asked, r.track, r.strokes.length), ('н', 'cyrl', 1));
    expect(r.result['legible'], isFalse);
    expect({for (final e in s.states.entries) e.key: e.value.toJson().toString()}, before);
    expect(p.feedback!.legible, isFalse);
    expect(s.profile.settings.toString(), isNot(contains('strokes')), reason: 'what is shared between devices does not hold it');
    for (var i = 0; i < 25; i++) {
      await s.disputes.add(r);
    }
    expect(s.disputes.records, hasLength(20));
    await s.eraseAll();
    expect(s.disputes.records, isEmpty);
    await s.disputes.load();
    expect(s.disputes.records, isEmpty, reason: 'erased on the device too');
    grader.legible = true;
    await wait(tester, 30);
  });

  testWidgets('after ten refusals the letter is let go, and the next card is another', (tester) async {
    final (_, p, _) = await card(tester, planned: true);
    await write(tester, 0, 0);
    for (var i = 1; i <= 10; i++) {
      p.submit();
      await wait(tester, 2);
      if (i == 5) {
        expect(find.byKey(const Key('practice-write-over')), findsOneWidget);
      }
      if (i == 10) break;
      p.resetInk();
      await wait(tester, 2);
      await write(tester, 0, 10 * i);
    }
    expect(p.feedback!.help, FeedbackHelp.letGo);
    expect(find.byKey(const Key('verdict-wrong')), findsNothing);
    final was = p.plannerCard!.itemId;
    await tester.tap(find.byKey(const Key('practice-let-go')));
    await wait(tester, 5);
    expect(p.plannerCard?.itemId, isNot(was));
    await wait(tester, 30);
  });
}
