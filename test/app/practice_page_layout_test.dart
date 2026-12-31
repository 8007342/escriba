// The writing page as it is drawn: nothing to press or read under the palm,
// the box never moves, the tags, the paper's rules (practice-card, edge-tags
// and paper-rules specs).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/practice_page.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/guides/measure_guides.dart' show guideHeightsPath, guideHeightsSource, inkOf;
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'app_helpers.dart';

const screens = [Size(1180, 820), Size(820, 1180), Size(390, 844)];
const tags = ['tab-practice-start', 'tab-practice-sofar', 'tab-practice-now', 'tab-practice-pen'];

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  Future<PracticeController> open(WidgetTester tester, Size size, {bool left = false, List<String> targets = const ['arab']}) async {
    final s = await testServices(grader: FakeGrader(feedbackKeys: ['grading.baseline']), profile: calibratedProfile(targets: targets));
    final p = (await pumpReal(tester, size, s)).practice as PracticeController..setAutoAdvance(false);
    if (left) p.setPen(const PenSettings(leftHanded: true));
    return p;
  }

  void show(PracticeController p, String script, String text, learning.Assistance level, {bool word = false}) {
    final s = p.s;
    p.present(learning.Card(
      itemId: word
          ? s.wordsFor(script).firstWhere((w) => w.text == text).item.id
          : s.itemsFor(script).firstWhere((i) => s.catalog.item(i.id)!.glyph == text).id,
      script: script,
      assistance: level,
      isNew: false,
      isReview: false,
      isWord: word,
    ));
  }

  Rect boxOf(WidgetTester tester, PracticeController p) {
    final f = p.inkFor(PracticeSlot.target).frame!;
    return Rect.fromLTWH(f.left, f.top, f.width, f.height).shift(tester.getTopLeft(find.byType(InkSurface)));
  }

  for (final size in screens) {
    for (final left in [false, true]) {
      final at = '$size, ${left ? 'left' : 'right'} hand';
      testWidgets('nothing to press or read under the palm at $at', (tester) async {
        final p = await open(tester, size, left: left);
        final page = find.byKey(Key(size.width > size.height ? 'page-right' : 'page-single'));
        for (final level in [learning.Assistance.copy, learning.Assistance.recall]) {
          for (final (text, word) in [('ج', false), ('بيت', true)]) {
            show(p, 'arab', text, level, word: word);
            await tester.pump();
            final box = boxOf(tester, p);

            void check(String when) {
              final where = '$text ${level.name} $when';
              expect(tester.takeException(), isNull, reason: where);
              expect(boxOf(tester, p), box, reason: '$where: the box stays');
              final handlers = find.descendant(
                of: page,
                matching: find.byWidgetPredicate(
                  (w) => w is GestureDetector && (w.onTap != null || w.onTapDown != null || w.onPanStart != null),
                ),
              );
              final paper = find.descendant(of: find.byType(InkSurface), matching: find.byType(GestureDetector)).evaluate().toSet();
              for (final e in handlers.evaluate()) {
                // The box itself is for the pen.
                if (paper.contains(e)) continue;
                final r = tester.getRect(find.byWidget(e.widget));
                expect(r.bottom, lessThanOrEqualTo(box.top + 0.75 * box.height + 0.01), reason: '$where: ${e.widget} $r');
              }
              final texts = find.descendant(of: page, matching: find.byType(RichText));
              final lift = find.descendant(of: find.byKey(const Key('lift-hint')), matching: find.byType(RichText));
              for (final e in texts.evaluate()) {
                final said = (e.widget as RichText).text.toPlainText();
                // The page number is print, like the rules.
                if (lift.evaluate().contains(e) || said.contains('—')) continue;
                expect(tester.getRect(find.byWidget(e.widget)).top, lessThan(box.bottom), reason: '$where: "$said"');
              }
              // Every icon is a fingertip, and none lies on another.
              final icons = [
                for (final id in ['practice-check', 'practice-next', 'ink-reset', 'practice-hint'])
                  if (find.byKey(Key(id)).evaluate().isNotEmpty) tester.getRect(find.byKey(Key(id))),
              ];
              expect(icons, hasLength(when == 'checked' ? 2 : 3), reason: where);
              for (final (i, r) in icons.indexed) {
                expect(r.width, greaterThanOrEqualTo(43.99));
                expect(r.height, greaterThanOrEqualTo(43.99));
                expect(r.center.dx, left ? lessThan(box.left) : greaterThan(box.right), reason: where);
                for (final o in [...icons.skip(i + 1), for (final t in tags) tester.getRect(find.byKey(Key(t)))]) {
                  expect(r.overlaps(o), isFalse, reason: where);
                }
              }
            }

            check('fresh');
            p.hint.tap();
            await tester.pump(const Duration(milliseconds: 100));
            check('helped');
            await writeStroke(tester, [box.center, box.center + const Offset(20, 20)], start: Duration.zero);
            await p.submitAttempt();
            await tester.pump(const Duration(milliseconds: 300));
            expect(p.feedback, isNotNull);
            check('checked');
          }
        }
        await tester.pumpWidget(const SizedBox());
        p.s.dispose();
      });

      testWidgets('the four tags at $at', (tester) async {
        final before = await open(tester, size);
        final wide = tester.getRect(find.byKey(Key(size.width > size.height ? 'page-left' : 'page-single')));
        await tester.pumpWidget(const SizedBox());
        before.s.dispose();
        final p = await open(tester, size, left: left);
        await tester.pump();
        final landscape = size.width > size.height;
        final page = tester.getRect(find.byKey(Key(landscape ? 'page-left' : 'page-single')));
        final atLeft = left && landscape;
        Rect? above;
        for (final id in tags) {
          final r = tester.getRect(find.byKey(Key(id)));
          expect(r.width >= 44 && r.height >= 44, isTrue, reason: '$id $r');
          expect(r.top, greaterThan(page.top + page.height * 0.65), reason: 'the lower third');
          expect(r.left >= 0 && r.right <= size.width && r.bottom <= size.height, isTrue, reason: '$id $r');
          expect(r.center.dx, atLeft ? lessThan(page.left) : greaterThan(size.width * 0.8));
          if (above != null) expect(r.top, greaterThanOrEqualTo(above.bottom));
          above = r;
        }
        expect(page.width, atLeft ? lessThan(wide.width - 20) : wide.width);
        await tester.pumpWidget(const SizedBox());
        p.s.dispose();
      });
    }
  }

  testWidgets('the clearing follows the box in the same frame', (tester) async {
    final p = await open(tester, screens.first);
    Rect clearing() => tester
        .widgetList<CustomPaint>(find.descendant(of: find.byKey(const Key('page-right')), matching: find.byType(CustomPaint)))
        .map((c) => c.painter)
        .whereType<RulesPainter>()
        .single
        .clearings
        .single
        .rect;
    void matches() {
      final box = boxOf(tester, p);
      expect(clearing().height, closeTo(box.height * 1.2, 0.01));
      expect(clearing().width, closeTo(box.width + box.height * 0.2, 0.01));
    }

    matches();
    final before = clearing();
    p.setWritingSize(WritingSize.small);
    await tester.pump();
    matches();
    expect(clearing(), isNot(before));
    await tester.pumpWidget(const SizedBox());
    p.s.dispose();
  });

  testWidgets('the rules stop inside a clearing and are pale blue outside, and the red margin goes on', (tester) async {
    const spacing = 40.0;
    const key = Key('sheet');
    const cleared = Rect.fromLTWH(30, 50, 100, 100);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: key,
            child: Container(
              width: 240,
              height: 200,
              color: const Color(0xFFFFFFFF),
              foregroundDecoration: const BoxDecoration(),
              child: const CustomPaint(painter: RulesPainter(spacing: spacing, clearings: [RuleClearing(cleared)])),
            ),
          ),
        ),
      ),
    );
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    final (data, width) = (await tester.runAsync(() async {
      final image = await boundary.toImage();
      return ((await image.toByteData(format: ui.ImageByteFormat.rawRgba))!, image.width);
    }))!;
    // How much paper is left on the darkest pixel near y (255: no rule).
    int red(double x, double y) => [
      for (var d = -2; d <= 2; d++) data.getUint8(((y.toInt() + d) * width + x.toInt()) * 4),
    ].reduce((a, b) => a < b ? a : b);
    for (final y in [80.0, 120.0]) {
      for (final x in [35.0, 55.0, 80.0, 100.0, 125.0]) {
        expect(red(x, y), 255, reason: 'a rule at $x, $y');
      }
      expect(red(200, y), lessThan(250));
    }
    for (final x in [5.0, 80.0, 200.0]) {
      expect(red(x, 40), lessThan(250), reason: 'above the clearing');
    }
    expect(NotebookPalette.rule, const Color(0xFFBFD6F1));
  });

  test('the guide heights are current', () async {
    expect(File(guideHeightsPath).readAsStringSync(), await guideHeightsSource(), reason: 'flutter test tool/guides/measure_guides.dart');
  });

  testWidgets('the x-height line lies on the top of an "x"', (tester) async {
    final p = await open(tester, screens.first, targets: ['cyrl']);
    show(p, 'cyrl', 'х', learning.Assistance.copy);
    await tester.pump();
    final slot = tester.widget<PracticeSlotView>(find.byType(PracticeSlotView));
    final surface = tester.widget<InkSurface>(find.byType(InkSurface));
    final unit = p.inkFor(PracticeSlot.target).frame!.unit;
    final (top, _) = (await tester.runAsync(() => inkOf('х', surface.glyphStyle!.fontFamily!)))!;
    expect((surface.guideHeights!.x! - top).abs() * unit, lessThan(1), reason: slot.text);
    await tester.pumpWidget(const SizedBox());
    p.s.dispose();
  });
}
