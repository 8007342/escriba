// The settings pages that explain themselves (r4-journeys): one place for each
// setting, the live example, and the notes that come once.
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/section.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/writing_canvas.dart';
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook/pages/quick/example.dart';
import 'package:escriba/notebook/pages/quick/quick_rows.dart';
import 'package:escriba/notebook/tab_notes.dart';
import 'package:escriba/notebook_ui/rabbit.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show finishFlip, loadScriptFonts, loadUiFonts;
import '../scribbles/scribble_app.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  setUp(() => ScribbleController.source = FileScribbles());
  tearDown(() => ScribbleController.source = const ScribbleSource());

  late AppServices s;
  late NotebookViewModels vms;
  final note = find.byKey(const Key('tab-note'));
  NotebookState book(WidgetTester t) => t.state<NotebookState>(find.byType(Notebook));

  Future<void> open(WidgetTester t, Size size, {FakeGrader? grader, Map<String, Object?> settings = const {}, List<String> targets = const ['latn-es', 'cyrl']}) async {
    final p = calibratedProfile(targets: targets);
    s = await testServices(grader: grader ?? FakeGrader(), profile: p.copyWith(settings: {...p.settings, ...settings}));
    vms = await pumpReal(t, size, s);
    await t.pump(const Duration(milliseconds: 100));
  }

  /// Writes and waits for the check by itself.
  Future<void> write(WidgetTester t) async {
    await writeStroke(t, strokeIn(t, const Key('slot-target')), start: Duration.zero);
    for (var i = 0; i < 40 && vms.practice.feedback == null; i++) {
      await t.pump(const Duration(milliseconds: 250));
    }
    expect(vms.practice.feedback, isNotNull);
    await t.pump(const Duration(milliseconds: 400));
  }

  testWidgets('each setting stands on one page', (t) async {
    await open(t, portrait);
    final where = <String, List<PracticeLeaf>>{};
    for (final l in PracticeLeaf.settings) {
      book(t).openPracticeLeaf(l);
      await finishFlip(t);
      for (final w in [...t.widgetList<PickRow<Object?>>(find.byWidgetPredicate((w) => w is PickRow))]) {
        (where[w.keyPrefix] ??= []).add(l);
      }
      for (final w in t.widgetList<TickRow>(find.byType(TickRow))) {
        (where[w.id] ??= []).add(l);
      }
    }
    for (final e in where.entries) {
      expect(e.value, hasLength(1), reason: e.key);
    }
    for (final id in ['quick-left-handed', 'quick-touch', 'quick-writing-size']) {
      expect(where[id], [PracticeLeaf.hand], reason: id);
    }
    for (final id in ['quick-auto-check', 'quick-pace', 'quick-auto-advance', 'quick-next-scribble']) {
      expect(where[id], [PracticeLeaf.pace], reason: id);
    }
    for (final id in ['quick-hint-speed', 'quick-hint-progress', 'quick-scribble-hints']) {
      expect(where[id], [PracticeLeaf.eye], reason: id);
    }
    await closeApp(t, s);
  });

  testWidgets('without Scribbles the languages can still be chosen', (t) async {
    for (final size in [ipad, portrait, phone]) {
      await open(t, size, targets: ['cyrl', 'grek']);
      expect(vms.practice.scribbles?.offered ?? false, isFalse);
      if (size != phone) {
        await t.tap(find.byKey(const Key('tab-practice-ideas')));
      } else {
        await t.tap(find.byKey(const Key('tab-practice-pen')));
        await finishFlip(t);
        await t.tap(find.byKey(const Key('quick-tab-ideas')));
      }
      await finishFlip(t);
      await t.tap(find.byKey(const Key('quick-scope-cyrl')));
      await t.pump(const Duration(milliseconds: 100));
      expect(s.practiceFocus.scripts, {'cyrl'});
      expect(t.takeException(), isNull);
      await closeApp(t, s);
    }
  });

  testWidgets('on a phone the circle around a page is clear of the names beside it', (t) async {
    for (final size in [phone, const Size(360, 780)]) {
      await open(t, size);
      book(t).openPracticeLeaf(PracticeLeaf.pace);
      await finishFlip(t);
      Finder tab(PracticeLeaf l) => find.byKey(Key('quick-tab-${l.name}'));
      final middle = t.getCenter(tab(PracticeLeaf.pace)).dx;
      for (final (l, k) in [(PracticeLeaf.hand, -1), (PracticeLeaf.voice, 1)]) {
        final name = t.getRect(find.descendant(of: tab(l), matching: find.text(l.short)));
        expect(k < 0 ? name.right : name.left, k < 0 ? lessThan(middle - 19) : greaterThan(middle + 19), reason: '${l.short} at $size');
      }
      await closeApp(t, s);
    }
  });

  testWidgets('going on by itself is chosen for cards and for Scribbles', (t) async {
    await open(t, ipad);
    book(t).openPracticeLeaf(PracticeLeaf.pace);
    await finishFlip(t);
    await t.tap(find.byKey(const Key('quick-auto-advance-off')));
    await t.tap(find.byKey(const Key('quick-next-scribble-off')));
    await t.pump(const Duration(milliseconds: 100));
    expect((s.autoAdvance, vms.practice.scribbles!.nextScribble), (false, NextScribble.off));
    await closeApp(t, s);
  });

  testWidgets('the example plays once, again after a change with the new wait, and then draws no frame', (t) async {
    await open(t, ipad);
    for (final l in [PracticeLeaf.hand, PracticeLeaf.pace, PracticeLeaf.voice, PracticeLeaf.eye]) {
      book(t).openPracticeLeaf(l);
      await finishFlip(t);
      await t.pump(const Duration(milliseconds: 300));
      expect(SchedulerBinding.instance.hasScheduledFrame, isTrue, reason: '${l.name} plays');
      await t.pumpAndSettle(const Duration(milliseconds: 200), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 20));
      expect(SchedulerBinding.instance.transientCallbackCount, 0, reason: l.name);
    }
    book(t).openPracticeLeaf(PracticeLeaf.pace);
    await finishFlip(t);
    await t.pumpAndSettle();
    ExampleSpec now() => t.widget<MenuExample>(find.byType(MenuExample)).spec;
    final before = now();
    await t.tap(find.byKey(const Key('quick-pace-patient')));
    await t.pump(const Duration(milliseconds: 600));
    expect(now().checked, greaterThan(before.checked));
    expect(SchedulerBinding.instance.transientCallbackCount, greaterThan(0));
    await t.pumpAndSettle();
    await closeApp(t, s);
  });

  test('the rabbit goes as the tempo is set', () {
    RabbitPose waits(CheckPaceOption p, {bool checks = true}) =>
        ExampleSpec(leaf: PracticeLeaf.pace, pen: const PenSettings(), pace: p, checks: checks).waits;
    RabbitPose goes(NextScribble? n, {bool card = true}) =>
        ExampleSpec(leaf: PracticeLeaf.pace, pen: const PenSettings(), scribbleGoes: n, cardGoes: card).goesOn;
    expect([for (final p in CheckPaceOption.values) waits(p)], [RabbitPose.dash, RabbitPose.hop, RabbitPose.sit]);
    expect(waits(CheckPaceOption.quick, checks: false), RabbitPose.sit);
    expect([goes(NextScribble.slow), goes(NextScribble.fast), goes(NextScribble.off)], [RabbitPose.sit, RabbitPose.dash, RabbitPose.sit]);
    expect([goes(null), goes(null, card: false)], [RabbitPose.hop, RabbitPose.sit]);
  });

  testWidgets('reduced motion: the example is a still picture', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(t, ipad);
    for (final l in [PracticeLeaf.eye, PracticeLeaf.pace]) {
      book(t).openPracticeLeaf(l);
      await t.pump();
      await t.pump();
      expect(find.byType(MenuExample), findsOneWidget);
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
    }
    await t.tap(find.byKey(const Key('quick-pace-patient')));
    await t.pump();
    await t.pump();
    expect(SchedulerBinding.instance.transientCallbackCount, 0, reason: 'the rabbit sits down at once');
    await closeApp(t, s);
  });

  for (final size in [ipad, portrait, phone]) {
    testWidgets('a check that came by itself and refused: one note, a tap opens the page, never again, at $size', (t) async {
      await open(t, size, grader: FakeGrader(legible: false));
      await write(t);
      expect(note, findsOneWidget);
      final r = t.getRect(note), page = Offset.zero & size;
      expect(page.contains(r.topLeft) && page.contains(r.bottomRight), isTrue, reason: '$r');
      await t.tap(note);
      await finishFlip(t);
      await t.pump();
      expect(book(t).practiceLeaf, PracticeLeaf.pace);
      expect(KnownMenus.has(vms.practice, PracticeLeaf.pace), isTrue);
      expect(note, findsNothing);
      await closeApp(t, s);
      final again = await testServices(repo: s.repo);
      expect(KnownMenus.has(PracticeController(again), PracticeLeaf.pace), isTrue);
      again.dispose();
    });
  }

  // A card and a Scribble, before and after the check: whatever the note, it
  // lies over no title, writing box, button or word.
  for (final size in [ipad, portrait, const Size(744, 1133), const Size(656, 944), phone, const Size(360, 780), const Size(844, 390)]) {
    for (final left in [false, true]) {
      testWidgets('no note covers anything at $size, ${left ? 'left' : 'right'} hand', (t) async {
        // The same scribbles in every run.
        await open(t, size, grader: FakeGrader(legible: false), settings: {ScribbleKeys.deck: const {'seed': 3}});
        vms.practice.setPen(vms.practice.quickSettings.pen.copyWith(leftHanded: left));
        vms.practice.scribbles!.hints = ScribbleHints.full;
        await t.pump(const Duration(milliseconds: 500));

        final layer = find.byType(TabNotes);
        Future<void> clear(String where) async {
          final there = <(String, Rect)>[];
          void add(String what, Finder f) {
            for (final e in f.evaluate()) {
              final box = e.renderObject! as RenderBox;
              if (box.hasSize && !box.size.isEmpty) there.add((what, box.localToGlobal(Offset.zero) & box.size));
            }
          }

          final state = t.state<TabNotesState>(layer)..show(null);
          await t.pump();
          for (final e in find.byType(RichText).hitTestable().evaluate()) {
            final text = (e.widget as RichText).text.toPlainText();
            // The page's number may be covered.
            if (!RegExp(r'^\W*\d+\W*$').hasMatch(text)) add('"$text"', find.byElementPredicate((x) => x == e));
          }
          add('the title', find.byKey(const Key('page-title')));
          add('a writing box', find.byType(WritingCanvas));
          add('a button', find.byWidgetPredicate((w) => w is GestureDetector && w.onTap != null).hitTestable());
          expect({for (final (what, _) in there) what}, containsAll(['a writing box', 'a button']), reason: where);
          final at = state.widget.page;
          for (final n in TabNote.values) {
            state.show(n);
            await t.pump();
            await t.pump(const Duration(milliseconds: 400));
            final r = t.getRect(note), why = '${n.name} at $r, $where';
            expect(at.contains(r.topLeft) && at.contains(r.bottomRight), isTrue, reason: '$why, page $at');
            for (final (what, o) in there) {
              expect(r.overlaps(o.deflate(0.5)), isFalse, reason: '$why, lies on $what $o');
            }
            expect(t.takeException(), isNull, reason: why);
          }
          state.show(null);
          await t.pump();
        }

        expect(find.byKey(const Key('page-title')), findsWidgets);
        await clear('a card');
        await write(t);
        await clear('a card that was refused');
        await toScribble(t);
        await clear('a Scribble');
        final c = scribblesOf(vms);
        await writeInBox(t, c);
        for (var i = 0; i < 40 && c.phase == ScribblePhase.writing; i++) {
          await t.pump(const Duration(milliseconds: 250));
        }
        expect(c.phase, isNot(ScribblePhase.writing));
        await t.pump(const Duration(milliseconds: 500));
        await clear('a Scribble that was checked');
        // Where there is least paper: many scribbles, each with its own look.
        if (size.height < 500) {
          // The note about the check has gone.
          await t.pump(TabNotes.stays);
          final seen = <String>{};
          for (var i = 0; i < 40; i++) {
            c.next();
            await t.pump(const Duration(milliseconds: 300));
            seen.add(c.sentence!.id);
            await clear('${c.sentence!.id}, seed ${c.seed}');
          }
          expect(seen.length, greaterThan(30));
        }
        await closeApp(t, s);
      });
    }
  }

  testWidgets('a note leaves at the next touch, which goes where it was meant', (t) async {
    await open(t, ipad, grader: FakeGrader(legible: false));
    await write(t);
    expect(note, findsOneWidget);
    final pc = vms.practice as PracticeController;
    await t.tap(find.byKey(const Key('ink-reset')));
    await t.pump();
    expect(note, findsNothing);
    expect(pc.inkFor(PracticeSlot.target).inkStrokes, isEmpty);
    expect(KnownMenus.has(pc, PracticeLeaf.pace), isFalse, reason: 'nobody had time to read it');
    await closeApp(t, s);
  });

  testWidgets('read for its time, it does not come again', (t) async {
    await open(t, ipad, grader: FakeGrader(legible: false));
    await write(t);
    expect(note, findsOneWidget);
    await t.pump(TabNotes.stays);
    await t.pump();
    expect(note, findsNothing);
    expect(KnownMenus.has(vms.practice, PracticeLeaf.pace), isTrue);
    await closeApp(t, s);
  });

  testWidgets('who asked for the check, or set the wait before, is told nothing', (t) async {
    await open(t, ipad, grader: FakeGrader(legible: false));
    await writeStroke(t, strokeIn(t, const Key('slot-target')), start: Duration.zero);
    await t.tap(find.byKey(const Key('practice-check')));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 400));
    expect(vms.practice.feedback, isNotNull);
    expect(note, findsNothing);
    await closeApp(t, s);

    await open(t, ipad, grader: FakeGrader(legible: false), settings: {'checkPace': 'normal'});
    await write(t);
    expect(note, findsNothing);
    await closeApp(t, s);
  });
}
