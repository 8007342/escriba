import 'dart:async';

import 'package:escriba/app/bootstrap.dart';
import 'package:escriba/app/mock_view_models.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/app/section.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook/opening/closed_cover.dart';
import 'package:escriba/notebook/opening/cover_opening.dart';
import 'package:escriba/notebook/opening/cover_page.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import '../perf/idle_frames_test.dart' show expectIdle;
import 'app_helpers.dart';

const ipadWide = Size(1180, 820);
const ipadTall = Size(820, 1180);
const phone = Size(390, 844);

/// The page's side of the hand-over, as `web/index.html` keeps it.
class FakePage implements CoverPage {
  FakePage({this.goes = const Duration(milliseconds: 180)});

  /// Null: it never answers.
  final Duration? goes;
  final places = <Rect>[];
  int finished = 0, hurried = 0;

  @override
  bool leftHanded = false;

  @override
  void up(Rect cover, (double, double) coils, Size size, {required bool leftHanded}) => places.add(cover);

  /// Whether it turns its cover itself, as the page does now.
  @override
  bool turns = false;
  final backs = <Rect?>[];

  @override
  void hurry() => hurried++;

  @override
  bool turn({CoverBack? back, Rect? at, required void Function() began, required void Function() done}) {
    if (!turns) return false;
    backs.add(at);
    Timer(const Duration(milliseconds: 320), began);
    Timer(const Duration(milliseconds: 1110), done);
    return true;
  }

  @override
  Future<void> finish() {
    finished++;
    return goes == null ? Completer<void>().future : Future.delayed(goes!);
  }
}

