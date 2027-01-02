// The tabs of the top edge, the one page turn, the settings pages and the left
// hand (r2-tabs).
import 'dart:math' as math;

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/section.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/learning/hint_timing.dart';
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook/page_flip.dart';
import 'package:escriba/notebook/page_riffle.dart';
import 'package:escriba/notebook/pages/quick/quick_page.dart';
import 'package:escriba/notebook/pages/quick/quick_rows.dart';
import 'package:escriba/notebook/paper_painter.dart' show PageSide;
import 'package:escriba/notebook/top_tabs.dart';
import 'package:escriba/notebook_ui/theme.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show finishFlip, loadScriptFonts, loadUiFonts;
import '../scribbles/scribble_app.dart';

const small = Size(656, 944), sizes = [ipad, portrait, small, phone];

/// The ink of every text is clear of every other's, of every circle but its
/// own, and of the page's edges; it stands on a rule, and nothing scrolls.
void _measure(WidgetTester t, RuleMetrics m, Size page, String why) {
  final l = m.lineSpacing;
  final ink = <(String, Rect, Element)>[];
  for (final e in find.byType(RichText).evaluate()) {
    final box = e.renderObject! as RenderParagraph;
    final text = box.text.toPlainText(includePlaceholders: false).trim();
    if (text.isEmpty) continue;
    var size = 0.0;
    box.text.visitChildren((s) {
      if (s is TextSpan && (s.text ?? '').isNotEmpty) size = math.max(size, s.style?.fontSize ?? 0);
      return true;
    });
    if (size == 0) size = box.text.style!.fontSize!;
    expect(box.didExceedMaxLines, isFalse, reason: '$why: "$text" is cut');
    final at = box.localToGlobal(Offset.zero);
    final baseline = at.dy + box.getDryBaseline(box.constraints, TextBaseline.alphabetic)!;
    ink.add((text, Rect.fromLTRB(at.dx, baseline - size * 0.6, at.dx + box.size.width, baseline + size * 0.12), e));
    expect(at.dx >= 0 && at.dx + box.size.width <= page.width + 0.5, isTrue, reason: '$why: "$text" leaves the page');
    expect(baseline, lessThan(page.height), reason: '$why: "$text" is below the page');
  }
  for (final (i, a) in ink.indexed) {
    for (final b in ink.skip(i + 1)) {
      expect(a.$2.deflate(0.5).overlaps(b.$2.deflate(0.5)), isFalse, reason: '$why: "${a.$1}" ${a.$2} on "${b.$1}" ${b.$2}');
    }
  }
  final rings = <(Pick, Rect)>[];
  for (final e in find.byType(Pick).evaluate()) {
    final pick = e.widget as Pick, box = e.renderObject! as RenderBox;
    // Any may be chosen.
    final ring = pick.ring(box.size, l).getBounds().shift(box.localToGlobal(Offset.zero));
    for (final o in ink) {
      final own = find.descendant(of: find.byWidget(pick), matching: find.byWidget(o.$3.widget)).evaluate().isNotEmpty;
      if (own) {
        expect(ring.left <= o.$2.left && ring.right >= o.$2.right, isTrue, reason: '$why: the circle of "${o.$1}" $ring cuts it ${o.$2}');
      } else {
        expect(ring.overlaps(o.$2.deflate(0.5)), isFalse, reason: '$why: the circle of "${pick.text}" $ring is on "${o.$1}" ${o.$2}');
      }
    }
    for (final (p, r) in rings) {
      if ((r.center.dy - ring.center.dy).abs() > l / 2) continue;
      expect(r.overlaps(ring), isFalse, reason: '$why: the circles of "${p.text}" and "${pick.text}"');
    }
    rings.add((pick, ring));
  }
  for (final e in find.byType(Scrollable).evaluate()) {
    expect(((e as StatefulElement).state as ScrollableState).position.maxScrollExtent, 0, reason: '$why scrolls');
  }
}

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
  NotebookState book(WidgetTester t) => t.state<NotebookState>(find.byType(Notebook));

  Future<void> open(WidgetTester t, Size size, {bool left = false}) async {
    s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['latn-es', 'cyrl']));
    vms = await pumpReal(t, size, s);
    if (left) vms.practice.setPen(const PenSettings(leftHanded: true));
    await t.pump(const Duration(milliseconds: 100));
  }

  Future<void> tap(WidgetTester t, String id) async {
    await t.tap(find.byKey(Key(id)));
    await finishFlip(t);
  }

  test('the tabs stand apart, in the order of their pages, a fingertip each', () {
    for (final size in [...sizes, const Size(744, 1133), const Size(1133, 744), const Size(1024, 768)]) {
      for (final left in [false, true]) {
        for (final scribbles in [false, true]) {
          final layout = NotebookLayout.of(size, leftHanded: left);
          final tabs = topTabs(layout, scribbles: scribbles, modes: PracticeMode.values);
          Rect? before;
          var place = -1;
          for (final t in tabs) {
            final r = t.touch(layout.topRoom, landscape: layout.landscape), why = '${t.id} at $size: $r';
            expect(r.width, greaterThanOrEqualTo(43.99), reason: why);
            expect(r.height, greaterThanOrEqualTo(43.99), reason: why);
            expect(r.left >= 0 && r.top >= 0 && r.right <= size.width, isTrue, reason: why);
            if (before != null) expect(r.left, greaterThanOrEqualTo(before.right), reason: why);
            before = r;
            final p = placeInBook((section: Section.practice, leaf: t.leaf ?? PracticeLeaf.now), t.mode ?? PracticeMode.mix);
            expect(p, greaterThan(place), reason: why);
            place = p;
          }
          expect(tabs.first.isScribbles, scribbles);
          if (scribbles) expect(tabs.first.width, greaterThan(tabs[1].width * 1.5));
        }
      }
    }
  });

  for (final (size, left) in [(ipad, false), (portrait, false), (portrait, true)]) {
    testWidgets('from any tab to any tab is one turn, by their order, at $size ${left ? 'left' : 'right'}', (t) async {
      await open(t, size, left: left);
      const order = [
        'scribble-sticker', 'tab-practice-pen', 'tab-practice-hand', 'tab-practice-pace', 'tab-practice-voice', 'tab-practice-eye', 'tab-practice-ideas', //
        'tab-practice-start', 'tab-practice-sofar', 'practice-mode-mix', 'practice-mode-letters', //
        'tab-alphabets', 'tab-languages', 'tab-progress', 'tab-settings',
      ];
      Finder tab(String id) => find.byKey(Key(id));
      var at = order.indexOf('practice-mode-mix');
      // Every distance, both ways.
      for (final to in [0, 10, 1, 14, 6, 9, 10, 9, 4, 13, 5, 7, 11, 3, 2, 12, 8, 0, 14]) {
        await t.tap(tab(order[to]));
        await t.pump();
        await t.pump(const Duration(milliseconds: 100));
        final flip = t.widget<PageFlip>(find.byType(PageFlip));
        final comes = !flip.single || !flip.mirrored ? flip.forward : !flip.forward;
        expect(comes, to > at, reason: '${order[at]} to ${order[to]}');
        expect(find.byType(PageRiffle), findsNothing);
        expect((vms.practice as PracticeController).cardShown, isFalse, reason: 'no clock while it turns');
        await finishFlip(t);
        expect(find.byType(PageFlip), findsNothing);
        expect(t.takeException(), isNull);
        // Open already: nothing.
        await t.tap(tab(order[to]));
        await t.pump(const Duration(milliseconds: 50));
        expect(find.byType(PageFlip), findsNothing, reason: '${order[to]} is open');
        at = to;
      }
      await closeApp(t, s);
    });
  }

  testWidgets('a scribble half written survives every settings tab, and the other hand', (t) async {
    for (final size in [ipad, portrait]) {
      await open(t, size);
      await toScribble(t);
      final c = scribblesOf(vms);
      await writeInBox(t, c);
      final id = c.sentence!.id;
      final ink = c.ink.inkStrokes.length;
      expect(ink, greaterThan(0));
      for (final l in PracticeLeaf.settings) {
        await tap(t, l.tabId);
        if (l == PracticeLeaf.hand) await t.tap(find.byKey(const Key('quick-left-handed')));
        await t.pump(const Duration(seconds: 3));
        expect(c.phase, ScribblePhase.writing, reason: 'not checked behind the page');
      }
      await tap(t, 'tab-settings');
      await tap(t, 'scribble-sticker');
      expect((c.sentence!.id, c.ink.inkStrokes.length), (id, ink));
      await tap(t, 'tab-practice-eye');
      await tap(t, 'quick-settings-close');
      expect(book(t).practiceLeaf, PracticeLeaf.scribble);
      expect((c.sentence!.id, c.ink.inkStrokes.length), (id, ink));
      expect(t.takeException(), isNull);
      await closeApp(t, s);
    }
  });

  testWidgets('a half-written card survives them too', (t) async {
    await open(t, ipad);
    final pc = vms.practice as PracticeController;
    final card = pc.plannerCard;
    await writeStroke(t, strokeIn(t, const Key('slot-target')), start: Duration.zero);
    for (final l in PracticeLeaf.settings) {
      await tap(t, l.tabId);
      await t.pump(const Duration(seconds: 3));
    }
    await tap(t, 'quick-settings-close');
    expect(book(t).practiceLeaf, PracticeLeaf.now);
    expect(pc.plannerCard, same(card));
    expect(pc.inkFor(PracticeSlot.target).inkStrokes, hasLength(1));
    await closeApp(t, s);
  });

  for (final size in sizes) {
    for (final left in [false, true]) {
      testWidgets('each settings tab is one page at $size, ${left ? 'left' : 'right'} hand', (t) async {
        await open(t, size, left: left);
        for (final l in PracticeLeaf.settings) {
          book(t).openPracticeLeaf(l);
          await finishFlip(t);
          expect(t.takeException(), isNull, reason: l.name);
          expect(find.byKey(Key('quick-${l.name}')), findsOneWidget);
          for (final e in find.descendant(of: find.byType(Notebook), matching: find.byType(Scrollable)).evaluate()) {
            final p = (e as StatefulElement).state as ScrollableState;
            expect(p.position.maxScrollExtent, 0, reason: '${l.name} scrolls');
          }
        }
        await closeApp(t, s);
      });
    }
  }

  // Larger text makes the rules wider, and all is sized from them.
  for (final (size, side, spiral) in const [
    (Size(525, 726), PageSide.left, false), // iPad
    (Size(525, 697), PageSide.left, false), // beside its bars
    (Size(733, 1079), PageSide.single, true),
    (Size(733, 1026), PageSide.single, true),
    (Size(580, 860), PageSide.single, true),
    (Size(338, 780), PageSide.single, true),
  ]) {
    for (final bold in [false, true]) {
      testWidgets('nothing covers or cuts anything at $size${bold ? ', bold' : ''}', (t) async {
        await open(t, portrait);
        final plain = RuleMetrics.forPage(size, spiralEdge: spiral);
        final most = math.max(plain.lineSpacing, math.min(size.height / 16, size.width / 9.5));
        for (final scale in [1.0, 1.12, 1.24, 1.35]) {
          final m = RuleMetrics(lineSpacing: math.min(plain.lineSpacing * scale, most).roundToDouble(), marginX: plain.marginX);
          for (final leaf in PracticeLeaf.settings) {
            for (final half in side == PageSide.left ? [PageSide.left, PageSide.right] : [side]) {
              final why = '${leaf.name}, ${half.name}, text $scale, rules ${m.lineSpacing}';
              await t.pumpWidget(MediaQuery(
                data: MediaQueryData(boldText: bold),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: size.width - 24,
                      height: size.height - m.lineSpacing * 1.6,
                      child: RulesScope(
                        metrics: m,
                        child: QuickPage(
                          key: ValueKey(why),
                          viewModels: vms,
                          leaf: leaf,
                          side: half,
                          tabs: side == PageSide.single && size.width < 600 ? PracticeLeaf.settings : const [],
                        ),
                      ),
                    ),
                  ),
                ),
              ));
              await t.pump(const Duration(seconds: 1));
              expect(t.takeException(), isNull, reason: why);
              _measure(t, m, Size(size.width - 24, size.height - m.lineSpacing * 1.6), why);
            }
          }
        }
        await closeApp(t, s);
      });
    }
  }

  testWidgets('left handed: the side tabs go left, the top ones stay, and it is kept', (t) async {
    for (final size in sizes) {
      await open(t, size);
      final middle = size.width / 2;
      double x(String id) => t.getCenter(find.byKey(Key(id))).dx;
      expect(x('tab-alphabets'), greaterThan(middle));
      book(t).openPracticeLeaf(PracticeLeaf.hand);
      await finishFlip(t);
      await t.tap(find.byKey(const Key('quick-left-handed')));
      await t.pump(const Duration(milliseconds: 500));
      for (final id in ['tab-alphabets', 'tab-settings', 'tab-practice-start', 'tab-practice-now']) {
        expect(x(id), lessThan(size.width * 0.15), reason: '$id at $size');
      }
      expect(x('scribble-sticker'), lessThan(x('practice-mode-mix')));
      if (size.width < size.height) expect(x('spiral'), greaterThan(middle));
      final again = await testServices(repo: s.repo);
      expect(again.pen.leftHanded, isTrue);
      again.dispose();
      await closeApp(t, s);
    }
  });

  testWidgets('hint speed and progress are chosen on the eye page', (t) async {
    await open(t, ipad);
    await tap(t, 'tab-practice-eye');
    await tap(t, 'quick-hint-speed-slow');
    await tap(t, 'quick-hint-progress-glimpse');
    expect((s.hintPrefs.speed, s.hintPrefs.progress), (HintSpeed.slow, HintProgress.glimpse));
    await closeApp(t, s);
  });

  testWidgets('reduced motion: the page is there at once', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(t, ipad);
    await t.tap(find.byKey(const Key('tab-practice-eye')));
    await t.pump();
    expect(find.byType(PageFlip), findsNothing);
    expect(find.byKey(const Key('quick-eye')), findsOneWidget);
    await closeApp(t, s);
  });
}
