import 'dart:io';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/demo_loader.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/content/content.dart' show Item;
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/grading/handwriting_grader.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/storage/storage.dart' show MemoryRepository;
import 'package:escriba/notebook/pages/stroke_demo.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../grading/ref_loader_test.dart' show SpaFallbackBundle;
import '../helpers.dart';
import 'app_helpers.dart';

/// Stroke order of whole words (Chinese and Japanese) and of Hebrew block
/// letters: where it lies, what has none, and that it judges nothing.
void main() {
  final loader = RefGlyphLoader(bundle: SpaFallbackBundle());
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  Future<AppServices> services(String track, {FakeGrader? grader, RefFinder? refs}) => testServices(
    grader: grader,
    profile: calibratedProfile(targets: [track]),
    refFinder: refs ?? loader.find,
  );

  WordEntry word(AppServices s, String track, String text) =>
      wordEntriesFor(s.catalog, track, learningItemsFor(s.catalog, track)).firstWhere((w) => w.text == text);

  learning.Card card(String track, String id, {bool isWord = false, String? hand}) => learning.Card(
    itemId: id,
    script: track,
    hand: hand,
    isWord: isWord,
    assistance: learning.Assistance.trace,
    isNew: true,
    isReview: false,
  );

  /// Everything the loader shows for a card.
  Future<List<(StrokeDemoView, RefGlyph?)>> load(AppServices s, String track, {WordEntry? word, Item? item, bool Function()? current}) async {
    final out = <(StrokeDemoView, RefGlyph?)>[];
    await loadDemo(
      s,
      card(track, word?.item.id ?? item!.id, isWord: word != null),
      word: word,
      item: item,
      isCurrent: current ?? () => true,
      show: (d, {judged}) => out.add((d, judged)),
    );
    return out;
  }

  /// The model letter is drawn by the engine, outside the test's clock.
  Future<void> waitForDemo(WidgetTester tester, PracticeController p) async {
    for (var i = 0; i < 50 && p.demo == null; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.pump(const Duration(milliseconds: 20));
  }

  test('學生: 21 strokes, the first 16 in the left cell', () async {
    final s = await services('hant');
    final (d, judged) = (await load(s, 'hant', word: word(s, 'hant', '學生'))).single;
    expect((d.glyph, d.strokes.length, d.beta), ('學生', 21, false));
    expect(d.charStarts, [0, 16]);
    // Two cells of one em, centred on the em square: -0.5..0.5 and 0.5..1.5.
    for (final (i, st) in d.strokes.indexed) {
      for (final p in st) {
        expect(p.dx, i < 16 ? inInclusiveRange(-0.5, 0.5) : inInclusiveRange(0.5, 1.5), reason: 'stroke $i');
        expect(p.dy, inInclusiveRange(-0.05, 1.05));
      }
    }
    expect(judged, isNull);
  });

  test('every taught word of the Chinese and Japanese tracks has a demo', () async {
    for (final track in ['hans', 'hant', 'jpan']) {
      final s = await services(track);
      for (final w in wordEntriesFor(s.catalog, track, learningItemsFor(s.catalog, track))) {
        final shown = await load(s, track, word: w);
        expect(shown, hasLength(1), reason: '$track ${w.text}');
        expect(shown.single.$1.charStarts, hasLength(w.text.runes.where((r) => r != 0x20).length));
      }
    }
  });

  test('きょう finds its small kana', () async {
    final s = await services('jpan');
    expect((await load(s, 'jpan', word: word(s, 'jpan', 'きょう'))).single.$1.charStarts, hasLength(3));
  });

  test('no demo with a character missing, or on a card that is gone', () async {
    final s = await services('hant', refs: (g, sets) async => g == '生' ? null : loader.find(g, sets));
    expect(await load(s, 'hant', word: word(s, 'hant', '學生')), isEmpty);
    final t = await services('hant');
    expect(await load(t, 'hant', word: word(t, 'hant', '學生'), current: () => false), isEmpty);
  });

  test('a word of Hangul is drawn from its own syllables, and the grader never sees them', () async {
    final h = await services('hang');
    final (d, judged) = (await load(h, 'hang', word: word(h, 'hang', '사람'))).single;
    expect(d.charStarts, [0, 4]);
    expect((judged, d.cellSpace), (null, false));
    expect(ScriptInfo.refSetsForGrading('hang'), isNot(contains('hangul_words')));
  });

  test('a long word goes faster, and a finished character steps back', () {
    expect(wordPace(const Duration(seconds: 5)), const Duration(seconds: 5));
    expect(wordPace(const Duration(seconds: 12)), const Duration(seconds: 8));
    expect(wordPace(const Duration(minutes: 1)), const Duration(seconds: 12));
    const line = [Offset.zero, Offset(1, 0)];
    const d = StrokeDemoView(glyph: 'on', strokes: [line, line, line], charStarts: [0, 1]);
    List<bool> back(double t, int at) => [for (var i = 0; i < 3; i++) StrokeDemoPainter(d, Rect.zero, t).stepsBack(i, at)];
    expect(back(0.2, 0), [false, false, false]);
    expect(back(0.8, 1), [true, false, false]);
    expect(back(1, 2), [false, false, false]);
  });

  test('numbers start again in each character, and a finished one loses them', () {
    const line = [Offset.zero, Offset(1, 0)];
    const d = StrokeDemoView(glyph: '二十', strokes: [line, line, line, line], charStarts: [0, 2]);
    List<int?> numbers(StrokeDemoPainter p, int at) => [for (var i = 0; i < 4; i++) p.numberOf(i, at)];
    final p = StrokeDemoPainter(d, Rect.zero, 0);
    expect(numbers(p, 1), [1, 2, 1, 2]);
    expect(numbers(p, 2), [null, null, 1, 2]);
    // All strokes at once (reduced motion): every number.
    expect(numbers(StrokeDemoPainter(d, Rect.zero, 1, allNumbers: true), 3), [1, 2, 1, 2]);
    const letter = StrokeDemoView(glyph: '王', strokes: [line, line, line, line]);
    expect(numbers(StrokeDemoPainter(letter, Rect.zero, 1), 3), [1, 2, 3, 4]);
  });

  test('a Chinese track offers words of its own script only', () async {
    final cat = await testCatalog();
    // The characters whose two forms differ, as each track must not have them.
    for (final (track, foreign, not, yes) in [('hans', 'traditional', '門口', '门口'), ('hant', 'simplified', '门口', '門口')]) {
      final letters = learningItemsFor(cat, track);
      final wrong = {
        for (final l in letters)
          if (cat.item(l.id) case final it? when it.forms[foreign] != null && it.forms[foreign] != it.glyph) it.forms[foreign]!,
      }..removeAll([for (final l in letters) cat.item(l.id)!.glyph]);
      final words = [for (final w in wordEntriesFor(cat, track, letters)) w.text];
      expect(words, contains(yes));
      expect(words, isNot(contains(not)));
      expect([for (final w in words) if (w.runes.any((r) => wrong.contains(String.fromCharCode(r)))) w], isEmpty, reason: track);
    }
  });

  test('a kanji shows a Japanese order or none, and every taught one has its own', () async {
    expect(ScriptInfo.of('jpan').refSets, isNot(contains('han')));
    final cat = await testCatalog();
    for (final l in learningItemsFor(cat, 'jpan')) {
      final g = cat.item(l.id)!.glyph;
      expect(await loader.find(g, ScriptInfo.of('jpan').refSets), isNotNull, reason: g);
    }
  });

  testWidgets('a word card shows the demo, and gives the grader and the check nothing', (tester) async {
    final spy = _Spy();
    final s = await tester.runAsync(() => services('hant', grader: spy)) as AppServices;
    final p = (await pumpReal(tester, const Size(1180, 820), s)).practice as PracticeController;
    p.present(card('hant', word(s, 'hant', '學生').item.id, isWord: true));
    await waitForDemo(tester, p);
    expect(p.demo?.charStarts, [0, 16]);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await tester.pump(const Duration(seconds: 3));
    await p.submitAttempt();
    await tester.pump(const Duration(milliseconds: 100));
    expect(spy.calls, greaterThan(0));
    expect(spy.offered, everyElement(isNull));
    expect(p.strokeHint, isNull);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a word is judged the same with its demo loaded and without', (tester) async {
    await tester.runAsync(() async {
      final s = await _realServices(loader.find);
      final before = await _gradeWord(s, '學生');
      final shown = await load(s, 'hant', word: word(s, 'hant', '學生'));
      expect(shown.single.$1.strokes, hasLength(21));
      final after = await _gradeWord(s, '學生');
      expect(before.legible, isTrue);
      expect(after.legible, before.legible);
      expect(after.feedbackKeys, before.feedbackKeys);
      expect(after.scores.toJson(), before.scores.toJson());
    });
  });

  group('Hebrew block letters', () {
    final info = ScriptInfo.of('hebr');

    test('all 27 have the one open order, as beta, with its notice', () async {
      final s = await services('hebr');
      final letters = [
        for (final l in learningItemsFor(s.catalog, 'hebr'))
          if (s.catalog.item(l.id) case final it? when it.glyph.runes.length == 1) it,
      ];
      expect(letters.map((i) => i.glyph).toSet(), info.betaStrokes.split('').toSet());
      expect(info.betaStrokes, hasLength(27));
      for (final it in letters) {
        final (d, judged) = (await load(s, 'hebr', item: it)).single;
        expect((d.beta, judged), (true, null), reason: it.glyph);
      }
      expect(File('assets/refs/hebr/NOTICE.txt').readAsStringSync(), allOf(contains('Copyright (c) 2026 Moti Sorkin'), contains('Permission is hereby granted')));
    });

    testWidgets('ק shows its demo with the beta mark, whatever is written its order is not judged', (tester) async {
      expect(ScriptInfo.refSetsForGrading('hebr'), isEmpty);
      final spy = _Spy();
      final s = await tester.runAsync(() => services('hebr', grader: spy)) as AppServices;
      final p = (await pumpReal(tester, const Size(1180, 820), s)).practice as PracticeController;
      final id = s.itemsFor('hebr').firstWhere((i) => s.catalog.item(i.id)!.glyph == 'ק').id;
      p.present(card('hebr', id));
      await waitForDemo(tester, p);
      expect(p.demo?.beta, isTrue);
      while (!p.hint.strokes) {
        await tester.tap(find.byKey(const Key('practice-hint')));
        await tester.pump();
      }
      expect(find.byKey(const Key('demo-beta')), findsOneWidget);
      await writeStroke(tester, strokeIn(tester, const Key('slot-target-rtl')), start: Duration.zero);
      await tester.pump(const Duration(seconds: 3));
      await p.submitAttempt();
      await tester.pump(const Duration(milliseconds: 100));
      expect(spy.calls, greaterThan(0));
      expect(spy.offered, everyElement(isNull));
      // The cursive hand is drawn by no data.
      p.present(card('hebr', id, hand: 'hebr-cursive'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(p.demo, isNull);
      await tester.pump(const Duration(seconds: 1));
    });
  });
}

Future<AppServices> _realServices(RefFinder refs) async {
  installScriptFonts();
  final r = MemoryRepository();
  await r.open();
  return AppServices.open(catalog: await testCatalog(), repo: r, refs: refs);
}

/// [word] written on the Traditional track as its strokes have it.
Future<Assessment> _gradeWord(AppServices s, String word) async {
  const unit = 120.0;
  final n = word.runes.length;
  final frame = GradingFrame(box: GRect.fromLTWH(0, 0, unit * n / 0.8, unit / 0.8), baselineY: 0.125 * unit + 0.88 * unit, unit: unit);
  final strokes = <GradingStroke>[];
  for (final (i, r) in word.runes.indexed) {
    final ref = (await s.refs(String.fromCharCode(r), ScriptInfo.of('hant').refSets))!;
    final left = frame.box.centerX + (i - n / 2) * unit;
    for (final st in ref.strokes) {
      strokes.add(GradingStroke([
        for (final (k, p) in resample(st.median, 24).indexed) GPoint(left + p.x * unit, 0.125 * unit + p.y * unit, tMicros: k * 8000),
      ]));
    }
  }
  return s.gradeWord(
    strokes: strokes,
    frame: frame,
    word: word,
    style: const TextStyle(fontFamily: ScriptFontFamilies.wenKaiTC, fontSize: unit),
    styleKey: 'hant-kai',
    script: 'hani',
    track: 'hant',
  );
}

/// Records every reference the grader and the check are offered.
class _Spy extends FakeGrader {
  final offered = <RefGlyph?>[];

  @override
  Future<CompletionEstimate> estimate({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    String? styleKey,
    String? script,
    RefGlyph? reference,
  }) {
    offered.add(reference);
    return super.estimate(strokes: strokes, frame: frame, glyph: glyph, style: style, reference: reference);
  }

  @override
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
  }) {
    offered.add(reference);
    return super.grade(strokes: strokes, frame: frame, glyph: glyph, style: style, reference: reference);
  }
}
