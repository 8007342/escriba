import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/app.dart';
import 'package:escriba/app/platform/pwa_install.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/audio/audio.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/storage/storage.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

Catalog? _catalog;

/// The bundled catalog, read from disk (call from setUpAll).
Future<Catalog> testCatalog() async => _catalog ??= await Catalog.load((f) => File('assets/content/$f').readAsString());

/// Reference strokes read from disk for [glyphs] (call from setUpAll).
Map<String, RefGlyph> loadRefs(List<String> glyphs, {String set = 'han'}) => {
  for (final g in glyphs)
    g: RefGlyph.fromJson(
      jsonDecode(File('assets/refs/$set/${g.runes.map((r) => r.toRadixString(16).padLeft(4, '0')).join('_')}.json').readAsStringSync())
          as Map<String, dynamic>,
    ),
};

/// Ink as large as its model and in its place, but leaning by [lean].
AssessmentDetail leaning(List<GradingStroke> strokes, [double lean = 0.6]) {
  final box = Bounds.of([for (final s in strokes) for (final p in s.points) P2(p.x, p.y)])!;
  return AssessmentDetail(home: box, footY: box.maxY, lean: lean);
}

/// A grader stub: every attempt is legible unless [legible] is false.
///
/// Completion estimates use the real (pure) stroke matcher when reference
/// strokes exist, else [completeness].
class FakeGrader {
  FakeGrader({
    this.legible = true,
    this.feedbackKeys = const [],
    this.beauty,
    this.completeness = Completeness.plausible,
    this.highlight,
    this.even,
    this.judge,
    this.detail,
  });

  /// Whether what is not [legible] can be read, when that is asked.
  bool canBeRead = false;

  /// Who gave the verdict ([Assessment.eye]: only the eye can compare it).
  String? judge;

  /// Every quality of legible attempts, and their mean (null: a plain hand).
  double? even;

  /// These are read when they are asked for, though nothing else is.
  Set<String> reads = const {};

  /// Letters in the wrong case when the key is asked for.
  Map<String, List<int>> otherCase = const {};

  /// Builds the error highlight from the graded strokes (null: none).
  InkHighlight Function(List<GradingStroke> strokes)? highlight;

  /// Builds what was seen beside the verdict (null: nothing).
  AssessmentDetail Function(List<GradingStroke> strokes)? detail;

  bool legible;
  List<String> feedbackKeys;

  /// Final beauty score of legible attempts (null: none).
  double? beauty;
  Completeness completeness;
  int calls = 0;
  int estimates = 0;
  String? lastGlyph;

  Future<CompletionEstimate> estimate({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    String? styleKey,
    String? script,
    RefGlyph? reference,
  }) async {
    estimates++;
    if (reference != null) return CompletionEstimator.fromStrokes(strokes, frame, reference);
    return CompletionEstimate(completeness);
  }

  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    List<String> competitors = const [],
    String? styleKey,
    StyleProfile? profile,
    RefGlyph? reference,
    bool forReading = false,
  }) async {
    calls++;
    lastGlyph = glyph;
    final legible = this.legible || reads.contains(glyph);
    const s = Stage0Scores(shape: .9, proportion: .9, position: .9, coverage: .9, extraInk: 0, iou: .8, match: .9);
    return Assessment(
      legible: legible,
      readable: legible || forReading && canBeRead,
      judge: judge,
      scores: legible ? s : const Stage0Scores(shape: 0, proportion: 0, position: 0, coverage: 0, extraInk: 0),
      feedbackKeys: feedbackKeys,
      quality: legible
          ? even == null
                ? const QualityResult(features: {}, scores: {'size': .8, 'slant': .6}, beauty: .7, feedbackKeys: [])
                : QualityResult(
                    features: const {},
                    scores: {for (final k in QualityFeature.all.take(6)) k: even!},
                    beauty: even!,
                    feedbackKeys: const [],
                  )
          : null,
      beauty: legible ? beauty : null,
      otherCase: otherCase[glyph] ?? const [],
      highlight: highlight?.call(strokes) ?? InkHighlight.none,
      detail: detail?.call(strokes) ?? AssessmentDetail.none,
    );
  }
}

const testBaseline = Baseline(lettersPerMinute: 40, secondsPerStroke: 0.5);

