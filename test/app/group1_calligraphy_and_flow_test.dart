import 'dart:io';

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/ink/render/pen.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/ink/model.dart' show LessonFrame;
import 'package:escriba/ink/render/brushes.dart';
import 'package:escriba/ink/writing_canvas.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/practice_page.dart' show refEmBox;
import 'package:escriba/notebook/pages/stroke_demo.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'app_helpers.dart';

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = File(key).readAsBytesSync();
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    installScriptFonts();
    await testCatalog();
  });

  testWidgets('1.1 script-authentic brushes are wired into WritingCanvas', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: const ['arab', 'hans', 'cyrl', 'deva']));
    final vms = await pumpReal(tester, const Size(1280, 720), s);
    final pc = vms.practice as PracticeController;

    Future<Brush> brushForScript(String scriptId) async {
      final it = s.itemsFor(scriptId).first;
      pc.present(
        learning.Card(
          itemId: it.id,
          script: scriptId,
          assistance: learning.Assistance.copy,
          isNew: false,
          isReview: false,
        ),
      );
      await tester.pump();
      final slotKey = Key(scriptId == 'arab' ? 'slot-target-rtl' : 'slot-target');
      final canvas = tester.widget<WritingCanvas>(
        find.descendant(of: find.byKey(slotKey), matching: find.byType(WritingCanvas)),
      );
      return canvas.brush;
    }

    // The reed everywhere, held as each script wants it.
    for (final script in ['arab', 'hans', 'cyrl', 'deva']) {
      final brush = await brushForScript(script);
      expect(brush, isA<BroadNibBrush>(), reason: script);
      expect((brush as BroadNibBrush).nibAngle, ScriptInfo.of(script).styles.first.nibAngle);
    }
    pc.setPen(const PenSettings(tip: PenTip.brush, color: InkColor.sepia));
    await tester.pump();
    final brush = await brushForScript('cyrl');
    expect(brush, isA<PointedBrush>());
    expect(brush.color, InkColor.sepia.color);
  });

  test('1.2 em-box alignment, Hangul cellSpace, and proportional demo duration', () {
    const frame = LessonFrame(left: 10, top: 20, width: 100, height: 100, baselineY: 20 + 10 + 80 * 0.88, unit: 80);
    final em = refEmBox(frame);
    expect(em.width, closeTo(80, 1e-6));
    expect(em.height, closeTo(80, 1e-6));
    expect(em.left, closeTo(20, 1e-6));
    expect(em.top, closeTo(30, 1e-6));

    // Hangul cellSpace spans full cell without double-shrinking to 0.64.
    const gf = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 20 + 160 * 0.88, unit: 160);
    final median = [
      [const P2(0.1, 0.1), const P2(0.9, 0.9)],
    ];
    final emMask = ReferenceMask.fromStrokes('一', median, gf, cellSpace: false);
    final cellMask = ReferenceMask.fromStrokes('가', median, gf, cellSpace: true);
    expect(cellMask.skeletonBounds!.width, greaterThan(emMask.skeletonBounds!.width * 1.15));

    // Proportional duration: a tiny dot takes less time than a long multi-bend stroke.
    final dot = demoDurationFor([
      [const Offset(0.5, 0.5), const Offset(0.52, 0.52)],
    ], const Duration(milliseconds: 650));
    final long = demoDurationFor([
      [const Offset(0.1, 0.1), const Offset(0.9, 0.1), const Offset(0.9, 0.9), const Offset(0.1, 0.9)],
    ], const Duration(milliseconds: 650));
    expect(long, greaterThan(dot));
  });

  test('1.3 RefGlyphLoader keys multi-codepoint yoon without colliding with base kana', () async {
    expect(RefGlyphLoader.assetPath('kana', 'き'), 'assets/refs/kana/304d.json');
    expect(RefGlyphLoader.assetPath('kana', 'きゃ'), 'assets/refs/kana/304d_3083.json');

    final loader = RefGlyphLoader(bundle: _DiskBundle());
    final ki = await loader.load('kana', 'き');
    final kya = await loader.load('kana', 'きゃ');
    expect(ki, isNotNull);
    expect(kya, isNotNull);
    expect(kya!.glyph, 'きゃ');
    expect(kya.strokes.length, greaterThan(ki!.strokes.length));
  });

  test('1.4 per-style PreferenceModel isolation and cursive slant tolerance', () async {
    final s = await testServices(profile: calibratedProfile(targets: const ['arab', 'cyrl']));
    final arabProfile = StyleProfile.forStyle('arab-naskh', 'arab');
    final cyrlHand = StyleProfile.forStyle('cyrl-cursive', 'cyrl');
    final cyrlPrint = StyleProfile.forStyle('cyrl-print', 'cyrl');

    expect(cyrlHand.slantSigma, greaterThan(cyrlPrint.slantSigma * 2));

    const a = Assessment(
      legible: true,
      scores: Stage0Scores(shape: 0.9, proportion: 0.9, position: 0.9, coverage: 0.9, extraInk: 0.05, iou: 0.8),
      feedbackKeys: [],
      quality: QualityResult(
        features: {},
        scores: {
          'size': 0.9,
          'aspect': 0.9,
          'baseline': 0.9,
          'slant': 0.9,
          'fluency': 0.9,
          'smoothness': 0.9,
          'width': 0.9,
        },
        beauty: 0.85,
        feedbackKeys: [],
      ),
    );
    await s.rateAttempt(1, a, true, styleId: 'arab-naskh', profile: arabProfile);
    expect(s.ratingsByStyle['arab-naskh'], hasLength(1));
    expect(s.ratingsByStyle['cyrl-cursive'], isNull);
    expect(s.preferenceModels.containsKey('arab-naskh'), isTrue);
    expect(s.preferenceModels.containsKey('cyrl-cursive'), isFalse);
  });

  testWidgets('1.5 Cover-Write-Compare hides model on pen-down and reveals on commit', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: const ['cyrl']));
    final vms = await pumpReal(tester, const Size(1280, 720), s);
    final pc = vms.practice as PracticeController;

    final it = s.itemsFor('cyrl').first;
    pc.present(
      learning.Card(
        itemId: it.id,
        script: 'cyrl',
        assistance: learning.Assistance.coverWriteCompare,
        isNew: false,
        isReview: false,
      ),
    );
    await tester.pump();

    // Initially visible before pen touches down.
    expect(pc.cwcCovered, isFalse);
    expect(find.byKey(const Key('recall-mark')), findsNothing);

    // Touch pen down in target slot → model hides immediately.
    final slotRect = tester.getRect(find.byKey(const Key('slot-target')));
    await writeStroke(
      tester,
      [slotRect.center + const Offset(-20, -20), slotRect.center + const Offset(20, 20)],
      start: const Duration(milliseconds: 100),
    );
    await tester.pump();

    expect(pc.cwcCovered, isTrue);
    expect(find.byKey(const Key('recall-mark')), findsOneWidget);

    // Submit → model reveals again alongside feedback.
    await pc.submitAttempt();
    await tester.pump();
    expect(find.byKey(const Key('recall-mark')), findsNothing);
  });
}
