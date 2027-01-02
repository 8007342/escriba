/// Dots and small marks as people write them (`r4-marks`): a trace of the
/// guide always passes, in the automatic check and in the check by hand; other
/// dots stay wrong.
library;

import 'package:escriba/app/rivals.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart' show benchServices;
import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'mark_hands.dart';
import 'trace_hands.dart';
import 'variant_harness.dart' show loadRef;
import 'word_harness.dart';

late AppServices _s;
final _benches = <String, WordBench>{};

/// Both paths: the verdict of the check, and whether the page would commit
/// [ink] by itself.
Future<(Assessment, CompletionEstimate)> _ask(String track, String text, List<GradingStroke> ink) async {
  final b = _benches[track]!, f = b.frameOf(text), id = b.info.styles.first.id, key = b.info.gradingKey;
  final style = b.style.copyWith(fontSize: f.unit);
  final item = b.catalog.itemsForScript(track).where((i) => i.glyph == text).firstOrNull;
  if (item != null) {
    final alike = confusablesOf(b.catalog, item, null);
    return (
      await _s.grade(strokes: ink, frame: f, glyph: text, style: style, confusables: alike, competitors: competitorsOf(b.catalog, track, item), styleKey: id, profile: StyleProfile.forStyle(id, key)),
      await _s.estimate(strokes: ink, frame: f, glyph: text, style: style, confusables: alike, styleKey: id, script: key),
    );
  }
  return (
    await _s.gradeWord(strokes: ink, frame: f, word: text, style: style, styleKey: id, script: key, track: track),
    await _s.estimateWord(strokes: ink, frame: f, word: text, style: style, styleKey: id, script: key, track: track),
  );
}

void main() {
  void real(String name, Future<void> Function() body) => testWidgets(name, (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog();
      for (final t in const ['arab', 'hebr', 'cyrl', 'latn', 'grek', 'deva']) {
        _benches[t] = WordBench(catalog, t);
      }
      _s = await benchServices(catalog);
      await body();
      _s.dispose();
    });
  }, timeout: const Timeout(Duration(minutes: 15)));

  for (final track in const ['arab', 'hebr', 'cyrl', 'latn', 'grek', 'deva']) {
    real('$track: a trace of the guide passes in both paths, every letter and word', () async {
      final b = _benches[track]!, refused = <String>[], held = <String>[];
      var n = 0;
      for (final text in {for (final i in b.catalog.itemsForScript(track)) i.glyph, ...b.words}) {
        // The font does not say where such a letter's strokes are.
        if (loadRef(text, ScriptInfo.refSetsForGrading(track)) != null) continue;
        final ink = (await Guide.of(text, b.style)).trace(b.frameOf(text), n++);
        if (ink.isEmpty) continue;
        final (a, e) = await _ask(track, text, ink);
        if (!a.legible) refused.add('$text ${a.feedbackKeys} ${a.scores.match.toStringAsFixed(2)}');
        if (e.completeness == Completeness.incomplete) held.add('$text ${e.missing}');
      }
      expect(n, greaterThan(20));
      expect(refused, isEmpty, reason: 'refused');
      expect(held, isEmpty, reason: 'held as unfinished');
    });
  }

  real('letters stacked by the font pass as the guide has them and side by side', () async {
    final b = _benches['arab']!;
    for (final w in const ['ريح', 'المريخ', 'بحر', 'نجمة', 'في', 'متحف', 'مانجو', 'بح', 'تح', 'نح', 'يج', 'يخ', 'تج']) {
      for (final form in [w, flatForm(w)]) {
        final (a, e) = await _ask('arab', w, (await Guide.of(form, b.style)).trace(b.frameOf(w), 1));
        expect(a.legible, isTrue, reason: '$w as $form ${a.feedbackKeys}');
        expect(e.completeness, Completeness.complete, reason: '$w as $form ${e.missing}');
      }
    }
    // One dot in the belly is another word.
    final g = await Guide.of('ريح', b.style);
    final (one, _) = await _ask('arab', 'ريح', Guide.withDots(g, [(g.dots.first + g.dots.last) * 0.5]).trace(b.frameOf('ريح'), 1));
    expect(one.legible, isFalse);
  });

  real('two and three dots pass however they are written', () async {
    for (final t in const ['ة', 'ت', 'ث', 'ي', 'ق', 'ش', 'بيت', 'بنت', 'قوة', 'سيارة', 'مدينة']) {
      final ink = ArabicInk.of(t);
      if (ink == null) continue;
      for (final hand in DotHand.values) {
        // The long dashes of ق and ة run into each other there.
        if (t == 'قوة' && hand == DotHand.longDash) continue;
        final (a, e) = await _ask('arab', t, ink.write(_benches['arab']!.frameOf(t), 0, hand));
        expect(a.legible, isTrue, reason: '$t ${hand.name} ${a.feedbackKeys} ${a.scores.match}');
        expect(e.completeness, isNot(Completeness.incomplete), reason: '$t ${hand.name} ${e.missing}');
      }
    }
  });

  real('other dots are another letter', () async {
    for (final (asked, written) in const [('ة', 'ه'), ('ت', 'ب'), ('ت', 'ن'), ('ج', 'ح'), ('ح', 'ج'), ('ج', 'خ'), ('خ', 'ج'), ('ث', 'ب'), ('ز', 'ر'), ('ق', 'ف'), ('ي', 'ى')]) {
      for (final hand in const [DotHand.tap, DotHand.ticks, DotHand.blobs, DotHand.large, DotHand.dash, DotHand.drifted]) {
        final (a, _) = await _ask('arab', asked, ArabicInk.of(written)!.write(_benches['arab']!.frameOf(asked), 0, hand));
        expect(a.legible, isFalse, reason: '$written for $asked, ${hand.name}');
      }
    }
  });

  real('a mark off its place passes and is measured; on the other side it is wrong', () async {
    for (final (track, text) in const [('arab', 'ب'), ('arab', 'ن'), ('arab', 'ة'), ('cyrl', 'ё'), ('latn', 'ü'), ('hebr', 'אֵ')]) {
      final b = _benches[track]!, f = b.frameOf(text), g = await Guide.of(text, b.style);
      for (final dy in const [-0.15, 0.0, 0.15]) {
        final (a, _) = await _ask(track, text, Guide.withDots(g, [for (final d in g.dots) d + P2(0, dy)]).trace(f, 0));
        expect(a.legible, isTrue, reason: '$text $dy ${a.scores.match}');
        expect(a.detail.marks.single.off.y, closeTo(dy, 0.1), reason: text);
      }
    }
    final b = _benches['arab']!, g = await Guide.of('ب', b.style);
    final (a, _) = await _ask('arab', 'ب', Guide.withDots(g, [for (final d in g.dots) P2(d.x, -0.5)]).trace(b.frameOf('ب'), 0));
    expect(a.legible, isFalse);
    expect(a.detail.marks.single.off.y, lessThan(-0.4));
    const w = 'ريح';
    final (word, _) = await _ask('arab', w, (await Guide.of(w, b.style)).trace(b.frameOf(w), 0));
    expect(word.detail.marks, hasLength(1));
  });
}
