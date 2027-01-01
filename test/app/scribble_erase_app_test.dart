// Rubbing ink out by scribbling over it, on the practice page (r2-card D6, D7).
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/completion.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

const slot = Key('slot-target'), back = Key('ink-bring-back');

/// Places in the box of [ink], as shares of the letter height about its middle.
List<Offset> inBox(WidgetTester tester, InkController ink, List<Offset> at, {Key key = slot}) {
  final f = ink.frame!;
  final box = tester.renderObject<RenderBox>(find.byKey(key));
  return [for (final p in at) box.localToGlobal(Offset(f.centerX + p.dx * f.unit, f.top + f.height / 2 + p.dy * f.unit))];
}

/// Zigzag about ([x], 0), quick.
List<Offset> rub(double x) => [
  for (var i = 0; i <= 10; i++)
    for (final k in const [0.0, 0.5])
      if (i < 10 || k == 0)
        () {
          double side(int n) => n.isEven ? -0.3 : 0.3;
          return Offset(x - 0.15 + 0.03 * (i + k), side(i) + (side(i + 1) - side(i)) * k);
        }(),
];

Future<void> closeApp(WidgetTester tester, AppServices s) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 3));
  s.dispose();
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  late FakeGrader grader;
  late AppServices s;
  late PracticeController p;
  late InkController ink;
  var clock = Duration.zero;

  Future<void> open(WidgetTester tester, {bool autoAdvance = false}) async {
    clock = Duration.zero;
    grader = FakeGrader();
    s = await testServices(grader: grader, profile: calibratedProfile(targets: ['cyrl']));
    await s.setSetting(SettingKeys.autoAdvance, autoAdvance);
    p = (await pumpReal(tester, const Size(1180, 820), s)).practice as PracticeController;
    final item = s.itemsFor('cyrl').first;
    p.present(learning.Card(itemId: item.id, script: 'cyrl', assistance: learning.Assistance.recall, isNew: false, isReview: false));
    await tester.pump(const Duration(milliseconds: 100));
    ink = p.inkFor(PracticeSlot.target);
  }

  Future<void> draw(WidgetTester tester, List<Offset> at, {PointerDeviceKind kind = PointerDeviceKind.stylus, int ms = 30}) async {
    await writeStroke(tester, inBox(tester, ink, at), start: clock, ms: ms, kind: kind);
    clock += const Duration(seconds: 2);
  }

  const left = [Offset(-0.35, -0.3), Offset(-0.35, 0), Offset(-0.35, 0.3)];
  const right = [Offset(0.3, -0.3), Offset(0.3, 0), Offset(0.3, 0.3)];
  const across = [Offset(0.1, 0.05), Offset(0.3, 0.05), Offset(0.45, 0.05)];

  Future<void> rest(WidgetTester tester, int ms) async {
    for (var i = 0; i < ms; i += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  for (final kind in [PointerDeviceKind.stylus, PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('with a ${kind.name}: what it touches goes, and a tap brings it back', (tester) async {
      await open(tester);
      p.setAutoCheck(false);
      await draw(tester, left, kind: kind);
      await draw(tester, right, kind: kind);
      await draw(tester, across, kind: kind);
      final before = ink.inkStrokes;
      expect(find.byKey(back), findsNothing);

      await draw(tester, rub(0.3), kind: kind, ms: 10);
      expect(ink.inkStrokes, [before.first], reason: 'every stroke it touches, whole');
      expect(find.byKey(back), findsOneWidget);
      await rest(tester, 400);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'faded, and still');

      await tester.tap(find.byKey(back));
      await tester.pump();
      expect(ink.inkStrokes, before, reason: 'in their old order, without the scribble');
      expect(find.byKey(back), findsNothing);

      await draw(tester, rub(0.3), kind: kind, ms: 10);
      await draw(tester, right, kind: kind);
      expect(ink.inkStrokes, hasLength(2));
      expect(find.byKey(back), findsNothing, reason: 'the next stroke ends it');
      await closeApp(tester, s);
    });
  }

  testWidgets('it is not judged while rubbing out, and waits longer after it', (tester) async {
    await open(tester);
    await draw(tester, left);
    await draw(tester, right);
    final g = await tester.createGesture(kind: PointerDeviceKind.stylus);
    final at = inBox(tester, ink, rub(0.3));
    await g.down(at.first, timeStamp: clock);
    for (final (i, q) in at.indexed.skip(1)) {
      await g.moveTo(q, timeStamp: clock + Duration(milliseconds: i * 10));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(grader.calls, 0, reason: 'the pen is down');
    await g.up(timeStamp: clock + Duration(milliseconds: at.length * 10));
    await tester.pump(const Duration(milliseconds: 20));
    expect(ink.inkStrokes, hasLength(1));
    await rest(tester, 1000);
    expect(grader.calls, 0);
    await rest(tester, 3000);
    expect(grader.calls, 1, reason: 'then what is left is checked');
    await rest(tester, 2000);
    expect(p.done, 1, reason: 'the first check, so the first attempt');
    await closeApp(tester, s);
  });

  testWidgets('everything rubbed out: nothing is checked, the word goes on', (tester) async {
    await open(tester);
    await draw(tester, right);
    await draw(tester, rub(0.3), ms: 10);
    expect(ink.inkStrokes, isEmpty);
    await rest(tester, 4000);
    expect(grader.calls, 0);
    expect(p.feedback, isNull);
    await closeApp(tester, s);
  });

  testWidgets('after a recorded mark: written again as a retry, counted once', (tester) async {
    await open(tester);
    grader.legible = false;
    final card = p.card;
    await draw(tester, left);
    await draw(tester, right);
    await p.submitAttempt();
    await rest(tester, 200);
    expect(p.feedback!.legible, isFalse);
    final key = s.itemsFor('cyrl').first.stateKey;
    expect(p.done, 1);
    final counted = s.states[key]!.recent.length;

    await draw(tester, rub(0.3), ms: 10);
    expect(p.feedback, isNull, reason: 'the mark was about other ink');
    expect(p.card, card, reason: 'the same card');
    expect(ink.inkStrokes, hasLength(1));
    grader.legible = true;
    await draw(tester, right);
    await p.submitAttempt();
    await rest(tester, 200);
    expect(p.feedback!.legible, isTrue);
    expect(p.done, 1);
    expect(s.states[key]!.recent, hasLength(counted));
    final stored = await s.repo.attempts();
    expect([for (final a in stored) a.meta['retry']], unorderedEquals([false, true]));
    await closeApp(tester, s);
  });

  for (final (what, finished) in [('finished', true), ('unfinished', false)]) {
    testWidgets('in the grace, over $what writing: the mark shown counts ${finished ? 'once' : 'not at all'}', (tester) async {
      await open(tester);
      grader
        ..legible = false
        ..completeness = finished ? Completeness.complete : Completeness.incomplete;
      await draw(tester, left);
      await draw(tester, right);
      for (var i = 0; i < 400 && p.feedback == null; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(p.detector.phase, CheckPhase.committed, reason: 'in the grace');
      expect(p.done, 0);
      await draw(tester, rub(0.3), ms: 5);
      expect(p.feedback, isNull);
      expect(p.done, finished ? 1 : 0);
      grader.legible = true;
      await draw(tester, right);
      await p.submitAttempt();
      await rest(tester, 200);
      expect(p.done, 1);
      final stored = await s.repo.attempts();
      expect([for (final a in stored) a.meta['retry']], unorderedEquals(finished ? [false, true] : [false]));
      await closeApp(tester, s);
    });
  }

  testWidgets('a card about to turn waits for the pen, and stays when ink went', (tester) async {
    await open(tester, autoAdvance: true);
    final card = p.card;
    await draw(tester, left);
    await draw(tester, right);
    await p.submitAttempt();
    await tester.pump(const Duration(milliseconds: 20));
    expect(p.feedback!.legible, isTrue);
    final at = inBox(tester, ink, rub(0.3));
    final g = await tester.createGesture(kind: PointerDeviceKind.stylus);
    await g.down(at.first, timeStamp: clock);
    await rest(tester, 6000);
    expect(p.card, card, reason: 'the pen is down');
    for (final (i, q) in at.indexed.skip(1)) {
      await g.moveTo(q, timeStamp: clock + Duration(milliseconds: i * 10));
    }
    await g.up(timeStamp: clock + Duration(milliseconds: at.length * 10));
    await rest(tester, 500);
    expect(p.feedback, isNull);
    expect(p.card, card);
    expect(p.done, 1);
    await closeApp(tester, s);
  });

  testWidgets('a stroke after a right answer lets the card turn', (tester) async {
    await open(tester, autoAdvance: true);
    final card = p.card;
    await draw(tester, left);
    await p.submitAttempt();
    await tester.pump(const Duration(milliseconds: 20));
    await draw(tester, right);
    await rest(tester, 8000);
    expect(p.card, isNot(card));
    await closeApp(tester, s);
  });

  testWidgets('start again over the shape: the model is there, and the answer counts as a copy', (tester) async {
    await open(tester);
    await draw(tester, left);
    await tester.tap(find.byKey(const Key('practice-clear-trace')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(ink.inkStrokes, isEmpty);
    expect(p.hint.step, HintStep.full);
    await draw(tester, left);
    expect(p.hint.reached, HintStep.full);
    await p.submitAttempt();
    await rest(tester, 200);
    expect(s.states[s.itemsFor('cyrl').first.stateKey]!.recent.last.level, learning.Assistance.copy);
    // After the check it starts a retry, like the eraser.
    await tester.tap(find.byKey(const Key('practice-clear-trace')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(p.feedback, isNull);
    await draw(tester, left);
    await p.submitAttempt();
    await rest(tester, 200);
    expect(p.done, 1);
    expect(await s.repo.attempts(), hasLength(2));
    await closeApp(tester, s);
  });
}
