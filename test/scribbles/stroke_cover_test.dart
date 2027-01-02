// For how many scribbles the stroke order of the answer can be shown, and that
// it lies on the letters (r4-ink D4).
import 'dart:ui' as ui;

import 'package:escriba/app/demo_loader.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart' show StrokeDemoView;
import 'package:escriba/grading/handwriting_grader.dart' show RefGlyphLoader;
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../grading/ref_loader_test.dart' show SpaFallbackBundle;
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_helpers.dart';

const tracks = {'en': 'latn-en', 'es': 'latn-es', 'fr': 'latn-fr', 'ar': 'arab', 'ja': 'jpan', 'he': 'hebr', 'ko': 'hang'};

/// The least share shown: letters, words, several words, whole sentences.
/// Arabic stops where the sources do not settle how a joined letter is
/// written (`tool/refs/arabic/templates.json`, "hold"): with up to three
/// missing words in a sentence more of them have such a letter inside (م ع ح).
/// Japanese lacks only the Latin N of a magnet.
const least = {'ar': [0.85, 0.55, 0.35, 0.0], 'ja': [1.0, 1.0, 0.99, 1.0]};

void main() {
  final loader = RefGlyphLoader(bundle: SpaFallbackBundle());
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  Future<AppServices> services(String track) =>
      testServices(grader: FakeGrader(), refFinder: loader.find, profile: calibratedProfile(targets: [track]));

  Future<(StrokeDemoView?, bool judged)> demoOf(AppServices s, String track, String text) async {
    StrokeDemoView? demo;
    var judges = false;
    await loadDemo(
      s,
      learning.Card(itemId: text, script: track, assistance: learning.Assistance.recall, isNew: false, isReview: false),
      text: text,
      isCurrent: () => true,
      show: (d, {judged}) => (demo, judges) = (d, judges || judged != null),
    );
    return (demo, judges);
  }

  for (final lang in scribbleLangs) {
    test('$lang: how many scribbles can show their strokes', () async {
      final track = tracks[lang]!, s = await services(track);
      final asked = <ScribbleTask, int>{}, shown = <ScribbleTask, int>{};
      final none = <String>{};
      for (final x in withSteps(loadShippedSentences(lang), const ['en'])) {
        asked.update(x.task, (n) => n + 1, ifAbsent: () => 1);
        final text = ScribbleController.joined(x);
        final (demo, judges) = await demoOf(s, track, text);
        expect(judges, isFalse, reason: 'shown, never judged');
        if (demo == null) {
          none.add(text.replaceAll('\u200D', '_'));
          continue;
        }
        expect(demo.glyph, text);
        shown.update(x.task, (n) => n + 1, ifAbsent: () => 1);
      }
      // ignore: avoid_print
      print('$lang: ${[for (final t in asked.keys) '${t.name} ${shown[t] ?? 0}/${asked[t]}'].join(', ')}; without: ${none.length} ${none.take(30).join(' | ')}');
      for (final MapEntry(key: t, value: n) in asked.entries) {
        expect((shown[t] ?? 0) / n, greaterThanOrEqualTo(least[lang]?[t.index] ?? 0.97), reason: '$lang ${t.name}');
      }
    });
  }

  for (final (track, text) in const [
    ('arab', '\u200Dب\u200D'),
    ('arab', '\u200Dي'),
    ('arab', 'ك\u200D'),
    ('arab', 'كتاب كبير'),
    ('arab', 'في بيت'),
    ('jpan', '猫が'),
  ]) {
    test('the strokes of ${text.replaceAll('\u200D', '_')} lie on the letters', () async {
      final s = await services(track);
      final demo = (await demoOf(s, track, text)).$1!;
      const em = 100.0, size = Size(600, 260);
      final style = TextStyle(
        fontFamily: ScriptInfo.of(track).demoFont ?? s.modelStyle(track).fontFamily,
        fontSize: em,
        height: 1,
        color: const Color(0xFF000000),
      );
      final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: track == 'arab' ? TextDirection.rtl : TextDirection.ltr)
        ..layout();
      final box = Rect.fromLTWH(size.width / 2 - em / 2, 60, em, em);
      Future<ui.Image> draw() {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
        tp.paint(canvas, Offset(box.center.dx - tp.width / 2, box.top + 0.88 * em - tp.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
        return recorder.endRecording().toImage(size.width.round(), size.height.round());
      }

      final ink = (await (await draw()).toByteData())!;
      bool near(Offset p) {
        for (var dy = -3; dy <= 3; dy++) {
          for (var dx = -3; dx <= 3; dx++) {
            final x = p.dx.round() + dx, y = p.dy.round() + dy;
            if (ink.getUint8(4 * (y * size.width.round() + x)) < 128) return true;
          }
        }
        return false;
      }

      final points = [for (final st in demo.strokes) for (final p in st) box.topLeft + p * em];
      expect(points.where(near).length / points.length, greaterThan(0.9));
      tp.dispose();
    });
  }
}
