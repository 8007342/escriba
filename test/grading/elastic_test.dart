import 'dart:convert';

import 'package:escriba/grading/grading.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/uji/uji.dart';
import '../helpers.dart';
import 'real_ink.dart';
import 'variant_harness.dart';

/// Counts what is loaded, and can lose the letters.
class _Bundle extends CachingAssetBundle {
  _Bundle({this.broken = false});
  bool broken;
  final loaded = <String>[];

  @override
  Future<ByteData> load(String key) {
    loaded.add(key);
    return broken ? Future.error(FlutterError('no $key')) : rootBundle.load(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final judge = realJudge();
  final ink = heldOut();
  final plain = 'abcdefghijklmnopqrstuvwxyz'.split('');
  UjiSample a() => ink.firstWhere((s) => s.char == 'a' && judge.judge(s.strokes, 'a')!.right);

  List<List<P2>> map(List<List<P2>> strokes, P2 Function(P2) f) => [for (final s in strokes) s.map(f).toList()];

  group('distance', () {
    test('neither size nor place counts', () {
      final s = a().strokes;
      final one = prepareElastic(s)!, two = prepareElastic(map(s, (p) => P2(p.x * 7 + 90, p.y * 7 - 40)))!;
      expect(elasticDistance(one, two), lessThan(1e-6));
    });

    test('no ink, or a dot, is nothing to compare', () {
      expect(prepareElastic(const []), isNull);
      expect(prepareElastic(const [[P2(3, 3)]]), isNull);
    });
  });

  group('verdict', () {
    test('a letter in a mirror is wrong', () {
      for (final l in ['a', 'c', 'e', 'k', 'r']) {
        final s = ink.firstWhere((s) => s.char == l && judge.judge(s.strokes, l)!.right);
        expect(judge.judge(map(s.strokes, (p) => P2(-p.x, p.y)), l)!.right, isFalse, reason: l);
      }
    });

    test('every letter has 80 inks and the demo; the file reads back', () {
      for (final l in plain) {
        expect(judge.count(l), 81, reason: l);
      }
      expect(judge.knows('é'), isTrue);
      expect(judge.knows('ß'), isFalse);
      expect(judge.knows('ж'), isFalse);
      expect(judge.knows(LatinJudge.dotless), isFalse);
    });

    test('é is not e where é is a letter, and the other way round', () {
      final e = ink.firstWhere((s) => s.char == 'é' && judge.judge(s.strokes, 'é')!.right);
      final v = judge.judge(e.strokes, 'e', competitors: ['é', 'è'])!;
      expect((v.right, v.looksLike), (false, 'é'));
      final bare = ink.firstWhere((s) => s.char == 'e' && judge.judge(s.strokes, 'e')!.right);
      final w = judge.judge(bare.strokes, 'é')!;
      expect((w.right, w.looksLike), (false, 'e'));
    });

    test('a mark joined to its letter is left to the model', () {
      final c = ink.firstWhere((s) => s.char == 'c' && s.strokes.length == 1);
      expect(judge.judge(c.strokes, 'ç'), isNull);
    });
  });

  group('in the grader', () {
    final frame = harnessFrame();
    Future<Assessment> grade(
      HandwritingGrader g,
      List<GradingStroke> strokes,
      String letter, {
      String font = 'NotoSans',
      String styleKey = 'latn-print',
      String script = 'latn',
      List<String> competitors = const [],
    }) => g.grade(
      strokes: strokes,
      frame: frame,
      glyph: letter,
      style: TextStyle(fontFamily: font, fontSize: frame.unit),
      styleKey: styleKey,
      profile: StyleProfile.defaultFor(script),
      competitors: competitors,
    );
    Future<void> fonts(WidgetTester tester, Future<void> Function() body) => tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      await body();
    });

    testWidgets("an a unlike the model's is right, in a shape of its own", (tester) async {
      await fonts(tester, () async {
        final g = HandwritingGrader(), old = HandwritingGrader(judgesLatin: false);
        Assessment? own;
        for (final s in ink.where((s) => s.char == 'a')) {
          final x = await grade(g, inFrame(s, frame), 'a');
          if (x.ownShape) {
            own = x;
            expect((await grade(old, inFrame(s, frame), 'a')).legible, isFalse);
            break;
          }
        }
        expect(own!.legible, isTrue);
        expect(own.judge, 'elastic');
        expect(own.feedbackKeys, everyElement(isNot(anyOf(FeedbackKeys.shape, FeedbackKeys.aspect, FeedbackKeys.slant))));
        final q = own.quality!;
        expect(q.scores.keys, isNot(anyOf(contains(QualityFeature.aspect), contains(QualityFeature.slant))));
        expect(q.scores.length, greaterThanOrEqualTo(4));
        expect(q.beauty, closeTo(weightedBeauty(q.scores, StyleProfile.defaultFor('latn').weights), 1e-9));
        final j = jsonDecode(jsonEncode(own.toJson())) as Map;
        expect((j['scores'] as Map)['match'], isNull);
        expect((j['judge'], j['ownShape']), ('elastic', true));
      });
    });

    testWidgets('o for a is wrong, and named', (tester) async {
      await fonts(tester, () async {
        final x = await grade(HandwritingGrader(), inFrame(ink.firstWhere((s) => s.char == 'o'), frame), 'a');
        expect((x.legible, x.confusedWith), (false, 'o'));
        expect(x.feedbackKeys, contains(FeedbackKeys.confusable));
        expect(x.beauty, isNull);
      });
    });

    testWidgets('a letter in the school hand is measured against the school hand', (tester) async {
      await fonts(tester, () async {
        final g = HandwritingGrader(), old = HandwritingGrader(judgesLatin: false);
        var after = 0;
        for (final s in ink.where((s) => plain.contains(s.char))) {
          final strokes = inFrame(s, frame);
          final x = await grade(g, strokes, s.char);
          if (!x.legible || x.ownShape || (await grade(old, strokes, s.char)).legible) continue;
          // Right, and not after the print shown: then after Kalam, which
          // finds it legible too (or the print, but for a rival letter).
          final kalam = await grade(old, strokes, s.char, font: 'Kalam', styleKey: 'latn-school');
          if (!kalam.legible) continue;
          after++;
          expect(x.scores.match, greaterThanOrEqualTo(0.7), reason: s.char);
          expect(x.quality!.scores, contains(QualityFeature.aspect), reason: s.char);
        }
        expect(after, greaterThan(20));
      });
    });

    testWidgets("whoever follows the demo is right, and so is a careful copy in other strokes", (tester) async {
      await fonts(tester, () async {
        final track = [...plain, ...'àâçéèêëîïôùûüñáíóú'.split('')];
        final g = HandwritingGrader();
        final refused = <String>{};
        var copies = 0, copied = 0;
        for (final l in track) {
          final rivals = [for (final o in track) if (o != l) o];
          final demo = loadRef(l, ['latn'])!;
          for (final v in correctVariants.where((v) => v.name == 'as model' || v.name.startsWith('natural'))) {
            if (!(await grade(g, strokesFromRef(demo, emFrame(frame), v), l, competitors: rivals)).legible) refused.add('$l ${v.name}');
          }
          final m = await g.renderer.render(l, TextStyle(fontFamily: 'NotoSans', fontSize: frame.unit), frame, styleKey: 'latn-print');
          for (final v in correctVariants) {
            copies++;
            if ((await grade(g, strokesFromMask(m, frame, v), l, competitors: rivals)).legible) copied++;
          }
        }
        // ignore: avoid_print
        print('model traced in odd strokes: accepted $copied of $copies');
        expect(refused, isEmpty);
        expect(copied / copies, greaterThan(0.95));
      });
    });

    testWidgets('switched off, or without its letters, the verdict is the old one', (tester) async {
      await fonts(tester, () async {
        const pipeline = GradingPipeline();
        final off = HandwritingGrader(judgesLatin: false), bundle = _Bundle(broken: true);
        final lost = HandwritingGrader(bundle: bundle);
        for (final s in ink.where((s) => plain.contains(s.char)).take(26)) {
          final strokes = inFrame(s, frame);
          final was = jsonEncode(
            pipeline
                .run(
                  strokes: strokes,
                  frame: frame,
                  target: await off.renderer.render(s.char, TextStyle(fontFamily: 'NotoSans', fontSize: frame.unit), frame, styleKey: 'latn-print'),
                  profile: StyleProfile.defaultFor('latn'),
                )
                .toJson(),
          );
          expect(jsonEncode((await grade(off, strokes, s.char)).toJson()), was);
          expect(jsonEncode((await grade(lost, strokes, s.char)).toJson()), was);
        }
        // Back again: the next letter finds them.
        bundle.broken = false;
        expect((await grade(lost, inFrame(a(), frame), 'a')).judge, 'elastic');
      });
    });

    testWidgets('other scripts never see the judge, nor load its letters', (tester) async {
      await fonts(tester, () async {
        final bundle = _Bundle();
        final on = HandwritingGrader(bundle: bundle), off = HandwritingGrader(judgesLatin: false);
        // Cyrillic letters that look like Latin ones, in real ink; the rest traced.
        const real = {'а': 'a', 'е': 'e', 'о': 'o', 'с': 'c', 'р': 'p', 'х': 'x', 'у': 'y', 'і': 'i'};
        for (final MapEntry(key: cyr, value: lat) in real.entries) {
          for (final s in ink.where((s) => s.char == lat).take(10)) {
            final strokes = inFrame(s, frame);
            final x = await grade(on, strokes, cyr, styleKey: 'cyrl-print', script: 'cyrl', competitors: ['о', 'а']);
            final y = await grade(off, strokes, cyr, styleKey: 'cyrl-print', script: 'cyrl', competitors: ['о', 'а']);
            expect(jsonEncode(x.toJson()), jsonEncode(y.toJson()));
            expect(x.judge, isNull);
          }
        }
        for (final (script, font, letters) in const [
          ('hebr', 'NotoSansHebrew', 'אבגדו'),
          ('arab', 'Amiri', 'ابجدر'),
          ('deva', 'NotoSansDevanagari', 'अकगत'),
          ('jpan', 'KleeOne', 'あいのへ'),
        ]) {
          for (final l in letters.split('')) {
            final m = await on.renderer.render(l, TextStyle(fontFamily: font, fontSize: frame.unit), frame, styleKey: script);
            final strokes = strokesFromMask(m, frame, correctVariants.last);
            final x = await grade(on, strokes, l, font: font, styleKey: script, script: script);
            final y = await grade(off, strokes, l, font: font, styleKey: script, script: script);
            expect(jsonEncode(x.toJson()), jsonEncode(y.toJson()), reason: l);
          }
        }
        expect(bundle.loaded, isEmpty);
        await grade(on, inFrame(a(), frame), 'a');
        await grade(on, inFrame(a(), frame), 'a');
        expect(bundle.loaded, [LatinJudgeConfig.asset], reason: 'once, with the first Latin letter');
      });
    });

    testWidgets("a finished letter of one's own shape does not look unfinished", (tester) async {
      await fonts(tester, () async {
        final g = HandwritingGrader(), old = HandwritingGrader(judgesLatin: false);
        var n = 0, now = 0, before = 0;
        for (final s in ink.where((s) => plain.contains(s.char) && s.session == 1)) {
          final strokes = inFrame(s, frame);
          Future<bool> done(HandwritingGrader g) async => (await g.estimate(
            strokes: strokes,
            frame: frame,
            glyph: s.char,
            style: TextStyle(fontFamily: 'NotoSans', fontSize: frame.unit),
            styleKey: 'latn-print',
            script: 'latn',
          )).completeness == Completeness.complete;
          n++;
          if (await done(g)) now++;
          if (await done(old)) before++;
        }
        // ignore: avoid_print
        print('finished letters seen as finished: before ${100 * before ~/ n}%, now ${100 * now ~/ n}% (n=$n)');
        expect(now / n, greaterThan(0.85));
      });
    });
  });
}
