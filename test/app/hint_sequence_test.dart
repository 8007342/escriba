import 'package:escriba/app/help_credit.dart';
import 'package:escriba/app/hint_sequence.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/reading_margin.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart' show PracticeSlot;
import 'package:escriba/grading/grading_core.dart' show Completeness;
import 'package:escriba/ink/model.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

const ms = Duration(milliseconds: 1);
const ipad = Size(1180, 820);

HintInputs inputs({int characters = 1, bool rtl = false, bool square = false, bool byItself = true, int fullShown = 0}) => HintInputs(
  state: learning.MasteryState.acquired,
  strokes: 2 * characters,
  characters: characters,
  known: 0.5,
  fullShown: fullShown,
  patience: const Duration(seconds: 3),
  rtl: rtl,
  square: square,
  byItself: byItself,
);

void main() {
  final opened = <HintSequence>[];

  /// A test that leaves no sequence running.
  void sequenceTest(String name, Future<void> Function(WidgetTester t) body) => testWidgets(name, (t) async {
    await body(t);
    for (final h in opened) {
      h.dispose();
    }
    opened.clear();
  });

  /// A sequence somebody looks at.
  HintSequence open(HintInputs i, {bool strokes = true, bool reduceMotion = false}) {
    final h = HintSequence()
      ..reduceMotion = reduceMotion
      ..attach()
      ..start(i);
    if (strokes) h.strokesReady();
    opened.add(h);
    return h;
  }

  /// Waits for [step], in small steps so that no timer is late.
  Future<void> until(WidgetTester t, HintSequence h, HintStep step) async {
    for (var i = 0; i < 3000 && h.step != step; i++) {
      await t.pump(ms * 10);
    }
    expect(h.step, step);
  }

  group('strokes that yield to the pen', () {
    sequenceTest('go at once, count as help, and come back only when asked for', (t) async {
      final h = HintSequence(strokesYield: true)
        ..attach()
        ..start(inputs())
        ..strokesReady();
      opened.add(h);
      await until(t, h, HintStep.strokes);
      h.penDown(null);
      expect((h.strokes, h.step, h.model), (false, HintStep.full, 1));
      expect(h.reached, HintStep.strokes);
      await t.pump(const Duration(seconds: 20));
      expect(h.strokes, isFalse);
      expect(h.penRest(), isFalse, reason: 'nothing more comes');
      await t.pump(const Duration(seconds: 60));
      expect((h.strokes, h.step), (false, HintStep.full));
      h.tap();
      expect((h.strokes, h.strokesRun), (true, 2));
    });
  });

  group('once the pen was down the strokes do not come by themselves', () {
    for (final yields in [true, false]) {
      sequenceTest('after a rest, a model that came later, or a page away (yields: $yields)', (t) async {
        final h = HintSequence(strokesYield: yields)
          ..attach()
          ..start(inputs())
          ..strokesReady();
        opened.add(h);
        h.penDown(null);
        for (var i = 0; i < 20; i++) {
          h.penRest();
          await t.pump(const Duration(seconds: 5));
          h.penDown(null);
        }
        h.penRest();
        await until(t, h, HintStep.full);
        await t.pump(const Duration(seconds: 60));
        h.setShown(false);
        h.setShown(true);
        await t.pump(const Duration(seconds: 60));
        expect((h.step, h.strokesRun), (HintStep.full, 0));
        // Asked for, seen, written over: away and back plays nothing.
        h
          ..tap()
          ..strokesPlayed()
          ..penDown(null)
          ..penRest()
          ..setShown(false)
          ..setShown(true);
        await t.pump(const Duration(seconds: 60));
        expect((h.strokes, h.strokesRun), (false, 1));
        // The box starts again, and with it the help.
        h.restart(shape: true);
        await until(t, h, HintStep.strokes);
      });
    }

    sequenceTest('nor when their data arrives after the pen', (t) async {
      final h = open(inputs(), strokes: false);
      await until(t, h, HintStep.full);
      await t.pump(const Duration(seconds: 20));
      h
        ..penDown(null)
        ..penRest();
      await t.pump(const Duration(seconds: 20));
      h.strokesReady();
      expect(h.strokes, isFalse);
    });

    sequenceTest('on a card they go while they are played; once played they stay, to be wiped', (t) async {
      for (final played in [false, true]) {
        final h = open(inputs())
          ..tap()
          ..tap();
        if (played) h.strokesPlayed();
        h.penDown(const Offset(0.2, 0.5));
        expect((h.strokes, h.reached), (played, HintStep.strokes));
      }
    });
  });

  group('the steps', () {
    sequenceTest('come in order at the computed times, and then nothing is left', (t) async {
      final i = inputs(), w = hintWaits(i), h = open(i);
      final seen = <HintStep, int>{};
      for (var at = 0; at < 20000; at += 10) {
        seen.putIfAbsent(h.step, () => at);
        await t.pump(ms * 10);
      }
      expect(seen.keys, HintStep.values);
      var sum = 0.0;
      for (final (step, wait) in [
        (HintStep.flash, w.blank),
        (HintStep.blankAgain, w.flash),
        (HintStep.fadeIn, w.blankAgain),
        (HintStep.full, w.fadeIn),
        (HintStep.strokes, w.full),
      ]) {
        sum += wait.inMilliseconds;
        expect(seen[step], closeTo(sum, 60), reason: step.name);
      }
      expect((h.strokes, h.moving, h.icon), (true, false, HintIcon.pencil));
      expect(h.reached, HintStep.blank, reason: 'the pen needed none of it');
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
    });

    sequenceTest('stop where the learner chose, and a tap still shows more', (t) async {
      for (final reduce in [false, true]) {
        for (final (progress, last) in [
          (learning.HintProgress.tap, HintStep.blank),
          (learning.HintProgress.glimpse, reduce ? HintStep.blank : HintStep.blankAgain),
          (learning.HintProgress.letter, HintStep.full),
          (learning.HintProgress.strokes, HintStep.strokes),
        ]) {
          final h = HintSequence()
            ..prefs = (() => learning.HintPrefs(progress: progress))
            ..reduceMotion = reduce
            ..attach()
            ..start(inputs())
            ..strokesReady();
          opened.add(h);
          await t.pump(const Duration(seconds: 1));
          for (var i = 0; i < 400; i++) {
            await t.pump(ms * 100);
          }
          expect(h.step, last, reason: '${progress.name}, reduced: $reduce');
          if (last == HintStep.blank) {
            h.tap();
            await t.pump(ms * 50);
            expect(h.step, isNot(HintStep.blank));
          }
        }
      }
    });

    sequenceTest('wait longer or shorter, as the learner chose', (t) async {
      final i = inputs(), blank = hintWaits(i).blank;
      for (final speed in learning.HintSpeed.values) {
        final h = HintSequence()
          ..prefs = (() => learning.HintPrefs(speed: speed))
          ..attach()
          ..start(i);
        opened.add(h);
        var at = 0;
        for (; h.step == HintStep.blank && at < 60000; at += 10) {
          await t.pump(ms * 10);
        }
        expect(at, closeTo(blank.inMilliseconds * speed.waits, 60), reason: speed.name);
      }
    });

    sequenceTest('the glimpse comes and goes, the model appears along the way', (t) async {
      final h = open(inputs());
      expect((h.model, h.icon), (0, HintIcon.closedEye));
      await until(t, h, HintStep.flash);
      await t.pump(ms * 200);
      expect((h.model, h.sweep), (1, 1));
      await until(t, h, HintStep.blankAgain);
      expect(h.model, 0);
      await until(t, h, HintStep.fadeIn);
      await t.pump(ms * 300);
      expect(h.sweep, closeTo(0.5, 0.05));
      expect((h.model, h.icon, h.moving), (1, HintIcon.openEye, true));
    });

    sequenceTest('without stroke data it ends with the whole model; late data still plays', (t) async {
      final h = open(inputs(), strokes: false);
      await t.pump(const Duration(seconds: 1));
      await until(t, h, HintStep.full);
      expect(h.canTap, isFalse);
      h.tap();
      await t.pump(const Duration(seconds: 20));
      expect(h.step, HintStep.full);
      h.strokesReady();
      expect((h.step, h.canTap), (HintStep.strokes, true));
    });

    sequenceTest('a card that waits for the learner shows only what is asked for', (t) async {
      final h = open(inputs(byItself: false));
      await t.pump(const Duration(seconds: 30));
      expect(h.step, HintStep.blank);
      h.tap();
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 30));
      expect(h.step, HintStep.full);
    });

    sequenceTest('hidden, it stands still, and comes back to the step it was in', (t) async {
      final h = open(inputs());
      await until(t, h, HintStep.blankAgain);
      h.setShown(false);
      await t.pump(const Duration(seconds: 30));
      expect(h.step, HintStep.blankAgain);
      h.setShown(true);
      await until(t, h, HintStep.fadeIn);
      h.detach();
      await t.pump(const Duration(seconds: 30));
      expect(h.step, HintStep.fadeIn);
      h.attach();
      expect(h.sweep, lessThan(0.05));
      await until(t, h, HintStep.full);
    });

    sequenceTest('reduced motion: no glimpse, and the model is whole at once', (t) async {
      final i = inputs(), w = hintWaits(i), h = open(i, reduceMotion: true);
      final seen = <HintStep>{};
      final until = w.blank + w.flash + w.blankAgain;
      for (var at = 0; at < until.inMilliseconds - 50; at += 10) {
        seen.add(h.step);
        await t.pump(ms * 10);
      }
      expect(seen, {HintStep.blank});
      await t.pump(ms * 100);
      expect((h.step, h.model, h.sweep, h.moving), (HintStep.fadeIn, 1, 1, false));
      h.penDown(const Offset(0.99, 0.5));
      expect(h.reached, HintStep.fadeIn, reason: 'there is no race');
      final gone = h.finish();
      expect(h.model, 0);
      await gone;
    });
  });

  group('the pen', () {
    sequenceTest('stops the clock; a long rest goes on from there', (t) async {
      final i = inputs(), h = open(i);
      await t.pump(ms * 500);
      h.penDown(const Offset(0.2, 0.5));
      await t.pump(const Duration(seconds: 30));
      expect((h.step, h.reached), (HintStep.blank, HintStep.blank));
      h.penRest();
      await t.pump(hintWaits(i).blank - ms * 50);
      expect(h.step, HintStep.blank);
      // Writing on in time: nothing comes.
      h.penDown(const Offset(0.4, 0.5));
      await t.pump(const Duration(seconds: 30));
      expect(h.step, HintStep.blank);
      h.penRest();
      await t.pump(hintWaits(i).blank + ms * 10);
      expect(h.step, HintStep.flash);
    });

    sequenceTest('sends a glimpse away', (t) async {
      final h = open(inputs());
      await until(t, h, HintStep.flash);
      await t.pump(ms * 160);
      h.penDown(const Offset(0.2, 0.5));
      await t.pump(ms * 160);
      expect((h.model, h.step), (0, HintStep.blankAgain));
      await t.pump(const Duration(seconds: 30));
      expect((h.step, h.reached), (HintStep.blankAgain, HintStep.flash));
    });

    sequenceTest('does not stop the model on its way, and no strokes follow it', (t) async {
      final h = open(inputs(characters: 6));
      h.tap();
      await t.pump(ms * 100);
      h.penDown(const Offset(0.5, 0.5));
      await t.pump(ms * 300);
      final sweep = h.sweep;
      await t.pump(ms * 300);
      expect(h.sweep, greaterThan(sweep));
      await until(t, h, HintStep.full);
      await t.pump(const Duration(seconds: 30));
      expect(h.step, HintStep.full);
    });
  });

  sequenceTest('a tap shows the next help: the model, the strokes, the strokes again', (t) async {
    final h = open(inputs());
    h.tap();
    expect((h.step, h.icon), (HintStep.fadeIn, HintIcon.openEye));
    h.tap();
    expect((h.step, h.icon, h.strokesRun), (HintStep.strokes, HintIcon.pencil, 1));
    h.tap();
    expect((h.step, h.strokesRun), (HintStep.strokes, 2));
  });

  group('the race', () {
    sequenceTest('ahead of the model every time: only the glimpse helped', (t) async {
      final h = open(inputs(characters: 6));
      await until(t, h, HintStep.fadeIn);
      for (final x in [0.3, 0.6, 0.95]) {
        h.penDown(Offset(x, 0.5));
        await t.pump(ms * 350);
      }
      expect(h.reached, HintStep.flash);
      // The model is whole while the last stroke is written.
      await until(t, h, HintStep.full);
      expect(h.reached, HintStep.flash);
      // One more stroke came after it: overtaken, and no worse than that.
      h.penDown(const Offset(0.97, 0.5));
      expect(h.reached, HintStep.fadeIn);
    });

    sequenceTest('behind it once is enough', (t) async {
      final h = open(inputs(characters: 6));
      await until(t, h, HintStep.fadeIn);
      h.penDown(const Offset(0.5, 0.5));
      expect(h.reached, HintStep.flash);
      await t.pump(ms * 600);
      h.penDown(const Offset(0.1, 0.5));
      expect(h.reached, HintStep.fadeIn);
    });

    sequenceTest('after a tap on a blank box nothing was glimpsed', (t) async {
      final h = open(inputs(characters: 6))..tap();
      h.penDown(const Offset(0.5, 0.5));
      expect(h.reached, HintStep.blank);
    });

    sequenceTest('runs from the right in Arabic, and cell by cell in Chinese', (t) async {
      final rtl = open(inputs(characters: 6, rtl: true))..tap();
      await t.pump(ms * 500);
      rtl.penDown(const Offset(0.2, 0.5));
      expect(rtl.reached, HintStep.blank);
      rtl.penDown(const Offset(0.95, 0.5));
      expect(rtl.reached, HintStep.fadeIn);

      final square = open(inputs(characters: 2, square: true))..tap();
      final w = hintWaits(inputs(characters: 2, square: true)).fadeIn;
      await t.pump(w * 0.4);
      // Low in the first cell, and high in the second.
      square.penDown(const Offset(0.45, 0.95));
      expect(square.reached, HintStep.blank);
      square.penDown(const Offset(0.55, 0.05));
      expect(square.reached, HintStep.blank);
      square.penDown(const Offset(0.1, 0.1));
      expect(square.reached, HintStep.fadeIn);
    });
  });

  sequenceTest('the end: all fades in 180 ms; writing on brings the model back, not the strokes', (t) async {
    final h = open(inputs())
      ..tap()
      ..tap()
      ..strokesPlayed();
    h.penDown(const Offset(0.5, 0.5));
    var gone = false;
    h.finish().then((_) => gone = true);
    await t.pump(ms * 90);
    expect(h.model, inExclusiveRange(0, 1));
    expect(h.red, inExclusiveRange(0, 1));
    expect(gone, isFalse);
    await t.pump(ms * 100);
    expect((h.model, h.strokes, h.moving, gone), (0, false, false, true));
    h.penDown(const Offset(0.5, 0.5));
    await t.pump(ms * 200);
    expect((h.step, h.model, h.strokes, h.reached), (HintStep.full, 1, false, HintStep.strokes));
  });

  sequenceTest('the eraser starts over, and what was seen stays seen', (t) async {
    final h = open(inputs());
    await until(t, h, HintStep.full);
    h.restart();
    expect((h.step, h.model, h.reached, h.help), (HintStep.blank, 0, HintStep.full, 'full'));
    h.start(inputs());
    expect(h.reached, HintStep.blank);
  });

  group('credit', () {
    const levels = learning.Assistance.values;
    test('by the help used', () {
      for (final (reached, level, hinted, scheduled) in [
        (HintStep.blank, learning.Assistance.recall, false, true),
        (HintStep.flash, learning.Assistance.recall, true, true),
        (HintStep.fadeIn, learning.Assistance.coverWriteCompare, false, false),
        (HintStep.full, learning.Assistance.copy, false, false),
        (HintStep.strokes, learning.Assistance.trace, false, false),
      ]) {
        final c = creditFor(learning.Assistance.recall, reached, known: false);
        expect((c.level, c.hinted, c.scheduled, c.strains), (level, hinted, scheduled, false), reason: reached.name);
        final copy = creditFor(learning.Assistance.copy, reached, known: false);
        expect(copy.level, levels[level.index.clamp(0, learning.Assistance.copy.index)], reason: 'a copy card at ${reached.name}');
        expect(copy.hinted, isFalse);
        expect(creditFor(learning.Assistance.recall, reached, known: true).strains, reached.index >= HintStep.full.index);
      }
    });

    test('the whole model counts up, a miss counts down', () {
      expect(fullShownAfter(0, HintStep.full, legible: true), 1);
      expect(fullShownAfter(3, HintStep.strokes, legible: true), 3);
      expect(fullShownAfter(2, HintStep.fadeIn, legible: true), 2);
      expect(fullShownAfter(2, HintStep.blank, legible: false), 1);
      expect(fullShownAfter(0, HintStep.blank, legible: false), 0);
    });
  });

  group('ink outside the box', () {
    const frame = LessonFrame(left: 100, top: 100, width: 200, height: 100, baselineY: 170, unit: 80);
    InkStroke line(double x0, double y0, double x1, double y1) => InkStroke(
      InkPointerKind.pen,
      samples: [InkSample(x: x0, y: y0, tMicros: 0), InkSample(x: x1, y: y1, tMicros: 1000)],
    );

    test('is read within a tenth of the height, by where most of it lies', () {
      final body = line(120, 150, 280, 150);
      final tail = line(150, 206, 180, 208), dot = line(150, 208, 150, 208);
      final half = line(150, 60, 150, 119), out = line(150, 240, 200, 260), far = line(20, 150, 85, 150);
      expect(readInk([body, tail, dot, half, out, far], frame), [body, tail, dot]);
      expect(readInk([body, line(150, 60, 150, 125)], frame), hasLength(2));
    });

    test('is all read when there is nothing else', () {
      final out = [line(400, 400, 450, 450)];
      expect(readInk(out, frame), out);
      expect(readInk(const [], frame), isEmpty);
    });
  });

  group('on the page', () {
    setUpAll(() async {
      await loadUiFonts();
      await testCatalog();
    });

    Future<(({AppServices s, String key}), PracticeController)> page(
      WidgetTester t, {
      FakeGrader? grader,
      learning.Assistance level = learning.Assistance.recall,
    }) async {
      final s = await testServices(grader: grader ?? FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
      final p = (await pumpReal(t, ipad, s)).practice as PracticeController;
      final item = s.itemsFor('cyrl').first;
      p.present(learning.Card(itemId: item.id, script: 'cyrl', assistance: level, isNew: false, isReview: false));
      await t.pump();
      return ((s: s, key: item.stateKey), p);
    }

    Future<void> write(WidgetTester t, PracticeController p) async {
      await writeStroke(t, strokeIn(t, const Key('slot-target')), start: Duration.zero);
      await p.submitAttempt();
      await t.pump(ms * 200);
    }

    for (final step in [HintStep.blank, HintStep.flash, HintStep.fadeIn, HintStep.full]) {
      testWidgets('a legible answer after ${step.name} is correct, and credited', (t) async {
        final (a, p) = await page(t);
        await pumpToHint(t, p, step);
        if (step == HintStep.fadeIn) await t.pump(p.hint.config.fadeMin.seconds * 0.9);
        await write(t, p);
        expect(p.feedback!.legible, isTrue);
        final st = stateFor(a.s, a.key);
        expect(st.recent.last.level, creditFor(learning.Assistance.recall, step, known: false).level);
        expect(st.recent.last.hinted, step == HintStep.flash);
        expect(st.fullShown, step == HintStep.full ? 1 : 0);
        final stored = (await a.s.repo.attempts()).single;
        expect(stored.meta['help'], step.name);
        // Stored with the item.
        expect((await a.s.repo.itemState(a.key))?['fullShown'], step == HintStep.full ? 1 : null);
      });
    }

    testWidgets('the start is learned from a blank box and from copy cards only', (t) async {
      for (final (level, step, learns) in [
        (learning.Assistance.recall, HintStep.blank, true),
        (learning.Assistance.recall, HintStep.blankAgain, false),
        (learning.Assistance.trace, HintStep.blankAgain, true),
      ]) {
        // The planner's own card: known letters are asked from memory.
        final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
        if (level == learning.Assistance.recall) {
          for (final i in s.itemsFor('cyrl')) {
            await s.saveState(learning.ItemState.placed(i.stateKey, DateTime(2026), score: 1, scheduler: learning.ReviewScheduler()));
          }
        }
        final p = (await pumpReal(t, ipad, s)).practice as PracticeController;
        for (var i = 0; i < 20 && (p.plannerCard!.isWord || p.plannerCard!.assistance != level); i++) {
          p.recordForTest(p.plannerCard!, legible: true);
        }
        await t.pump();
        expect(p.plannerCard!.assistance, level);
        List<Object?> prompt() => s.handReader.toJson()['prompt']! as List<Object?>;
        final before = prompt()[1]! as int;
        await pumpToHint(t, p, step);
        await write(t, p);
        expect(prompt()[1], before + (learns ? 1 : 0), reason: '$level after ${step.name}');
      }
    });

    testWidgets('patience never falls under its floor', (t) async {
      final h = learning.HandReader();
      for (var i = 0; i < 50; i++) {
        h.learnPrompt(200);
      }
      expect(h.patience, greaterThanOrEqualTo(const Duration(milliseconds: 2200)));
    });

    testWidgets('a rest over unfinished writing brings help; a finished one waits for its check', (t) async {
      final (_, p) = await page(t, grader: FakeGrader(completeness: Completeness.incomplete));
      p.setAutoCheck(false);
      await writeStroke(t, strokeIn(t, const Key('slot-target')), start: Duration.zero);
      expect(p.hint.step, HintStep.blank);
      await pumpToHint(t, p, HintStep.flash);
    });

    group('unfinished writing is not judged before the awaited help', () {
      /// A known word or a new letter with its first stroke written, and the
      /// automatic check on.
      Future<(PracticeController, FakeGrader, AppServices)> halfway(WidgetTester t, {required bool word}) async {
        final grader = FakeGrader(legible: false, completeness: Completeness.incomplete);
        final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['cyrl']));
        final p = (await pumpReal(t, ipad, s)).practice as PracticeController;
        final item = word ? s.wordsFor('cyrl').firstWhere((w) => w.text == 'мама').item : s.itemsFor('cyrl').first;
        if (word) {
          await s.saveState(learning.ItemState.placed(item.stateKey, DateTime(2026), score: 1, scheduler: learning.ReviewScheduler()));
        }
        p.present(learning.Card(itemId: item.id, script: 'cyrl', assistance: learning.Assistance.recall, isNew: !word, isReview: word, isWord: word));
        await t.pump();
        await writeStroke(t, strokeIn(t, const Key('slot-target')), start: Duration.zero);
        return (p, grader, s);
      }

      /// Pumps until [done] and returns how long that took, in ms.
      Future<int> time(WidgetTester t, bool Function() done) async {
        var at = 0;
        for (; at < 60000 && !done(); at += 20) {
          await t.pump(ms * 20);
        }
        expect(done(), isTrue);
        return at;
      }

      // The rest is step 1's wait. The check's is 5 usual gaps of 0.6 s at the
      // quick pace (0.7), a quarter longer for a word.
      for (final (name, word, rest, check) in [('a known word', true, 4760, 2625), ('a new letter', false, 1350, 2100)]) {
        testWidgets('$name: the help comes, and writing goes on', (t) async {
          final (p, grader, _) = await halfway(t, word: word);
          expect(await time(t, () => p.hint.step == HintStep.flash), closeTo(rest, 100));
          expect((p.feedback, grader.calls), (null, 0));
          // Time to see it: nearly the whole wait of the check again.
          await t.pump(ms * (check - 200));
          expect((p.feedback, grader.calls), (null, 0));
          await writeStroke(t, strokeIn(t, const Key('slot-target')), start: const Duration(seconds: 20));
          await t.pump(ms * 400);
          expect((p.feedback, grader.calls), (null, 0));
        });

        testWidgets('$name: wrong writing left alone is judged after ${(rest + check) / 1000} s', (t) async {
          final (p, grader, _) = await halfway(t, word: word);
          final total = await time(t, () => p.feedback != null);
          expect(total, closeTo(rest + check, 100));
          // A word that is wrong in one hand is looked at in the other too, a
          // letter as the big one, to say so.
          expect((p.feedback!.legible, grader.calls), (false, 2));
        });
      }

      testWidgets('a tap on the check, and a finished letter, wait for nothing', (t) async {
        final (p, grader, _) = await halfway(t, word: false);
        await p.submitAttempt();
        expect(p.feedback, isNotNull);
        p.resetInk();
        grader.completeness = Completeness.complete;
        await writeStroke(t, strokeIn(t, const Key('slot-target')), start: const Duration(seconds: 20));
        expect(await time(t, () => p.feedback != null), lessThan(1000));
      });

      testWidgets('a card that shows nothing by itself is judged as before', (t) async {
        final (p, _, s) = await halfway(t, word: false);
        p.present(learning.Card(
          itemId: s.itemsFor('cyrl').first.id,
          script: 'cyrl',
          assistance: learning.Assistance.recall,
          isNew: true,
          isReview: false,
          purpose: learning.CardPurpose.claim,
        ));
        await t.pump();
        await writeStroke(t, strokeIn(t, const Key('slot-target')), start: const Duration(seconds: 20));
        expect(await time(t, () => p.feedback != null), closeTo(2100, 100));
        expect(p.hint.step, HintStep.blank);
      });

      testWidgets('with the automatic check off the help comes and no verdict', (t) async {
        final (p, _, _) = await halfway(t, word: false);
        p
          ..resetInk()
          ..setAutoCheck(false);
        await writeStroke(t, strokeIn(t, const Key('slot-target')), start: const Duration(seconds: 20));
        await pumpToHint(t, p, HintStep.full);
        await t.pump(const Duration(seconds: 30));
        expect(p.feedback, isNull);
      });

      testWidgets('with nothing more to show the check runs as before', (t) async {
        // No stroke data: the whole model is the last help.
        final (p, _, _) = await halfway(t, word: false);
        p.resetInk();
        await pumpToHint(t, p, HintStep.full);
        await writeStroke(t, strokeIn(t, const Key('slot-target')), start: const Duration(seconds: 20));
        expect(await time(t, () => p.feedback != null), closeTo(2100, 100));
      });

      testWidgets('ink over a recorded verdict brings no model back', (t) async {
        final (p, _, _) = await halfway(t, word: false);
        p.hint.tap();
        await t.pump(const Duration(seconds: 1));
        await p.submitAttempt();
        await t.pump(ms * 200);
        await writeStroke(t, strokeIn(t, const Key('slot-target')), start: const Duration(seconds: 20));
        expect((p.feedback != null, p.hint.model), (true, 0));
      });
    });

    testWidgets('in the middle of a wait no frame is scheduled', (t) async {
      final (_, p) = await page(t);
      await t.pumpAndSettle();
      expect(p.hint.step, HintStep.blank);
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      await pumpToHint(t, p, HintStep.full);
      await t.pumpAndSettle();
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
    });

    testWidgets('ink that runs far out of the box is drawn faint once checked', (t) async {
      final (_, p) = await page(t);
      final ink = p.inkFor(PracticeSlot.target);
      final slot = t.getRect(find.byKey(const Key('slot-target')));
      await writeStroke(t, strokeIn(t, const Key('slot-target')), start: Duration.zero);
      await writeStroke(t, [slot.centerRight - const Offset(10, 20), slot.centerRight + const Offset(600, -20)], start: const Duration(seconds: 1));
      expect(ink.unread, isEmpty);
      await p.submitAttempt();
      await t.pump();
      expect(ink.unread, {ink.inkStrokes.last});
    });
  });
}

extension on double {
  Duration get seconds => Duration(milliseconds: (this * 1000).round());
}
