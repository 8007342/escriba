// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders the stroke-order demos as strips of frames, and on the page:
//   flutter test tool/ux_shots/stroke_demo_shots_test.dart --update-goldens
// Writes docs/ux/stroke-demo-*.png.
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/app.dart';
import 'package:escriba/app/demo_loader.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/handwriting_grader.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/stroke_demo.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/grading/ref_loader_test.dart' show SpaFallbackBundle;
import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;
import '../../test/scribbles/scribble_app.dart';

void main() {
  final loader = RefGlyphLoader(bundle: SpaFallbackBundle());
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  Future<AppServices> open(String track) =>
      testServices(profile: calibratedProfile(targets: [track]), refFinder: loader.find);

  (learning.Card, WordEntry?) card(AppServices s, String track, String text) {
    final letters = learningItemsFor(s.catalog, track);
    final word = wordEntriesFor(s.catalog, track, letters).where((w) => w.text == text).firstOrNull;
    return (
      learning.Card(
        itemId: word?.item.id ?? letters.firstWhere((l) => s.catalog.item(l.id)!.glyph == text).id,
        script: track,
        assistance: learning.Assistance.trace,
        isNew: true,
        isReview: false,
        isWord: word != null,
      ),
      word,
    );
  }

  testWidgets('strips', (tester) async {
    tester.view.physicalSize = const Size(1500, 1120);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (name, texts) in [
      ('words', [('hans', '中国'), ('hant', '學生'), ('hant', '國'), ('hant', '我'), ('jpan', 'きょう')]),
      ('hebrew', [('hebr', 'א'), ('hebr', 'ב'), ('hebr', 'ו'), ('hebr', 'מ'), ('hebr', 'ק'), ('hebr', 'ש')]),
      ('letters-apart', [('latn-fr', 'cœur'), ('latn-es', 'hablar'), ('cyrl', 'молоко'), ('grek', 'γράφω'), ('hebr', 'שמש'), ('hang', '사람')]),
      ('letters-joined', [('arab', 'مكتبة'), ('arab', 'دائرة'), ('deva', 'नदी'), ('deva', 'अनार'), ('deva', 'दुकान')]),
    ]) {
      final rows = <(String, StrokeDemoView)>[];
      await tester.runAsync(() async {
        for (final (track, text) in texts) {
          final s = await open(track);
          final (c, word) = card(s, track, text);
          StrokeDemoView? demo;
          await loadDemo(s, c, word: word, item: word == null ? s.catalog.item(c.itemId) : null, isCurrent: () => true, show: (d, {judged}) => demo = d);
          rows.add((ScriptInfo.of(track).demoFont ?? ScriptInfo.of(track).styles.first.fontFamily, demo!));
        }
      });
      await tester.pumpWidget(CustomPaint(painter: _Strips(rows), size: Size.infinite));
      await expectLater(find.byType(CustomPaint), matchesGoldenFile('../../docs/ux/stroke-demo-$name.png'));
    }
  });

  for (final (name, size, track, text) in [
    ('tablet-landscape', const Size(1180, 820), 'hant', '學生'),
    ('tablet-portrait', const Size(820, 1180), 'jpan', 'きょう'),
    ('phone-portrait', const Size(390, 844), 'hans', '中国'),
    ('tablet-landscape-spanish', const Size(1180, 820), 'latn-es', 'hablar'),
    ('tablet-portrait-arabic', const Size(820, 1180), 'arab', 'مكتبة'),
    ('tablet-landscape-larger-text', const Size(1180, 820), 'hant', '學生'),
    ('tablet-portrait-larger-text', const Size(820, 1180), 'latn-es', 'hablar'),
    ('phone-portrait-hindi', const Size(390, 844), 'deva', 'बुनना'),
    ('phone-portrait-korean', const Size(390, 844), 'hang', '사람'),
    ('phone-portrait-hebrew', const Size(390, 844), 'hebr', 'ש'),
  ]) {
    testWidgets(name, (tester) async {
      if (name.endsWith('larger-text')) {
        tester.platformDispatcher
          ..textScaleFactorTestValue = 1.35
          ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(boldText: true);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      }
      final s = await tester.runAsync(() => open(track)) as AppServices;
      final p = (await pumpReal(tester, size, s)).practice as PracticeController;
      p.present(card(s, track, text).$1);
      for (var i = 0; i < 50 && p.demo == null; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 10));
      }
      while (find.byType(StrokeOrderDemo).evaluate().isEmpty) {
        await tester.tap(find.byKey(const Key('practice-hint')));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 100));
      final demo = tester.state<StrokeOrderDemoState>(find.byType(StrokeOrderDemo));
      for (var i = 0; i < 400 && demo.progress < 0.8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await expectLater(find.byType(EscribaApp), matchesGoldenFile('../../docs/ux/stroke-demo-$name.png'));
      s.dispose();
      await tester.pump(const Duration(seconds: 1));
    });
  }

  for (final (name, size, id, track) in [
    ('scribble-tablet-landscape', const Size(1180, 820), 'es.home.5', 'latn-es'),
    ('scribble-tablet-portrait', const Size(820, 1180), 'ar.people_family.1', 'arab'),
    ('scribble-phone-portrait', const Size(390, 844), 'fr.people_family.1', 'latn-fr'),
  ]) {
    testWidgets(name, (tester) async {
      ScribbleController.source = FileScribbles(only: sentenceOf(id));
      addTearDown(() => ScribbleController.source = const ScribbleSource());
      final s = await tester.runAsync(() => open(track)) as AppServices;
      final c = scribblesOf(await pumpReal(tester, size, s));
      await tester.pump(const Duration(milliseconds: 50));
      await toScribble(tester);
      for (var i = 0; i < 600 && !c.hint.strokes; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      final demo = tester.state<StrokeOrderDemoState>(find.byType(StrokeOrderDemo));
      for (var i = 0; i < 400 && demo.progress < 0.7; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await expectLater(find.byType(EscribaApp), matchesGoldenFile('../../docs/ux/stroke-demo-$name.png'));
      await closeApp(tester, s);
    });
  }
}

/// A row for each text: the model letter in grey, and the demo over it at six
/// moments, in the em square of the page.
class _Strips extends CustomPainter {
  const _Strips(this.rows);

  final List<(String, StrokeDemoView)> rows;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFFFFEFB), BlendMode.src);
    const frames = 6, gap = 14.0;
    var top = 2 * gap;
    for (final (font, demo) in rows) {
      final n = demo.glyph.runes.length;
      final width = size.width / frames;
      final em = math.min((width - gap) / n, 150.0);
      for (var k = 0; k < frames; k++) {
        final box = Rect.fromCenter(center: Offset((k + 0.5) * width, top + em / 2), width: em, height: em);
        final cell = Rect.fromCenter(center: box.center, width: em * n, height: em);
        canvas.drawRect(cell, Paint()..color = const Color(0x2260A0D0)..style = PaintingStyle.stroke);
        final tp = TextPainter(
          text: TextSpan(text: demo.glyph, style: TextStyle(fontFamily: font, fontSize: em, color: const Color(0x33000000))),
          textDirection: font == ScriptFontFamilies.notoSansHebrew || font == ScriptFontFamilies.amiri ? TextDirection.rtl : TextDirection.ltr,
        )..layout();
        // The baseline is 0.88 em below the top of the em square.
        tp.paint(canvas, Offset(box.center.dx - tp.width / 2, box.top + 0.88 * em - tp.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
        tp.dispose();
        canvas.save();
        canvas.translate(cell.left, cell.top);
        StrokeDemoPainter(demo, box.shift(-cell.topLeft), (k + 1) / frames).paint(canvas, cell.size);
        canvas.restore();
      }
      top += em + 2 * gap;
    }
  }

  @override
  bool shouldRepaint(_Strips old) => old.rows != rows;
}
