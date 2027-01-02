// Levels, praise, effects, the fire and the thermometer
// (nf-ink-and-bling D2 to D9, D12).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:escriba/app/mock_view_models.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/rewards.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart' hide MasteryState;
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/ink/model.dart';
import 'package:escriba/learning/learning.dart' show MasteryState, RewardBackoff;
import 'package:escriba/notebook/pages/card/bling_layer.dart';
import 'package:escriba/notebook/pages/card/fire_layer.dart';
import 'package:escriba/notebook/pages/card/slot_layers.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts, openTab;
import '../perf/idle_frames_test.dart' show expectIdle;
import 'app_helpers.dart';

const _six = ['baseline', 'size', 'aspect', 'slant', 'fluency', 'smoothness'];

StrokeOrderResult order({bool right = true}) => StrokeOrderResult(
  expectedCount: 3,
  actualCount: 3,
  countOk: true,
  assignment: right ? const [0, 1, 2] : const [1, 0, 2],
  orderErrors: right ? const [] : const [0],
  directionErrors: const [],
  strokeMatches: const [null, null, null],
  inversions: right ? 0 : 1,
  matchedOrder: 0,
);

/// An attempt at beauty [beauty], every quality [even] but for [scores].
AttemptFacts facts({
  double beauty = 0.95,
  double? even,
  Map<String, double> scores = const {},
  List<String> measured = _six,
  double match = 0.9,
  StrokeOrderResult? strokeOrder,
  bool legible = true,
  bool ownShape = false,
  String? confusedWith,
  String script = 'cyrl',
  bool square = false,
  bool isWord = false,
  int strokes = 3,
  bool firstTry = true,
  HintStep reached = HintStep.blank,
  double? bestBeauty,
  String? hand,
}) => AttemptFacts(
  assessment: Assessment(
    legible: legible,
    scores: Stage0Scores(shape: .9, proportion: .9, position: .9, coverage: .9, extraInk: 0, match: match),
    feedbackKeys: const [],
    order: strokeOrder,
    ownShape: ownShape,
    confusedWith: confusedWith,
    quality: QualityResult(
      features: const {},
      scores: {for (final k in measured) k: even ?? beauty, ...scores},
      beauty: beauty,
      feedbackKeys: const [],
    ),
  ),
  script: script,
  itemKey: '$script:x',
  text: 'x',
  isWord: isWord,
  square: square,
  strokes: strokes,
  firstTry: firstTry,
  reached: reached,
  recall: true,
  state: MasteryState.learning,
  bestBeauty: bestBeauty,
  hand: hand,
);

/// The strokes of a letter, and nothing else of an ink controller.
class _Ink extends InkController {
  _Ink(this.written);

  List<InkStroke> written;
  InkStroke? active;

  @override
  List<InkStroke> get inkStrokes => written;
  @override
  InkStroke? get activeStroke => active;
  void changed() => notifyListeners();
}

/// Help that is still on the page until [gone].
class _Help extends HintSequence {
  double grey = 1;
  bool strokesShown = true;

  @override
  double get model => grey;
  @override
  bool get strokes => strokesShown;
  void gone() {
    grey = 0;
    strokesShown = false;
    notifyListeners();
  }
}

const _box = Rect.fromLTWH(24, 24, 142, 142);

List<InkStroke> written(RefGlyph g) {
  final unit = _box.height * 0.8;
  return [
    for (final s in g.strokes)
      InkStroke(
        InkPointerKind.pen,
        samples: [
          for (final (i, p) in s.median.indexed)
            InkSample(
              x: _box.center.dx - unit / 2 + unit * p.x,
              y: _box.top + _box.height * 0.75 - unit * 0.88 + unit * p.y,
              tMicros: i * 20000,
              pressure: 0.5,
            ),
        ],
      ),
  ];
}

final _brush = const PenSettings().brushOn(unit: _box.height * 0.8, nibWidth: 0.1, nibAngle: 0.7);

SlotGeometry geometry(InkController ink) => SlotGeometry(
  frame: LessonFrame(left: _box.left, top: _box.top, width: _box.width, height: _box.height, baselineY: _box.top + _box.height * 0.75, unit: _box.height * 0.8),
  box: _box,
  emRect: _box,
  reading: _box,
  direction: TextDirection.ltr,
  ink: ink,
  brush: _brush,
  text: 'x',
  glyphStyle: const TextStyle(),
  square: true,
  leftHanded: false,
);

