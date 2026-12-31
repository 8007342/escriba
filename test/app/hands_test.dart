// Two ways of writing a script, side by side (writing-hands spec): the hand
// asked is shown and graded, switching costs nothing, the right letter in the
// other hand is not a mistake, and words are read in cursive too.
import 'dart:io';

import 'package:escriba/app/app.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show finishFlip, loadScriptFonts, loadUiFonts;
import 'app_helpers.dart';

/// Every attempt is the right letter in the hand it was not asked in; words
/// are legible only in [wordsIn].
class _OtherHandGrader extends FakeGrader {
  _OtherHandGrader(this.other, {this.wordsIn});
  final String? other;
  final String? wordsIn;
  final styles = <String>[];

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
  }) async {
    styles.add(styleKey!);
    if (glyph.length > 1) {
      legible = styleKey == wordsIn;
      return super.grade(strokes: strokes, frame: frame, glyph: glyph, style: style, styleKey: styleKey);
    }
    return Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: const [], otherHand: other);
  }
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  final long = DateTime.now().subtract(const Duration(hours: 3));
  learning.ItemState acquired(String key) => learning.ItemState.placed(key, long,
      score: 0.9, scheduler: learning.ReviewScheduler(enableFuzzing: false));

  /// A learner who knows [n] letters of [script] in its first hand and
  /// [cursive] of them in the second.
  Future<AppServices> learner(String script, int n, {int cursive = 0, FakeGrader? grader}) async {
    final s = await testServices(grader: grader, profile: calibratedProfile(targets: [script]));
    final hand = ScriptInfo.of(script).secondHand;
    for (final (i, it) in s.itemsFor(script).take(n).indexed) {
      await s.saveState(acquired(it.stateKey));
      if (hand != null && i < cursive) await s.saveState(acquired('${it.stateKey}@${hand.id}'));
    }
    return s;
  }

  /// Goes on writing legibly until [want] accepts the card.
  learning.Card until(PracticeController p, bool Function(learning.Card c) want) {
    for (var i = 0; i < 90; i++) {
      final c = p.plannerCard;
      if (c == null) {
        p.anotherRound();
        continue;
      }
      if (want(c)) return c;
      p.recordForTest(c, legible: true);
    }
    fail('no such card');
  }

  Map<String, String> stored(AppServices s) => {for (final e in s.states.entries) e.key: '${e.value.toJson()}'};

  group('the scripts', () {
    test('Hebrew and Russian have a second hand, the others one', () {
      expect(ScriptInfo.of('hebr').secondHand!.id, 'hebr-cursive');
      expect(ScriptInfo.of('cyrl').secondHand!.id, 'cyrl-cursive');
      for (final id in ['arab', 'latn', 'latn-en', 'deva', 'hans', 'jpan', 'hang']) {
        expect(ScriptInfo.of(id).secondHand, isNull, reason: id);
      }
    });

    test('every letter has exactly one shape class', () async {
      final s = await testServices();
      for (final (script, n) in [('hebr', 27), ('cyrl', 33)]) {
        final h = ScriptInfo.of(script).secondHand!;
        final all = '${h.same}${h.near}${h.fresh}'.split('');
        expect(all.toSet().length, all.length, reason: 'no letter twice');
        expect(s.handSpec(script)!.shapes.length, n, reason: script);
        expect(h.sample.split('').every(h.fresh.contains), isTrue);
      }
    });

    test('thumbs pick a model, never the hand, and an old vote is harmless', () async {
      final s = await testServices();
      await s.voteStyle('cyrl-hand', true);
      await s.voteStyle('cyrl-cursive', true);
      expect(s.modelStyle('cyrl').id, 'cyrl-print');
      expect(s.modelStyle('cyrl', hand: 'cyrl-cursive').fontFamily, ScriptFontFamilies.marckScript);
    });
  });

  test('the grader is told of the hand not asked, both ways', () async {
    final s = await testServices();
    final asCursive = s.otherHandsOf('cyrl-print', 'т', 100).single;
    expect(asCursive.id, 'cyrl-cursive');
    expect(asCursive.style.fontFamily, ScriptFontFamilies.marckScript);
    final asPrint = s.otherHandsOf('cyrl-cursive', 'т', 100).single;
    expect(asPrint.id, 'cyrl-print');
    expect(s.otherHandsOf('hebr-block', 'א', 100).single.id, 'hebr-cursive');
    for (final (style, letter) in [('arab-naskh', 'ب'), ('latn-print', 'a'), ('hebr-block', 'אָ'), (null, 'т')]) {
      expect(s.otherHandsOf(style, letter, 100), isEmpty, reason: '$style');
    }
  });

  group('the card', () {
    test('a cursive letter is shown, graded and stored in cursive', () async {
      final g = _OtherHandGrader(null);
      final s = await learner('cyrl', 12, grader: g);
      final p = PracticeController(s);
      final c = until(p, (c) => c.hand != null && !c.isWord);
      expect(p.card!.target.modelFontFamily, ScriptFontFamilies.marckScript);
      expect(p.card!.target.promptFont, ScriptFontFamilies.marckScript);
      expect(p.card!.hand!.name, 'cursive');
      expect(p.card!.target.glyph.split('').any(p.card!.hand!.sample.contains), isFalse, reason: 'the tag gives nothing away');
      final before = s.states[c.itemId]?.toJson().toString();
      p.recordForTest(c, legible: true);
      expect(s.states.keys, contains('${c.itemId}@cyrl-cursive'));
      expect(s.states[c.itemId]?.toJson().toString(), before);
    });

    test('one hand: no tag, no switch', () async {
      final p = PracticeController(await learner('arab', 12));
      expect(p.card!.hand, isNull);
      expect(p.canSwitchHand, isFalse);
      final few = PracticeController(await learner('cyrl', 3));
      expect(few.card!.hand, isNull, reason: 'not open yet');
    });

    test('paused: no cursive, and what was learned is kept', () async {
      final s = await learner('cyrl', 12, cursive: 4);
      await s.setHandChoice('cyrl', HandChoice.paused);
      final p = PracticeController(s);
      for (var i = 0; i < 25 && p.plannerCard != null; i++) {
        expect(p.plannerCard!.hand, isNull);
        expect(p.plannerCard!.reads, isNull);
        p.recordForTest(p.plannerCard!, legible: true);
      }
      expect(s.states.keys.where((k) => k.contains('@')).length, 4);
    });
  });

  testWidgets('switching keeps the ink and records nothing', (tester) async {
    final s = await learner('cyrl', 12);
    final p = (await pumpReal(tester, const Size(390, 844), s)).practice as PracticeController;
    while (!p.canSwitchHand) {
      p.recordForTest(p.plannerCard!, legible: true);
    }
    await tester.pump();
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero, ms: 10);
    final ink = p.inkFor(PracticeSlot.target).inkStrokes.length;
    expect(ink, 1);
    final before = stored(s), done = p.done, id = p.plannerCard!.itemId;
    final was = p.plannerCard!.hand;
    for (var i = 1; i <= 10; i++) {
      await tester.tap(find.byKey(const Key('hand-tag')));
      await tester.pump();
      expect(p.plannerCard!.hand == was, i.isEven);
      expect(p.plannerCard!.itemId, id);
    }
    expect(p.inkFor(PracticeSlot.target).inkStrokes.length, ink);
    expect(stored(s), before);
    expect(p.done, done);
    expect(await s.repo.attempts(), isEmpty);
    p.resetInk();
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the right letter in the other hand: said kindly, nothing recorded', (tester) async {
    final s = await learner('cyrl', 12, grader: _OtherHandGrader('cyrl-cursive'));
    final p = (await pumpReal(tester, const Size(390, 844), s)).practice as PracticeController;
    while (p.plannerCard!.hand != null || p.plannerCard!.isWord || !p.canSwitchHand) {
      p.recordForTest(p.plannerCard!, legible: true);
    }
    await tester.pump();
    final before = stored(s), id = p.plannerCard!.itemId;
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero, ms: 10);
    await tester.tap(find.byKey(const Key('practice-check')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(p.feedback!.verdictTone, FeedbackTone.maybe);
    expect(p.feedback!.verdictWord, 'almost');
    expect(p.feedback!.hints.single.text, 'right letter, in cursive. Here it is in print');
    expect(stored(s), before);
    final attempts = await s.repo.attempts();
    expect(attempts.single.meta['otherHand'], 'cyrl-cursive');
    p.next();
    for (var i = 0; i < 3; i++) {
      expect(p.plannerCard!.itemId, isNot(id));
      p.recordForTest(p.plannerCard!, legible: true);
    }
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a print word answered in cursive is known by grading it there', (tester) async {
    final g = _OtherHandGrader(null, wordsIn: 'cyrl-cursive');
    final s = await learner('cyrl', 33, cursive: 33, grader: g);
    final p = (await pumpReal(tester, const Size(390, 844), s)).practice as PracticeController;
    until(p, (c) => c.isWord && c.hand == null && c.reads == null);
    await tester.pump();
    final before = stored(s);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero, ms: 10);
    await tester.tap(find.byKey(const Key('practice-check')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(g.styles, ['cyrl-print', 'cyrl-cursive']);
    expect(p.feedback!.hints.single.text, startsWith('right word, in cursive'));
    expect(stored(s), before);
    await tester.pump(const Duration(seconds: 5));
  });

  group('reading', () {
    Future<(AppServices, PracticeController)> reading() async {
      final s = await learner('cyrl', 33, cursive: 33);
      final p = PracticeController(s);
      until(p, (c) => c.reads != null);
      return (s, p);
    }

    test('the word is in cursive, its answer is not told, the box asks for print', () async {
      final (_, p) = await reading();
      final card = p.card!;
      expect(card.isReading, isTrue);
      expect(card.target.promptFont, ScriptFontFamilies.marckScript);
      expect(card.target.modelFontFamily, ScriptFontFamilies.notoSans);
      expect(card.knownReference, KnownReferenceMode.none);
      expect(card.enrichment, isNull);
      expect(p.canSwitchHand, isFalse);
    });

    test('"I can\'t read it" shows the answer and brings it back soon', () async {
      final (s, p) = await reading();
      final id = p.plannerCard!.itemId;
      final ladder = s.states[id]?.progress.toJson().toString();
      p.cannotRead();
      expect(p.feedback!.verdictTone, FeedbackTone.maybe);
      final st = s.states[id] ?? learning.ItemState(key: id);
      expect(st.facetCard('reading@cyrl-cursive')!.due.difference(DateTime.now()).inDays, lessThan(2));
      if (ladder != null) expect(st.progress.toJson().toString(), ladder);
      p.next();
      expect(p.feedback, isNull);
      expect(p.plannerCard!.itemId, isNot(id));
    });
  });

  test('progress: a line of its own, and the first hand counts as before', () async {
    final s = await learner('cyrl', 12);
    final one = realViewModels(s).progress.scripts;
    final tiers = [for (final t in realViewModels(s).progress.tiers) t.unlocked];
    final s2 = await learner('cyrl', 12, cursive: 5);
    final two = realViewModels(s2).progress.scripts;
    expect(one, hasLength(1));
    expect(two, hasLength(2));
    expect(two.first.counts, one.first.counts);
    expect(two.first.total, one.first.total);
    expect(two.last.name, endsWith(', cursive'));
    expect(two.last.total, 33);
    expect([for (final t in realViewModels(s2).progress.tiers) t.unlocked], tiers);
  });

  test('both cursive fonts are credited', () async {
    final names = [for (final a in realViewModels(await testServices()).settings.attributions) '${a.work} ${a.licence}'];
    expect(names, contains('Gveret Levin SIL OFL 1.1'));
    expect(names, contains('Marck Script SIL OFL 1.1'));
  });

  // Set HANDS_SHOTS to a folder to look at the pages.
  final shots = Platform.environment['HANDS_SHOTS'];
  Future<void> shot(String name) async {
    if (shots != null) await expectLater(find.byType(EscribaApp), matchesGoldenFile('$shots/$name.png'));
  }

  for (final size in const [Size(360, 640), Size(640, 360), Size(1180, 820)]) {
    final at = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('the pages fit at $at', (tester) async {
      for (final script in ['cyrl', 'hebr']) {
        final n = script == 'cyrl' ? 33 : 27;
        final s = await learner(script, n, cursive: n);
        // A few letters still to learn in cursive.
        for (final it in s.itemsFor(script).where((i) => 'дтבא'.contains(s.catalog.item(i.id)!.glyph))) {
          s.states.remove('${it.stateKey}@${ScriptInfo.of(script).secondHand!.id}');
        }
        final vms = await pumpReal(tester, size, s);
        final p = vms.practice as PracticeController;
        // The box starts at the same corner on every card.
        Offset corner() {
          final f = p.inkFor(PracticeSlot.target).frame!;
          return tester.getTopLeft(find.byType(InkSurface)) + Offset(f.left, f.top);
        }

        final box = corner();
        for (final (name, want) in <(String, bool Function(learning.Card))>[
          ('letter', (c) => c.hand != null && !c.isWord && c.assistance != learning.Assistance.recall),
          ('word', (c) => c.hand != null && c.isWord),
          ('reading', (c) => c.reads != null),
        ]) {
          until(p, want);
          await tester.pump(const Duration(milliseconds: 100));
          final tag = tester.getRect(find.byKey(const Key('hand-tag')));
          expect(tag.width, greaterThanOrEqualTo(44));
          expect(tag.right, lessThanOrEqualTo(size.width));
          expect(tag.overlaps(tester.getRect(find.byType(InkSurface))), isFalse);
          if (name == 'letter') {
            expect(find.byKey(const Key('hand-twin')), findsOneWidget);
          }
          if (name == 'reading') {
            // Waiting gives nothing away.
            await tester.pump(const Duration(seconds: 6));
            expect(p.feedback, isNull);
            expect(find.byKey(const Key('practice-cannot-read')), findsOneWidget);
          }
          expect(corner(), box, reason: 'the box stays');
          expect(tester.takeException(), isNull);
          await shot('$script-$name-$at');
        }
        await tester.tap(find.byKey(const Key('practice-cannot-read')));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const Key('practice-next')), findsOneWidget);
        expect(find.byKey(const Key('hand-twin')), findsOneWidget, reason: 'the word in the hand they know');
        await shot('$script-answer-$at');
        await tester.tap(find.byKey(const Key('tab-alphabets')));
        await finishFlip(tester);
        expect(find.byKey(const Key('hands-status')), findsOneWidget);
        await shot('$script-alphabets-$at');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      }
    });
  }
}
