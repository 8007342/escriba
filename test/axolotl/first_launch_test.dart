import 'package:escriba/app/bootstrap.dart';
import 'package:escriba/app/launch_ink.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/app/section.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/writing_size.dart';
import 'package:escriba/axolotl/alive.dart';
import 'package:escriba/axolotl/axolotl_sample.dart';
import 'package:escriba/axolotl/figure.dart';
import 'package:escriba/axolotl/first_launch.dart';
import 'package:escriba/axolotl/tells.dart';
import 'package:escriba/ink/model.dart';
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook/opening/cover_opening.dart';
import 'package:escriba/notebook/pages/hello_page.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/notebook/pages/stroke_demo.dart';
import 'package:escriba/notebook/tab_notes.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show finishFlip, loadUiFonts;
import '../perf/idle_frames_test.dart' show expectIdle;

const ipad = Size(1180, 820), upright = Size(820, 1180), phone = Size(390, 844), phoneWide = Size(844, 390);

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  group('when it comes', () {
    test('with an empty store, and not again once it was left', () async {
      final repo = MemoryRepository();
      final s = await testServices(placed: false, repo: repo);
      final f = await FirstLaunch.of(s);
      expect(f.due, isTrue);
      realViewModels(s, hello: f); // Practice writes its own records.
      await pumpEventQueue();
      expect((await FirstLaunch.of(s)).due, isTrue, reason: 'closed before it was drawn');
      f.passBy();
      await pumpEventQueue();
      expect(f.due, isFalse);
      expect((await FirstLaunch.of(s)).due, isFalse);
    });

    test('never with a stored profile, an answer or a letter', () async {
      expect((await FirstLaunch.of(await testServices(profile: calibratedProfile()))).due, isFalse);
      final a = await testServices();
      await a.addAttempt(StoredAttempt(itemId: 'a', createdAt: DateTime.utc(2027)));
      expect((await FirstLaunch.of(a)).due, isFalse);
    });

    test('history from another device ends it, but not under the pen', () async {
      for (final begun in [false, true]) {
        final s = await testServices();
        final f = await FirstLaunch.of(s);
        if (begun) f.begin();
        await s.updateProfile(s.profile.copyWith(targetScripts: ['grek']));
        expect(f.due, begun);
      }
    });

    test('erasing everything brings it back, and its drawing is gone', () async {
      final s = await testServices();
      final f = await FirstLaunch.of(s);
      f.drawn(axolotlStrokes, const DrawingTells());
      await pumpEventQueue();
      final again = await FirstLaunch.of(s);
      expect((again.due, again.drawing?.length), (false, 6));
      await s.eraseAll();
      await pumpEventQueue();
      expect((f.due, f.drawing), (true, null));
    });
  });

  group('what the drawing tells', () {
    List<InkStroke> by(InkPointerKind kind, double scale) => [
      for (final d in axolotlStrokes)
        InkStroke(kind, samples: [for (final (i, p) in d.indexed) InkSample(x: p.dx * 300 * scale, y: p.dy * 300 * scale, tMicros: i * 8000)]),
    ];

    test('finger or pen, and the size of a pen', () {
      expect(DrawingTells.of(by(InkPointerKind.touch, 1), side: 300).input, InputClass.coarse);
      expect(DrawingTells.of(by(InkPointerKind.pen, 1), side: 300).size, isNull);
      expect(DrawingTells.of(by(InkPointerKind.pen, 0.4), side: 300).size, WritingSize.small);
      expect(DrawingTells.of(by(InkPointerKind.touch, 0.4), side: 300).size, isNull);
      expect(DrawingTells.of([...by(InkPointerKind.pen, 1), ...by(InkPointerKind.touch, 1)], side: 300).input, isNull);
    });

    test('the hand, only when the palm is surely on one side', () {
      bool? hand(List<double> palms, {int strokes = 6}) {
        final w = PalmWatch();
        for (var k = 0; k < strokes; k++) {
          w.penDown();
          for (var i = 0; i < 40; i++) {
            w
              ..palm(1, Offset(400 + palms[i % palms.length], 450))
              ..pen(const Offset(400, 400));
          }
        }
        return w.leftHanded;
      }

      expect(hand([-120]), isTrue);
      expect(hand([120]), isFalse);
      expect(hand([-120, 120]), isNull);
      expect(hand([-120], strokes: 2), isNull);
      expect(hand([-600]), isNull, reason: 'the other hand holds the paper');
    });

    test('it sets only what the learner has not', () async {
      Future<AppServices> after(Map<String, Object?> settings) async {
        final s = await testServices();
        final f = await FirstLaunch.of(s);
        f.drawn(axolotlStrokes, const DrawingTells(leftHanded: true, size: WritingSize.small, input: InputClass.fine));
        await s.updateProfile(s.profile.copyWith(settings: settings));
        f.applyTells();
        return s;
      }

      final fresh = await after({});
      expect((fresh.pen.leftHanded, fresh.writingSize, fresh.observedInput), (true, WritingSize.small, InputClass.fine));
      expect(fresh.profile.settings[SettingKeys.pen], {'leftHanded': true}, reason: 'no ink is chosen for the learner');
      final chosen = await after({'pen': {'leftHanded': false}, 'writingSize': 'large'});
      expect((chosen.pen.leftHanded, chosen.writingSize), (false, WritingSize.large));
    });
  });

  group('the page', () {
    Future<(AppServices, FirstLaunch)> start(WidgetTester t, Size size, {bool still = false, Map<String, Object?> settings = const {}}) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      if (still) {
        t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      }
      final s = await testServices(placed: false, deviceLanguage: 'es');
      final hello = await FirstLaunch.of(s);
      if (settings.isNotEmpty) await s.updateProfile(s.profile.copyWith(settings: settings));
      await t.pumpWidget(EscribaBootstrap(start: () async => realViewModels(s, hello: hello)));
      for (var i = 0; i < 400 && !hello.shown.value; i++) {
        await t.pump(const Duration(milliseconds: 10));
      }
      expect(hello.shown.value, isTrue);
      return (s, hello);
    }

    HelloDrawingState state(WidgetTester t) => t.state(find.byType(HelloDrawing));
    NotebookState book(WidgetTester t) => t.state(find.byType(Notebook));

    var clock = Duration.zero;
    Future<void> draw(WidgetTester t, List<List<Offset>> strokes, {PointerDeviceKind kind = PointerDeviceKind.touch}) async {
      final f = state(t).ink.frame!, origin = t.getTopLeft(find.byType(HelloDrawing));
      for (final d in strokes) {
        await writeStroke(t, [for (final p in d) origin + Offset(f.left + p.dx * f.width, f.top + p.dy * f.height)], start: clock += const Duration(seconds: 3), ms: 20, kind: kind);
      }
    }

    for (final (size, kind) in const [
      (ipad, PointerDeviceKind.stylus),
      (upright, PointerDeviceKind.stylus),
      (phone, PointerDeviceKind.touch),
      (phoneWide, PointerDeviceKind.mouse),
    ]) {
      testWidgets('watch, draw, and it goes on by itself ($size, ${kind.name})', (t) async {
        final (s, hello) = await start(t, size);
        expect(book(t).practiceLeaf, PracticeLeaf.hello);
        expect(find.byKey(const Key('tab-practice')), findsNothing);
        await t.pump(const Duration(milliseconds: 1200));
        await t.pump(const Duration(milliseconds: 300));
        expect(find.byType(StrokeOrderDemo), findsOneWidget);
        final f = state(t).ink.frame!;
        expect(f.width, greaterThan(150));
        final past = t.getRect(find.byKey(const Key('hello-go-on')));
        for (final k in const ['hello-check', 'hello-erase', 'hello-strokes']) {
          expect(t.getRect(find.byKey(Key(k))).overlaps(past), isFalse, reason: k);
        }
        await draw(t, axolotlStrokes, kind: kind);
        await t.pump(const Duration(milliseconds: 300));
        expect(find.byType(StrokeOrderDemo), findsNothing, reason: 'the strokes stop for who writes');
        await t.pump(const Duration(milliseconds: 600));
        expect(state(t).step, HelloStep.alive);
        expect(hello.due, isTrue);
        await t.pump(AliveAxolotl.life);
        await t.pump(const Duration(milliseconds: 20));
        expect(hello.due, isFalse);
        await finishFlip(t);
        await t.pump(const Duration(milliseconds: 500));
        expect(book(t).practiceLeaf, PracticeLeaf.now);
        expect(find.byKey(const Key('tab-practice')), findsOneWidget);
        expect(hello.drawing, hasLength(6));
        expect(s.observedInput, kind == PointerDeviceKind.touch ? InputClass.coarse : InputClass.fine);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }

    testWidgets('in the ink of this launch, without the notes of the tabs', (t) async {
      final (s, _) = await start(t, ipad);
      s.launchInk = const LaunchInk(1);
      await t.tap(find.byKey(const Key('hello-strokes')), warnIfMissed: false);
      await draw(t, [axolotlStrokes.first]);
      expect(find.byType(TabNotes), findsNothing);
      final surface = t.widget<InkSurface>(find.descendant(of: find.byType(HelloDrawing), matching: find.byType(InkSurface)));
      expect(surface.brush.color, s.pen.color.color);
      expect(s.pen.color, launchInks[1].$1);
      await t.tap(find.byKey(const Key('hello-go-on')));
      await finishFlip(t);
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(TabNotes), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('what is missing is shown, and only that', (t) async {
      await start(t, ipad);
      await draw(t, axolotlStrokes.take(5).toList());
      await t.pump(HelloDrawing.helpAfter);
      await t.pump(const Duration(milliseconds: 300));
      expect(t.widget<StrokeOrderDemo>(find.byType(StrokeOrderDemo)).demo.strokes, hasLength(1));
      await draw(t, [axolotlStrokes[5]]);
      await t.pump(const Duration(milliseconds: 900));
      expect(state(t).step, HelloStep.alive);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a scribble goes, the strokes come again, and a dot never passes', (t) async {
      final (_, hello) = await start(t, upright);
      for (var k = 0; k < 3; k++) {
        await draw(t, [
          [for (var i = 0; i <= 120; i++) Offset(0.1 + (i ~/ 5).remainder(2) * 0.16 * (i % 5) + ((i ~/ 5).isOdd ? 0 : 0.8 - 0.16 * (i % 5)), 0.1 + 0.006 * i)],
        ]);
        await t.pump(HelloDrawing.helpAfter);
        await t.pump(const Duration(milliseconds: 800));
        expect(state(t).ink.inkStrokes, isEmpty);
        expect(find.byType(StrokeOrderDemo), findsWidgets);
      }
      await draw(t, [const [Offset(0.5, 0.5), Offset(0.5, 0.505)]]);
      await t.tap(find.byKey(const Key('hello-check')));
      await t.pump(const Duration(seconds: 5));
      expect((state(t).step, hello.due), (HelloStep.draw, true));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('the eraser and the eye', (t) async {
      await start(t, ipad);
      await draw(t, [axolotlStrokes.first]);
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.byKey(const Key('hello-erase')));
      await t.pump();
      expect(state(t).ink.inkStrokes, isEmpty);
      state(t).playAgain();
      await t.pump();
      expect(t.widget<StrokeOrderDemo>(find.byType(StrokeOrderDemo)).demo.strokes, hasLength(6));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('the quiet way past, at any time', (t) async {
      final (_, hello) = await start(t, phone);
      await t.tap(find.byKey(const Key('hello-go-on')));
      await finishFlip(t);
      await t.pump(const Duration(milliseconds: 500));
      expect((hello.due, hello.drawing, book(t).practiceLeaf), (false, null, PracticeLeaf.now));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('someone who only looks: the page falls silent', (t) async {
      await start(t, ipad);
      await t.pump(const Duration(seconds: 2));
      for (var i = 0; i < 60; i++) {
        await t.pump(const Duration(seconds: 1));
      }
      await expectIdle(t, 'the axolotl');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('reduced motion: all strokes at once, and it still goes on', (t) async {
      final (_, hello) = await start(t, ipad, still: true);
      await t.pump(const Duration(milliseconds: 500));
      await t.pump();
      expect(t.state<StrokeOrderDemoState>(find.byType(StrokeOrderDemo)).finished, isTrue);
      await draw(t, axolotlStrokes);
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(milliseconds: 20));
      await t.pump(const Duration(seconds: 2));
      await t.pump(const Duration(milliseconds: 20));
      expect((hello.due, book(t).practiceLeaf), (false, PracticeLeaf.now));
      await t.pump(const Duration(seconds: 1));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a screen reader hears it in the device\'s language', (t) async {
      final handle = t.ensureSemantics();
      await start(t, ipad);
      await t.pump(const Duration(seconds: 2));
      expect(find.bySemanticsLabel(RegExp('dibuja el ajolote')), findsOneWidget);
      expect(find.bySemanticsLabel('seguir sin dibujar'), findsOneWidget);
      handle.dispose();
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a left hand has the icons on its other side', (t) async {
      await start(t, ipad, settings: {'pen': {'leftHanded': true}});
      final f = state(t).ink.frame!, origin = t.getTopLeft(find.byType(HelloDrawing));
      expect(t.getCenter(find.byKey(const Key('hello-check'))).dx, lessThan(origin.dx + f.left));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('erased while the book is open, it turns to the axolotl', (t) async {
      final (s, hello) = await start(t, ipad);
      await t.tap(find.byKey(const Key('hello-go-on')));
      await finishFlip(t);
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.byKey(const Key('tab-settings')));
      await finishFlip(t);
      await s.eraseAll();
      await t.pump();
      await finishFlip(t);
      expect((hello.due, book(t).practiceLeaf, hello.shown.value), (true, PracticeLeaf.hello, true));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a learner with history opens on the card', (t) async {
      t.view.physicalSize = ipad;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final s = await testServices(profile: calibratedProfile());
      final hello = await FirstLaunch.of(s);
      await t.pumpWidget(EscribaBootstrap(start: () async => realViewModels(s, hello: hello)));
      for (var i = 0; i < 300 && t.state<CoverOpeningState>(find.byType(CoverOpening)).phase != CoverPhase.open; i++) {
        await t.pump(const Duration(milliseconds: 10));
      }
      expect(book(t).practiceLeaf, PracticeLeaf.now);
      expect(find.byKey(const Key('tab-practice')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  });

  testWidgets('the sample plays once, again on a tap, and rests', (t) async {
    Widget app(AxolotlSettings s) => Directionality(textDirection: TextDirection.ltr, child: Center(child: SizedBox(width: 300, height: 200, child: AxolotlSample(settings: s))));
    await t.pumpWidget(app(const AxolotlSettings()));
    await t.pump();
    final st = t.state<AxolotlSampleState>(find.byType(AxolotlSample));
    expect(st.playing, isTrue);
    await t.pumpAndSettle();
    await t.pumpWidget(app(const AxolotlSettings(boxSide: 90)));
    expect(st.playing, isFalse, reason: 'the size shows at once');
    await t.pumpWidget(app(const AxolotlSettings(boxSide: 90, strokeSpeed: 2)));
    expect(st.playing, isTrue);
    await t.pumpAndSettle();
    await t.tap(find.byType(AxolotlSample));
    await t.pump();
    expect(st.playing, isTrue);
    await t.pumpAndSettle();
  });
}