void main() {
  late RefGlyph glyph;
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
    await Rewards.loadPraise();
    glyph = loadRefs(['大'])['大']!;
  });

  Future<AppServices> services({List<String> targets = const ['cyrl'], AgeBand age = AgeBand.adult, FakeGrader? grader}) =>
      testServices(grader: grader, profile: calibratedProfile(targets: targets).copyWith(ageBand: age));

  /// [f] is written on a new card: what it shows.
  RewardView? card(Rewards r, AttemptFacts f, {bool hot = false}) {
    r.cardShown();
    final view = r.decide(f);
    r.recorded(f, view, hot: hot);
    return view;
  }

  group('levels', () {
    test('of beauty, the weakest quality and the match', () {
      expect(levelOf(facts(legible: false)), isNull);
      expect(levelOf(facts(beauty: 0.74)), RewardLevel.pass);
      expect(levelOf(facts(beauty: 0.75)), RewardLevel.good);
      expect(levelOf(facts(beauty: 0.89)), RewardLevel.good);
      expect(levelOf(facts(beauty: 0.90)), RewardLevel.woah);
      expect(levelOf(facts(scores: {'slant': 0.74})), RewardLevel.good);
      expect(levelOf(facts(scores: {'slant': 0.49})), RewardLevel.pass);
      expect(levelOf(facts(match: 0.84)), RewardLevel.good);
      expect(levelOf(facts(match: 0.74)), RewardLevel.pass);
    });

    test('right place with a shaky line, and flowing with wrong proportions, only pass', () {
      expect(levelOf(facts(beauty: 0.72, even: 0.9, scores: {'smoothness': 0.1})), RewardLevel.pass);
      expect(levelOf(facts(beauty: 0.76, even: 0.9, scores: {'aspect': 0.29})), RewardLevel.pass);
    });

    test('a woah needs the first try, no model, the right order and enough measured', () {
      expect(levelOf(facts(firstTry: false)), RewardLevel.good);
      expect(levelOf(facts(reached: HintStep.fadeIn)), RewardLevel.good);
      expect(levelOf(facts(reached: HintStep.values[HintStep.fadeIn.index - 1])), RewardLevel.woah);
      expect(levelOf(facts(strokeOrder: order(right: false))), RewardLevel.good);
      expect(levelOf(facts(strokeOrder: order())), RewardLevel.woah);
      expect(levelOf(facts(measured: const ['size', 'aspect', 'baseline'])), RewardLevel.good);
      expect(levelOf(facts(ownShape: true, match: 0.2)), RewardLevel.good, reason: 'an own shape');
      expect(levelOf(facts(ownShape: true, match: 0.2, confusedWith: 'a')), RewardLevel.pass, reason: 'close to another letter');
    });

    test('one or two strokes need 0.95', () {
      for (final n in [1, 2]) {
        expect(levelOf(facts(beauty: 0.94, strokes: n)), RewardLevel.good);
        expect(levelOf(facts(beauty: 0.95, strokes: n)), RewardLevel.woah);
      }
    });
  });

  group('praise', () {
    test('is for the quality furthest above the learner\'s own average', () async {
      final s = await services();
      final r = Rewards(s);
      // Always on the line, and never this smooth before.
      for (var i = 0; i < 5; i++) {
        card(r, facts(beauty: 0.7, even: 0.6, scores: {'baseline': 0.95}, match: 0.6));
      }
      final view = card(r, facts(beauty: 0.8, even: 0.7, scores: {'baseline': 0.97, 'smoothness': 0.92}, match: 0.8))!;
      final notes = jsonDecode(File(PraiseNotes.asset).readAsStringSync()) as Map;
      expect(view.note, ((notes['ru'] as Map)['smoothness'] as List).first);
      expect(view.gloss, isNotEmpty);
      expect(view.scriptCode, 'Cyrl');
    });

    test('rests for 20 cards, and with nothing at 0.90 there is none', () async {
      final r = Rewards(await services());
      final f = facts(beauty: 0.8, even: 0.7, scores: {'size': 0.95}, match: 0.8);
      expect(card(r, f)!.note, isNotNull);
      for (var i = 0; i < 20; i++) {
        expect(card(r, f)!.note, isNull, reason: 'card ${i + 2}');
      }
      expect(card(r, f)!.note, isNotNull);
      expect(card(r, facts(beauty: 0.85, even: 0.89, match: 0.89))!.note, isNull);
    });

    test('never names a quality that was not measured, nor the order of one stroke', () async {
      final r = Rewards(await services());
      final said = <String>{};
      for (var i = 0; i < 60; i++) {
        if (card(r, facts(beauty: 0.85, even: 0.93, strokes: 1, strokeOrder: order()))?.note case final n?) said.add(n);
      }
      final ru = (jsonDecode(File(PraiseNotes.asset).readAsStringSync()) as Map)['ru'] as Map;
      expect(said, isNotEmpty);
      expect(said, isNot(contains((ru['width'] as List).first)));
      expect(said, isNot(contains((ru['order'] as List).first)));
    });

    test('a held-back effect still shows the level and its note', () async {
      final r = Rewards(await services(targets: ['arab']));
      final view = card(r, facts(script: 'arab'))!;
      expect(view.level, RewardLevel.woah);
      expect(view.effect, isNull);
      expect(view.note, 'خط جميل جدًا!');
      expect(view.gloss, isNotEmpty);
    });

    test('"your best one yet" is 0.10 above the best before, under a woah', () async {
      final r = Rewards(await services());
      expect(card(r, facts(beauty: 0.71, bestBeauty: 0.6))!.bestYet, isNotNull);
      expect(card(r, facts(beauty: 0.69, bestBeauty: 0.6))!.bestYet, isNull);
      expect(card(r, facts(beauty: 0.71))!.bestYet, isNull, reason: 'the first one ever');
      expect(card(r, facts(bestBeauty: 0.6))!.bestYet, isNull, reason: 'a woah says it all');
    });

    test('every language praises every quality (order apart, where the research has no note)', () {
      final notes = jsonDecode(File(PraiseNotes.asset).readAsStringSync()) as Map<String, dynamic>;
      for (final MapEntry(key: tag, value: l) in notes.entries) {
        for (final k in [...handQualities, PraiseNotes.whole]) {
          if (k == orderQuality && (l as Map)[k] == null) continue;
          expect((l as Map)[k], hasLength(tag == 'en' ? 1 : 2), reason: '$tag $k, with its gloss');
        }
        expect(jsonEncode(l), isNot(contains('\u2014')));
      }
    });
  });

  group('which effect', () {
    test('the one shown longest ago of those whose needs are met', () async {
      final r = Rewards(await services(), config: const RewardConfig(firstGap: 1, gapGrowth: 1));
      final f = facts(beauty: 0.8, even: 0.7, scores: {'baseline': 0.96, 'smoothness': 0.95}, match: 0.9);
      final met = {for (final e in earnedEffects(f, RewardLevel.good)) e.name};
      expect(met, {'glint', 'wetInk', 'lineLight'});
      final seen = [for (var i = 0; i < 6; i++) card(r, f)!.effect!];
      expect(seen.take(3).toSet(), met);
      expect(seen.skip(3), seen.take(3), reason: 'each comes round again in turn');
    });

    test('gold ink is raised, not gilded; seals are for square cells', () {
      final f = facts();
      expect(earnedEffects(f, RewardLevel.woah), contains(Effect.goldLeaf));
      final gold = earnedEffects(facts(even: 0.8), RewardLevel.woah, goldInk: true);
      expect(gold, isNot(contains(Effect.goldLeaf)));
      expect(gold, contains(Effect.raisedLight));
      final han = facts(script: 'hans', square: true, strokeOrder: order());
      expect(earnedEffects(han, RewardLevel.woah), contains(Effect.seal));
      expect(earnedEffects(han, RewardLevel.woah), isNot(contains(Effect.illumination)));
      expect(earnedEffects(f, RewardLevel.woah), isNot(contains(Effect.seal)));
      expect(earnedEffects(f, RewardLevel.woah), contains(Effect.illumination));
    });

    test('a woah that meets none has star points; a good card has only its note', () {
      final plain = facts(beauty: 0.91, even: 0.85, match: 0.86);
      expect(earnedEffects(plain, RewardLevel.woah), [Effect.starPoints]);
      expect(earnedEffects(facts(beauty: 0.8, even: 0.8, match: 0.8), RewardLevel.good), isEmpty);
    });
  });

  test('beautiful on every card: effects on 3, 9 and 21, whatever the script, through a restart', () async {
    final s = await services(targets: ['cyrl', 'arab']);
    var r = Rewards(s);
    final on = <int>[];
    for (var i = 1; i <= 30; i++) {
      if (card(r, facts(script: i.isEven ? 'cyrl' : 'arab'))!.effect != null) on.add(i);
      if (i == 12) r = Rewards(s);
    }
    expect(on, [3, 9, 21]);
  });

  test('a try judged again plays nothing new, keeps its effect in the record, and is counted once', () async {
    final s = await services();
    final r = Rewards(s, config: const RewardConfig(firstGap: 1));
    r.cardShown();
    final first = r.decide(facts())!;
    expect(first.effect, isNotNull);
    final again = r.decide(facts())!;
    expect(again.effect, isNull);
    expect(r.metaOf(again), {'level': 'woah', 'effect': first.effect});
    r.recorded(facts(), again, hot: false);
    r.cardShown();
    final kept = s.profile.settings[RewardKeys.reward] as Map;
    expect((kept['gap'], kept['since'], kept['n']), (2, 0, 1));
  });

  group('the fire', () {
    test('lights when it gets hot and the backoff allows, and takes its turn', () async {
      final s = await services();
      final r = Rewards(s);
      card(r, facts(beauty: 0.6), hot: true);
      expect(r.fire, isFalse, reason: 'too early in the day');
      card(r, facts(beauty: 0.6), hot: true);
      card(r, facts(beauty: 0.6), hot: true);
      expect(r.fire, isFalse, reason: 'only a new rise may try again');
      card(r, facts(beauty: 0.6));
      card(r, facts(beauty: 0.6), hot: true);
      expect(r.fire, isTrue);
      expect((s.profile.settings[RewardKeys.reward] as Map)['gap'], 6);
      expect(card(r, facts(), hot: true)!.effect, isNull, reason: 'one gap for both');
      r.roundStarted();
      expect(r.fire, isFalse);
    });

    test('never for a child, who does get effects; nor with "shine" off or still motion', () async {
      const quick = RewardConfig(firstGap: 1, gapGrowth: 1);
      final child = Rewards(await services(age: AgeBand.child), config: quick);
      expect(card(child, facts(), hot: true)!.effect, isNotNull);
      card(child, facts(beauty: 0.6));
      card(child, facts(beauty: 0.6), hot: true);
      expect(child.fire, isFalse);

      final s = await services();
      await s.setSetting(RewardKeys.shine, false);
      final off = Rewards(s, config: quick);
      final view = card(off, facts(), hot: true)!;
      expect((view.effect, off.fire), (null, false));
      expect(view.level, RewardLevel.woah);
      expect(view.note, isNotNull);

      final still = Rewards(await services(), config: quick, stillMotion: () => true);
      card(still, facts(beauty: 0.6), hot: true);
      expect(still.fire, isFalse);
      final smooth = facts(beauty: 0.8, even: 0.7, scores: {'smoothness': 0.95}, match: 0.8);
      expect(earnedEffects(smooth, RewardLevel.good), [Effect.glint]);
      expect(card(still, smooth)!.effect, isNull, reason: 'a still glint would be nothing');
    });

    testWidgets('fades in, stands still without a frame, and fades out', (tester) async {
      Widget at(bool lit) => FireLayer(key: const Key('f'), box: _box, lit: lit);
      double strength() => (tester.widget<CustomPaint>(find.byType(CustomPaint)).painter! as FirePainter).strength.value;
      await tester.pumpWidget(at(false));
      expect(strength(), 0);
      await tester.pumpWidget(at(true));
      await tester.pump(const Duration(seconds: 1));
      expect(strength(), inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 1100));
      expect(strength(), 1);
      await expectIdle(tester, 'a fire that burns');
      await tester.pumpWidget(at(false));
      await tester.pump(const Duration(seconds: 3));
      expect(strength(), greaterThan(0));
      await tester.pump(const Duration(milliseconds: 1100));
      expect(strength(), 0);
      await expectIdle(tester, 'a fire that is out');
    });

    testWidgets('is barely there: no pixel is more than 6% away from the paper, and none inside the box', (tester) async {
      const paper = Color(0xFFFFFEFB);
      final pixels = (await tester.runAsync(
        () => _pixels((c) => FirePainter(_box, const AlwaysStoppedAnimation(1)).paint(c, const Size.square(190)), paper),
      ))!;
      var most = 0;
      for (var y = 0; y < 190; y++) {
        for (var x = 0; x < 190; x++) {
          final i = (y * 190 + x) * 4;
          final d = 0xFB - pixels[i + 2];
          most = math.max(most, d);
          if (_box.deflate(1).contains(Offset(x + 0.5, y + 0.5))) expect(d, 0, reason: '$x, $y');
        }
      }
      expect(most, inInclusiveRange(1, 15));
    });
  });

  group('on the ink', () {
    Future<(BlingLayerState, _Ink, _Help)> play(WidgetTester tester, Effect e, {bool still = false}) async {
      final ink = _Ink(written(glyph)), help = _Help();
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: BlingLayer(effect: e, geometry: geometry(ink), hint: help),
        ),
      );
      return (tester.state<BlingLayerState>(find.byType(BlingLayer)), ink, help);
    }

    BlingPainter? painter(WidgetTester tester) =>
        tester.widget<CustomPaint>(find.byKey(const Key('bling'))).painter as BlingPainter?;

    testWidgets('each effect waits for the help to go, runs once, and ends still', (tester) async {
      for (final e in Effect.values) {
        await tester.pumpWidget(const SizedBox());
        final (state, _, help) = await play(tester, e);
        await tester.pump(const Duration(milliseconds: 500));
        expect(state.started, isFalse, reason: '${e.name}: the model is still there');
        help.gone();
        await tester.pump();
        await tester.pump(Duration(milliseconds: e.ms ~/ 2));
        expect(state.playing, isTrue, reason: e.name);
        await tester.pump(Duration(milliseconds: e.ms ~/ 2 + 100));
        expect(state.playing, isFalse, reason: e.name);
        expect(painter(tester)!.t, 1);
        await expectIdle(tester, e.name);
      }
    });

    testWidgets('new ink ends it at once, and rubbing out takes it away', (tester) async {
      final (state, ink, help) = await play(tester, Effect.goldLeaf);
      help.gone();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(state.playing, isTrue);
      ink
        ..active = ink.written.first
        ..changed();
      await tester.pump(const Duration(milliseconds: 16));
      expect(state.playing, isFalse);
      expect(painter(tester)!.t, 1);
      ink
        ..active = null
        ..written = []
        ..changed();
      await tester.pump(const Duration(milliseconds: 16));
      expect(painter(tester), isNull);
      await expectIdle(tester, 'rubbed out');
    });

    testWidgets('reduced motion shows the end at once', (tester) async {
      for (final e in Effect.values) {
        await tester.pumpWidget(const SizedBox());
        final (state, _, help) = await play(tester, e, still: true);
        help.gone();
        await tester.pump();
        expect(state.playing, isFalse, reason: e.name);
        expect((painter(tester)!.t, painter(tester)!.still), (1, true), reason: e.name);
      }
    });

    testWidgets('nothing flashes: no place gets lighter and darker by a tenth more than once', (tester) async {
      expect(_turns([0, 0.5, 0.45, 0, 0.5]), 2, reason: 'the measure itself');
      final trace = InkTrace(written(glyph), _brush);
      await tester.runAsync(() async {
        for (final e in Effect.values) {
          final seen = <List<double>>[];
          final frames = (e.ms / 1000 * 60).ceil();
          for (var f = 0; f <= frames; f++) {
            final pixels = await _pixels((c) {
              for (final s in trace.strokes) {
                c.drawPath(s.outline, Paint()..color = _brush.color);
              }
              BlingPainter(effect: e, trace: trace, box: _box, baselineY: 130, t: f / frames).paint(c, const Size.square(190));
            }, const Color(0xFFFFFEFB));
            seen.add(_blocks(pixels));
          }
          for (var b = 0; b < seen.first.length; b++) {
            expect(_turns([for (final s in seen) s[b]]), lessThanOrEqualTo(1), reason: '${e.name}, region $b');
          }
        }
      });
    });
  });

  group('the page', () {
    Future<PracticeController> write(WidgetTester tester, AppServices s) async {
      final pc = (await pumpReal(tester, const Size(1180, 820), s)).practice as PracticeController;
      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
      await tester.tap(find.byKey(const Key('practice-check')));
      await tester.pump(const Duration(milliseconds: 100));
      return pc;
    }

    /// The backoff as good as over.
    Map<String, Object?> due() => (RewardBackoff()
          ..card(DateTime.now())
          ..since = 5)
        .toJson();

    testWidgets('plays the effect, holds the next card for it, and is idle after', (tester) async {
      final s = await services(grader: FakeGrader(even: 0.97));
      await s.setSetting(RewardKeys.reward, due());
      final pc = await write(tester, s);
      final reward = pc.reward!;
      final effect = Effect.byName(reward.effect)!;
      expect(reward.hold, greaterThanOrEqualTo(Duration(milliseconds: effect.ms + 250)));
      expect(find.byType(BlingLayer), findsOneWidget);
      // One tenth of a second has passed since the check.
      await tester.pump(reward.hold - const Duration(milliseconds: 200));
      expect(pc.reward, same(reward), reason: 'the page waits');
      expect(tester.state<BlingLayerState>(find.byType(BlingLayer)).playing, isFalse);
      s.dispose();
    });

    testWidgets('without going on by itself, the page comes to rest', (tester) async {
      final s = await services(grader: FakeGrader(even: 0.97));
      await s.setSetting(RewardKeys.reward, due());
      await s.setSetting(SettingKeys.autoAdvance, false);
      await write(tester, s);
      await tester.pump(const Duration(seconds: 2));
      await expectIdle(tester, 'after the effect');
      s.dispose();
    });

    testWidgets('"shine" is a line on the eye page', (tester) async {
      final s = await services();
      await pumpReal(tester, const Size(1180, 820), s);
      await openTab(tester, 'practice-eye');
      await tester.tap(find.byKey(const Key('setting-shine-box')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(s.profile.settings[RewardKeys.shine], false);
      s.dispose();
    });
  });

  group('the thermometer', () {
    test('is the mean of the best ten and never falls', () {
      const c = RewardConfig();
      expect(withBest([for (var i = 0; i < c.bestKept; i++) 0.8], 0.5), everyElement(0.8));
      final full = withBest([for (var i = 0; i < c.bestKept; i++) 0.8], 0.9);
      expect((full.length, full.first, full.last), (c.bestKept, 0.9, 0.8));

      final random = math.Random(4);
      var best = <double>[];
      var last = 0.0;
      for (var i = 0; i < 200; i++) {
        best = withBest(best, random.nextDouble());
        final mean = best.reduce((a, b) => a + b) / best.length;
        // Not drawn before the third.
        if (i >= c.shownFrom) expect(mean, greaterThanOrEqualTo(last - 1e-9), reason: 'attempt ${i + 1}');
        last = mean;
      }
    });

    testWidgets('shows a quality from its third time, no number, and what a pen cannot measure', (tester) async {
      final s = await services();
      final r = Rewards(s);
      card(r, facts());
      card(r, facts());
      expect(bestQualitiesOf(s.profile.settings[RewardKeys.thermo], 'cyrl'), isEmpty);
      card(r, facts());
      await pumpReal(tester, const Size(1180, 820), s);
      await openTab(tester, 'progress');
      final rows = find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key! as ValueKey).value}'.startsWith('thermometer-'));
      // Six qualities, the match, and the width no finger gives.
      expect(rows, findsNWidgets(8));
      for (final t in tester.widgetList<Text>(find.descendant(of: rows, matching: find.byType(Text)))) {
        expect(t.data, isNot(matches(r'[0-9%]')));
      }
      expect(
        find.descendant(of: find.byKey(const Key('thermometer-width')), matching: find.textContaining('not measured')),
        findsOneWidget,
      );
      s.dispose();
    });
  });

  testWidgets('a card without a reward has no layer of its own', (tester) async {
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          expect(blingLayer(context, geometry(_Ink([])), MockPractice()), isNull);
          return const SizedBox();
        },
      ),
    );
  });

  group('a whole word', () {
    AttemptFacts word({double form = 0.95, double match = 0.95, bool mayShine = true, bool firstTry = true, P2 off = const P2(0, 0), bool measured = true}) => AttemptFacts(
      assessment: Assessment(
        legible: true,
        scores: Stage0Scores(shape: .9, proportion: .9, position: .9, coverage: .9, extraInk: 0, match: match),
        feedbackKeys: const [],
        detail: AssessmentDetail(home: const Bounds(0, 0, 10, 10), footY: 10, marks: [MarkPlace(const P2(0, 0), const P2(0, 0), off)]),
      ),
      script: 'arab',
      itemKey: 'arab:x',
      text: 'باب',
      isWord: true,
      square: false,
      strokes: 4,
      firstTry: firstTry,
      reached: HintStep.blank,
      recall: true,
      state: MasteryState.learning,
      mayShine: mayShine,
      wordQuality: measured ? QualityResult(features: const {}, scores: {for (final k in const ['size', 'aspect', 'baseline']) k: form}, beauty: form, feedbackKeys: const []) : null,
    );

    test('is a woah when its form is fine, and the last one is long ago', () {
      expect(levelOf(word()), RewardLevel.woah);
      expect(levelOf(word(mayShine: false)), RewardLevel.good);
      expect(levelOf(word(firstTry: false)), RewardLevel.good);
      expect(levelOf(word(form: 0.85, match: 0.91)), RewardLevel.good);
    });

    test('and no more than right when it is plain, or its dots are astray', () {
      expect(levelOf(word(form: 0.7)), RewardLevel.pass);
      expect(levelOf(word(match: 0.8)), RewardLevel.pass);
      expect(levelOf(word(measured: false)), RewardLevel.pass);
      expect(levelOf(word(off: const P2(0, 0.3))), RewardLevel.pass);
    });
  });

  test('nothing the learner reads counts or races', () {
    final said = RegExp('''('[^']*'|"[^"]*")''');
    final banned = RegExp(r'\b(badges?|streaks?|points|countdown)\b', caseSensitive: false);
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      for (final line in f.readAsLinesSync()) {
        final code = line.trimLeft();
        if (code.startsWith('//') || code.startsWith('import') || code.startsWith('export')) continue;
        for (final m in said.allMatches(code)) {
          expect(m[0], isNot(matches(banned)), reason: f.path);
        }
      }
    }
  });
}