void main() {
  setUpAll(loadUiFonts);

  void screen(WidgetTester tester, Size size, {bool still = false}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (still) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
  }

  CoverPhase phase(WidgetTester tester) => tester.state<CoverOpeningState>(find.byType(CoverOpening)).phase;

  /// Pumps frames of 10 ms; returns after how long [until] held.
  Future<int> pumpUntil(WidgetTester tester, bool Function() until, {int max = 8000}) async {
    for (var ms = 0; ms <= max; ms += 10) {
      if (until()) return ms;
      await tester.pump(const Duration(milliseconds: 10));
    }
    fail('not within $max ms');
  }

  /// Starts the app with the cover's pictures decoded, as on a second start.
  Future<void> start(WidgetTester tester, Future<NotebookViewModels> Function() engines) async {
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    await tester.runAsync(() async {
      for (final a in CoverArt.values) {
        await precacheImage(AssetImage(a.cover), context);
        await precacheImage(AssetImage(a.press), context);
      }
    });
    await tester.pumpWidget(EscribaBootstrap(start: engines));
  }

  Future<void> startWith(WidgetTester tester, FakePage page, {NotebookViewModels? vms, Future<void> Function()? pictures}) => tester.pumpWidget(
    CoverOpening(
      page: () => page,
      pictures: (_, _) => pictures == null ? Future.value() : pictures(),
      open: vms == null ? null : (r) => const SizedBox(key: Key('opened'), child: Text('page', textDirection: TextDirection.ltr)),
    ),
  );

  group('where it lies', () {
    for (final (size, w, h, art, whole) in const [
      (ipadWide, 536, 751, CoverArt.wide, true),
      (ipadTall, 741, 1089, CoverArt.wide, true),
      (phone, 343, 783, CoverArt.tall, true),
      (Size(1366, 1024), 620, 950, CoverArt.wide, true),
      (Size(1920, 1080), 890, 1006, CoverArt.wide, false),
    ]) {
      test('$size', () {
        final l = ClosedCoverLayout.of(size), open = NotebookLayout.of(size);
        expect(l.cover.width, closeTo(w, 1.5));
        expect(l.cover.height, closeTo(h, 1.5));
        expect(l.art, art);
        expect(l.press == l.cover, whole, reason: 'the engraving is stretched with the leather only a little');
        expect(l.press.width / l.press.height, closeTo(art.size.aspectRatio, 0.1));
        if (l.landscape) {
          expect(l.cover.left, open.pages.last.left, reason: 'the spine');
          expect(open.cover.expandToInclude(l.cover), open.cover);
        } else {
          expect(l.cover.expandToInclude(open.pages.first), l.cover);
        }
      });
    }

    test('beside what the system keeps of the screen', () {
      const free = EdgeInsets.only(top: 24, bottom: 20);
      final l = ClosedCoverLayout.of(ipadWide, padding: free);
      expect(l.cover, ClosedCoverLayout.of(const Size(1180, 776)).cover.shift(const Offset(0, 24)));
    });
  });

  group('when it opens', () {
    for (final (ready, turns) in const [(50, 400), (1000, 1000), (5000, 5000)]) {
      testWidgets('ready after $ready ms', (tester) async {
        screen(tester, ipadWide);
        await start(tester, () => Future.delayed(Duration(milliseconds: ready), mockViewModels));
        expect(phase(tester), CoverPhase.closed);
        final at = await pumpUntil(tester, () => phase(tester) == CoverPhase.turning);
        expect(at, inInclusiveRange(turns, turns + 100));
        await tester.pumpAndSettle();
        expect(phase(tester), CoverPhase.open);
      });
    }

    testWidgets('the page goes first, then the cover turns', (tester) async {
      screen(tester, ipadWide);
      final page = FakePage();
      await startWith(tester, page, vms: mockViewModels());
      expect(page.places, [ClosedCoverLayout.of(ipadWide).cover]);
      expect(await pumpUntil(tester, () => phase(tester) == CoverPhase.turning), inInclusiveRange(180, 320));
      expect((page.hurried, page.finished), (1, 1));
      await tester.pumpAndSettle();
    });

    testWidgets('the page stays, its ink going on, until the turn is ready and frames come evenly', (tester) async {
      screen(tester, ipadWide);
      final page = FakePage();
      await startWith(tester, page, vms: mockViewModels());
      await pumpUntil(tester, () => page.hurried == 1);
      // An older page, and something heavy: frames 80 ms apart.
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 80));
        expect((phase(tester), page.finished), (CoverPhase.closed, 0));
      }
      // At last it opens all the same.
      for (var ms = 0; page.finished == 0; ms += 80) {
        expect(ms, lessThan(1000));
        await tester.pump(const Duration(milliseconds: 80));
      }
      await pumpUntil(tester, () => phase(tester) == CoverPhase.open);
    });

    testWidgets('nothing lies over the tabs while they come out', (tester) async {
      screen(tester, ipadWide);
      late Animation<double> reveal;
      await tester.pumpWidget(
        CoverOpening(
          page: () => null,
          pictures: (_, _) => Future.value(),
          open: (r) {
            reveal = r;
            return const SizedBox();
          },
        ),
      );
      await pumpUntil(tester, () => phase(tester) == CoverPhase.turning);
      expect(find.byType(ClosedDesk), findsOneWidget);
      var seen = 0;
      await pumpUntil(tester, () {
        if (reveal.value > 0 && phase(tester) == CoverPhase.turning) {
          seen++;
          expect(find.byType(ClosedDesk), findsNothing);
        }
        return phase(tester) == CoverPhase.open;
      });
      expect(seen, greaterThan(10));
    });
    testWidgets('a late frame delays the turn and jumps over nothing', (tester) async {
      screen(tester, ipadWide);
      await start(tester, () async => mockViewModels());
      await pumpUntil(tester, () => phase(tester) == CoverPhase.turning);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(phase(tester), CoverPhase.turning);
      await tester.pumpAndSettle();
      expect(phase(tester), CoverPhase.open);
    });

    for (final size in const [ipadWide, ipadTall]) {
      testWidgets('the page turns its own cover at $size: the notebook lies open under it', (tester) async {
        screen(tester, size);
        final page = FakePage()..turns = true;
        await startWith(tester, page, vms: mockViewModels());
        // The picture of the left page is made outside the test's clock.
        for (var i = 0; page.backs.isEmpty && i < 50; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
          await tester.pump(const Duration(milliseconds: 10));
        }
        final l = ClosedCoverLayout.of(size);
        expect(page.backs, [l.landscape ? l.leftPage : null]);
        expect(find.byKey(const Key('cover-closed')), findsNothing);
        expect(find.byKey(const Key('cover-turning')), findsNothing);
        expect(phase(tester), CoverPhase.closed);
        expect(await pumpUntil(tester, () => phase(tester) == CoverPhase.turning), inInclusiveRange(300, 340));
        final turn = l.landscape ? CoverOpening.landscapeTurn : CoverOpening.portraitTurn;
        expect(
          await pumpUntil(tester, () => phase(tester) == CoverPhase.open),
          inInclusiveRange(turn.inMilliseconds - 10, turn.inMilliseconds + 40),
        );
        expect(page.finished, 0);
        await tester.pump(const Duration(seconds: 1));
      });
    }

    testWidgets('a page that does not answer, a picture that does not come: it opens', (tester) async {
      screen(tester, phone);
      final page = FakePage(goes: null);
      await startWith(tester, page, vms: mockViewModels(), pictures: () => Completer<void>().future);
      await pumpUntil(tester, () => phase(tester) == CoverPhase.open);
    });
    testWidgets('a picture that fails: it opens', (tester) async {
      screen(tester, phone);
      await startWith(tester, FakePage(), vms: mockViewModels(), pictures: () => Future.error('404'));
      expect(await pumpUntil(tester, () => phase(tester) == CoverPhase.turning), lessThan(400));
      await tester.pumpAndSettle();
    });
  });

  for (final size in const [ipadWide, ipadTall, phone]) {
    testWidgets('nothing moves at $size, and nothing is left moving', (tester) async {
      screen(tester, size);
      final vms = mockViewModels();
      await start(tester, () async => vms);
      final closed = ClosedCoverLayout.of(size);
      final page = find.byKey(Key(closed.landscape ? 'page-right' : 'page-single'));
      await pumpUntil(tester, () => phase(tester) == CoverPhase.turning);
      final before = tester.getRect(page), spiral = tester.getRect(find.byKey(const Key('spiral')));
      expect(closed.cover.expandToInclude(before), closed.cover);
      expect(spiral.left, closeTo(closed.spiral.left, 1e-6));
      expect(spiral.top, closeTo(closed.spiral.top, 1e-6));
      expect(spiral.bottom, closeTo(closed.spiral.bottom, 1e-6));
      final practice = vms.practice as MockPractice;
      expect(practice.cardShown, isFalse, reason: 'nothing is read aloud behind the cover');
      while (phase(tester) == CoverPhase.turning) {
        expect(practice.cardShown, isFalse);
        expect((tester.getRect(page), tester.getRect(find.byKey(const Key('spiral')))), (before, spiral));
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(practice.cardShown, isTrue);
      expect((tester.getRect(page), tester.getRect(find.byKey(const Key('spiral')))), (before, spiral));
      await expectIdle(tester, 'open at $size');
    });
  }

  testWidgets('closed and waiting: still', (tester) async {
    screen(tester, ipadWide);
    await start(tester, () => Completer<NotebookViewModels>().future);
    await tester.pump(const Duration(seconds: 2));
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
    expect(SchedulerBinding.instance.transientCallbackCount, 0);
    expect(find.byKey(const Key('cover-slip')), findsNothing);
    await tester.pump(const Duration(seconds: 7));
    await tester.pump();
    expect(find.byKey(const Key('cover-slip')), findsOneWidget);
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
  });

  testWidgets('reduced motion: closed, then open, no turn', (tester) async {
    screen(tester, ipadWide, still: true);
    await start(tester, () async => mockViewModels());
    final seen = <CoverPhase>{};
    await pumpUntil(tester, () {
      seen.add(phase(tester));
      expect(find.byKey(const Key('cover-turning')), findsNothing);
      return phase(tester) == CoverPhase.open;
    });
    expect(seen, {CoverPhase.closed, CoverPhase.open});
    await expectIdle(tester, 'reduced motion');
  });

  testWidgets('turned round while it opens: open at once', (tester) async {
    screen(tester, ipadWide);
    await start(tester, () async => mockViewModels());
    await pumpUntil(tester, () => phase(tester) == CoverPhase.turning);
    await tester.pump(const Duration(milliseconds: 100));
    tester.view.physicalSize = ipadTall;
    await tester.pump();
    await tester.pump();
    expect(phase(tester), CoverPhase.open);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the data does not open: the cover stays closed, a tap tries again', (tester) async {
    screen(tester, ipadWide);
    var tries = 0;
    await start(tester, () async => ++tries == 1 ? throw StateError('no storage') : mockViewModels());
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(phase(tester), CoverPhase.closed);
    expect(find.textContaining('no storage'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cover-slip')));
    await tester.pump();
    expect(find.byKey(const Key('cover-slip')), findsNothing);
    await pumpUntil(tester, () => phase(tester) == CoverPhase.open);
    expect(tries, 2);
  });

  group('the exercise it opens on', () {
    setUpAll(testCatalog);

    test('a scribble is remembered, the other pages of the run are not', () async {
      final s = await testServices();
      expect(s.openLeaf, PracticeLeaf.now);
      await s.saveOpenLeaf(PracticeLeaf.scribble);
      expect(s.profile.settings[SettingKeys.openLast], {'leaf': 'scribble'});
      await s.saveOpenLeaf(PracticeLeaf.pen);
      expect(s.openLeaf, PracticeLeaf.scribble);
      await s.saveOpenLeaf(PracticeLeaf.now);
      expect(s.openLeaf, PracticeLeaf.now);
    });

    test('a scribble opens Mix until its page is there', () async {
      final s = await testServices(profile: calibratedProfile());
      final p = realViewModels(s).practice;
      p.setMode(PracticeMode.letters);
      expect(openingPlace(p).leaf, PracticeLeaf.now);
      expect(p.focus.mode, PracticeMode.letters, reason: 'the stored mode');
      await s.saveOpenLeaf(PracticeLeaf.scribble);
      expect(openingPlace(p, scribbles: true), (section: Section.practice, leaf: PracticeLeaf.scribble));
      expect(openingPlace(p, scribbles: false), (section: Section.practice, leaf: PracticeLeaf.now));
      expect(p.focus.mode, PracticeMode.mix);
    });
  });
}
