// When help comes to a scribble, without a page.
import 'package:escriba/app/hint_sequence.dart';
import 'package:escriba/learning/hint_timing.dart' show HintProgress, HintSpeed;
import 'package:escriba/learning/learning.dart' show MasteryState;
import 'package:escriba/scribbles/hint_flow.dart';
// It comes with flutter_test.
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

HintInputs inputs({MasteryState state = MasteryState.newItem, int seconds = 3}) => HintInputs(
  state: state,
  strokes: 8,
  characters: 4,
  known: 0.5,
  fullShown: 0,
  patience: Duration(seconds: seconds),
  byItself: false,
);

void main() {
  late HintSequence box;
  late HintFlow flow;
  void run(void Function(FakeAsync t) body, {HintPrefs prefs = const HintPrefs(), ScribbleHints from = ScribbleHints.off}) => fakeAsync((t) {
    box = HintSequence(strokesYield: true)..attach();
    flow = HintFlow(box, prefs: () => prefs);
    box.start(inputs());
    box.strokesReady();
    flow
      ..shown = true
      ..start(from, inputs());
    body(t);
    flow.dispose();
    box.dispose();
  });

  test('much longer than on a card, by the learner\'s own pace', () {
    for (final state in MasteryState.values) {
      for (final patience in [2, 3, 7]) {
        final i = inputs(state: state, seconds: patience), card = hintWaits(i).blank, calm = FlowTiming.calm(i);
        expect(calm, greaterThanOrEqualTo(card * 7));
        expect(calm >= FlowTiming.least && calm <= FlowTiming.most, isTrue);
      }
    }
    expect(FlowTiming.calm(inputs(seconds: 7)), greaterThan(FlowTiming.calm(inputs(seconds: 2))));
  });

  test('the notes, the flash, the model, the strokes, in this order', () => run((t) {
    final seen = <(String, Duration)>[];
    void note(String what) {
      if (seen.every((s) => s.$1 != what)) seen.add((what, t.elapsed));
    }

    void look() {
      if (flow.notes == ScribbleHints.low) note('low');
      expect(flow.notes, isNot(ScribbleHints.full));
      if (box.step != HintStep.blank) note(box.step.name);
    }

    flow.addListener(look);
    box.addListener(look);
    t.elapse(const Duration(minutes: 10));
    expect([for (final s in seen) s.$1], ['low', 'flash', 'blankAgain', 'fadeIn', 'full', 'strokes']);
    final at = {for (final (k, v) in seen) k: v};
    expect(at['low'], flow.calm);
    expect(at['flash'], flow.calm * 2.25);
    expect(at['fadeIn'], flow.calm * 3.25);
    expect(flow.waits, isFalse);
    expect(t.pendingTimers, isEmpty);
  }));

  test('whoever does something begins the wait again', () => run((t) {
    final nearly = flow.calm - const Duration(seconds: 1);
    t.elapse(nearly);
    flow.touched();
    t.elapse(nearly);
    flow
      ..pen = true
      ..pen = false;
    t.elapse(nearly);
    flow.voice = true;
    t.elapse(const Duration(minutes: 5));
    flow.voice = false;
    t.elapse(nearly);
    expect(flow.notes, ScribbleHints.off);
    t.elapse(const Duration(seconds: 1));
    expect(flow.notes, ScribbleHints.low);
  }));

  test('nothing while hidden or after the verdict', () => run((t) {
    flow.shown = false;
    t.elapse(const Duration(minutes: 5));
    flow
      ..shown = true
      ..stop();
    t.elapse(const Duration(minutes: 5));
    expect(flow.notes, ScribbleHints.off);
    expect(t.pendingTimers, isEmpty);
  }));

  test('a tap goes from off to low to full', () => run((t) {
    flow.more();
    expect(flow.notes, ScribbleHints.low);
    flow.more();
    expect(flow.notes, ScribbleHints.full);
    // The box still waits for its own time.
    expect(box.step, HintStep.blank);
  }));

  test('it flashes once, also after the eraser', () => run((t) {
    t.elapse(flow.calm * 1.25 + const Duration(seconds: 2));
    expect(box.step, HintStep.blankAgain);
    box.restart();
    flow.touched();
    t.elapse(flow.calm + const Duration(seconds: 10));
    expect(box.step.index, greaterThanOrEqualTo(HintStep.fadeIn.index));
  }, from: ScribbleHints.low));

  test('the learner\'s choices: how far it goes alone, and how fast', () {
    run((t) {
      t.elapse(const Duration(minutes: 10));
      expect((flow.notes, box.step), (ScribbleHints.off, HintStep.blank));
      // The eye was tapped: its model, and no strokes by themselves.
      box.tap();
      flow.touched();
      t.elapse(const Duration(minutes: 1));
      expect(box.step, HintStep.full);
    }, prefs: const HintPrefs(progress: HintProgress.tap));
    run((t) {
      t.elapse(const Duration(minutes: 10));
      expect((flow.notes, box.step), (ScribbleHints.low, HintStep.blankAgain));
    }, prefs: const HintPrefs(progress: HintProgress.glimpse));
    run((t) {
      t.elapse(flow.calm);
      expect(flow.notes, ScribbleHints.off);
      t.elapse(flow.calm);
      expect(flow.notes, ScribbleHints.low);
    }, prefs: const HintPrefs(speed: HintSpeed.slow));
  });

  test('strokes never come over writing by themselves', () => run((t) {
    box.tap();
    flow
      ..touched()
      ..pen = true;
    box.penDown(null);
    flow.pen = false;
    t.elapse(const Duration(minutes: 10));
    expect((box.step, flow.waits), (HintStep.full, false));
    // An empty box begins anew.
    box.restart();
    flow.touched();
    t.elapse(const Duration(minutes: 10));
    expect(box.step, HintStep.strokes);
  }, from: ScribbleHints.low));

  test('a choice from before', () {
    expect([for (final v in [null, 'off', 'few', 'lots', 'low', 'full', 3]) ScribbleHints.of(v).name], ['off', 'off', 'low', 'full', 'low', 'full', 'off']);
  });
}