/// What [paint] draws on [ground], 190 px square, as RGBA.
Future<List<int>> _pixels(void Function(Canvas c) paint, Color ground) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..drawColor(ground, BlendMode.src);
  paint(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(190, 190);
  final data = await image.toByteData();
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

/// The mean luminance (0..1) of every 5 px square.
List<double> _blocks(List<int> p) => [
  for (var by = 0; by < 38; by++)
    for (var bx = 0; bx < 38; bx++)
      [
            for (var y = by * 5; y < by * 5 + 5; y++)
              for (var x = bx * 5; x < bx * 5 + 5; x++)
                () {
                  final i = (y * 190 + x) * 4;
                  return (0.2126 * p[i] + 0.7152 * p[i + 1] + 0.0722 * p[i + 2]) / 255;
                }(),
          ].reduce((a, b) => a + b) /
          25,
];

/// How often [values] turns round, counting only moves of a tenth.
int _turns(List<double> values) {
  var turns = 0, way = 0;
  var far = values.first;
  for (final v in values) {
    final up = v > far;
    if (way == 0) {
      if ((v - values.first).abs() >= 0.1) {
        way = up ? 1 : -1;
        far = v;
      }
    } else if (way > 0 ? v > far : v < far) {
      far = v;
    } else if ((v - far).abs() >= 0.1) {
      turns++;
      way = -way;
      far = v;
    }
  }
  return turns;
}