/// Services over the bundled catalog and a fresh [MemoryRepository]
/// ([refFinder]: a real reference loader instead of the [refs] map).
///
/// [placed]: the profile's targets already have a "never written it"
/// proficiency record, so Practice starts with letter cards instead of the
/// "where do you start?" page.
Future<AppServices> testServices({
  FakeGrader? grader,
  Map<String, RefGlyph> refs = const {},
  Profile? profile,
  Repository? repo,
  bool persistent = true,
  RefFinder? refFinder,
  SpeechService? speech,
  PwaInstallBridge? pwaInstall,
  bool placed = true,
  String? deviceLanguage,
  bool sharing = false,
  DateTime Function()? clock,
}) async {
  installScriptFonts();
  AppServices.handFontsByThemselves = false;
  final r = repo ?? MemoryRepository();
  await r.open();
  if (profile != null) await r.saveProfile(profile);
  if (placed && repo == null) {
    await r.putPref(PrefKeys.proficiency, {
      for (final t in (profile ?? Profile.defaults()).targetScripts)
        // Asked before, and starting at the first letter.
        t: learning.ScriptProficiency.fromReport(t, learning.SelfReport.never).copyWith(placedAt: DateTime.utc(2026), placedLevel: -1).toJson(),
    });
  }
  final g = grader ?? FakeGrader();
  return AppServices.open(
    catalog: await testCatalog(),
    repo: r,
    persistent: persistent,
    grade: g.grade,
    gradeWord: ({required strokes, required frame, required word, required style, styleKey, script, track, forReading = false}) =>
        g.grade(strokes: strokes, frame: frame, glyph: word, style: style, styleKey: styleKey, forReading: forReading),
    estimate: g.estimate,
    estimateWord: ({required strokes, required frame, required word, required style, styleKey, script, track}) =>
        g.estimate(strokes: strokes, frame: frame, glyph: word, style: style, styleKey: styleKey, script: script),
    refs: refFinder ?? (glyph, sets) async => refs[glyph],
    speech: speech,
    pwaInstall: pwaInstall,
    deviceLanguage: deviceLanguage,
    sharing: sharing,
    clock: clock,
  );
}

/// A calibrated default profile.
Profile calibratedProfile({List<String>? targets}) =>
    Profile.defaults().copyWith(baseline: testBaseline, targetScripts: targets);

/// Pumps the app with real view models at [size].
Future<NotebookViewModels> pumpReal(WidgetTester tester, Size size, AppServices s) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final vms = realViewModels(s);
  await tester.pumpWidget(EscribaApp(viewModels: vms));
  await tester.pump(const Duration(milliseconds: 100));
  return vms;
}

/// Writes a stroke through [points] with event timestamps [ms] apart.
Future<void> writeStroke(
  WidgetTester tester,
  List<Offset> points, {
  required Duration start,
  int ms = 40,
  PointerDeviceKind kind = PointerDeviceKind.touch,
}) async {
  final g = await tester.createGesture(kind: kind);
  var t = start;
  await g.down(points.first, timeStamp: t);
  for (final p in points.skip(1)) {
    t += Duration(milliseconds: ms);
    await g.moveTo(p, timeStamp: t);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g.up(timeStamp: t);
  await tester.pump(const Duration(milliseconds: 50));
}

/// A short diagonal stroke over the lesson box of the slot with [key]
/// (placed relative to the lesson frame the surface publishes, so it lands
/// the same way whatever the writing size).
List<Offset> strokeIn(WidgetTester tester, Key key) {
  final ltr = !(key.toString().contains('rtl'));
  final surface = find.descendant(of: find.byKey(key), matching: find.byType(InkSurface));
  final frame = surface.evaluate().isEmpty ? null : tester.widget<InkSurface>(surface.first).controller.frame;
  if (frame == null) {
    final r = tester.getRect(find.byKey(key));
    final h = r.height;
    final c = r.centerLeft + Offset(h * 0.9, 0);
    final x0 = ltr ? c.dx : r.right - h * 0.9;
    return [for (var i = 0; i < 6; i++) Offset(x0 - h * .2 + i * h * .08, c.dy - h * .2 + i * h * .08)];
  }
  final rect = tester.getRect(surface.first);
  final o = rect.topLeft;
  // h: the height of a slot whose page-filling box is this frame (box = 0.9 h).
  final h = frame.height / 0.9;
  final x0 = ltr ? o.dx + frame.left + 0.8 * h : o.dx + frame.right - 0.8 * h;
  final y0 = o.dy + frame.centerY;
  // Kept on the surface (a right-to-left box can start at its left edge).
  final shift = math.max(0.0, rect.left + 1 - (x0 - h * .2)) - math.max(0.0, (x0 + h * .2) - (rect.right - 1));
  return [for (var i = 0; i < 6; i++) Offset(x0 + shift - h * .2 + i * h * .08, y0 - h * .2 + i * h * .08)];
}

/// Waits, frame by frame, until the box shows [step] by itself.
Future<void> pumpToHint(WidgetTester tester, PracticeViewModel p, learning.HintStep step) async {
  for (var i = 0; i < 500 && p.hint.step != step; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(p.hint.step, step);
}

learning.ItemState stateFor(AppServices s, String key) => s.states[key] ?? learning.ItemState(key: key);
