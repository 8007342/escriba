// More words, sooner (openspec/changes/r3-variety).
import 'dart:io';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/practice_variety.dart';
import 'package:escriba/app/sentence_words.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/learning/learning.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';
import 'variety_sim.dart';

void main() {
  late Catalog cat;
  setUpAll(() async => cat = await Catalog.load((f) => File('assets/content/$f').readAsString()));

  final start = DateTime(2026, 12, 1, 9);
  final letters = [for (var i = 0; i < 10; i++) item('l$i', 'cyrl', order: i, group: 'g${i ~/ 5}')];
  LearningItem word(String id, List<int> of, {int order = 1000}) =>
      LearningItem(id: id, script: 'cyrl', strokeCount: 4, order: order, components: [for (final i in of) 'l$i'], text: id);
  // Every pair of the first five letters.
  final pairs = [
    for (var a = 0; a < 5; a++)
      for (var b = 0; b < 5; b++)
        if (a != b) word('w$a$b', [a, b], order: 1000 + 5 * a + b),
  ];

  SessionPlanner planner(Clock clock, Map<String, ItemState> states,
          {List<LearningItem>? words, String session = 's1', PracticeMode mode = PracticeMode.mix, LearnerProfile profile = LearnerProfile.adult}) =>
      SessionPlanner(
        itemsByScript: {'cyrl': letters},
        wordsByScript: {'cyrl': words ?? pairs},
        states: states,
        targets: const ['cyrl'],
        baseline: baseline,
        config: guided,
        now: clock.now,
        sessionId: session,
        scheduler: testScheduler(),
        reader: HandReader(),
        profile: profile,
        focus: PracticeFocus(mode: mode),
      );
  ItemState met(String key) {
    final st = applyAll(ItemState(key: key), [
        rec(Assistance.trace, start.subtract(const Duration(days: 1)), session: 'old'),
        rec(Assistance.recall, start.subtract(const Duration(days: 1)), session: 'old'),
      ]);
    return st.withProgress(st.progress.straightToRecall()).copyWith(met: true);
  }
  Map<String, ItemState> known(int n) => {for (final l in letters.take(n)) l.stateKey: met(l.stateKey)};
  void answer(SessionPlanner p, Clock clock, Card c, {bool legible = true, List<bool>? each}) {
    clock.advance(const Duration(seconds: 20));
    p.recordOutcome(AttemptOutcome(
        itemId: c.itemId, script: c.script, level: c.assistance, legible: legible, shapeScore: 0.85,
        duration: const Duration(milliseconds: 1500), at: clock.t, letters: each));
  }

  test('letters met are practised in words, another word each time', () {
    final clock = Clock(start), p = planner(clock, known(5));
    final words = <String>[];
    for (var i = 0; i < 20; i++) {
      final c = p.next()!;
      if (c.isWord) words.add(c.itemId);
      answer(p, clock, c);
    }
    expect(words.length, greaterThanOrEqualTo(5));
    expect(words.toSet(), hasLength(words.length));
    expect(words.length, lessThanOrEqualTo(12), reason: 'letters alone stay');
    // The words counted for their letters.
    expect(letters.take(5).where((l) => p.states[l.stateKey]!.state.isAcquiredOrBetter), isNotEmpty);
  });

  test('in "letters" they are asked alone, and a child keeps the letters', () {
    final clock = Clock(start), p = planner(clock, known(5), mode: PracticeMode.letters);
    final child = planner(clock, known(2), profile: LearnerProfile.child);
    for (var i = 0; i < 15; i++) {
      final c = p.next()!;
      expect(c.isWord, isFalse);
      answer(p, clock, c);
      final k = child.next()!;
      expect(k.isWord && k.assistance == Assistance.copy, isFalse);
      answer(child, clock, k);
    }
  });

  test('a letter missed in a word is asked alone', () {
    final clock = Clock(start), p = planner(clock, known(5));
    Card c;
    do {
      c = p.next()!;
      if (!c.isWord) answer(p, clock, c);
    } while (!c.isWord);
    final missed = pairs.firstWhere((w) => w.id == c.itemId).components.first;
    answer(p, clock, c, legible: false, each: [false, true]);
    final next = <Card>[];
    while (next.length < 12 && !next.any((c) => c.itemId == missed)) {
      next.add(p.next()!);
      answer(p, clock, next.last);
    }
    expect(next.any((c) => c.itemId == missed), isTrue);
  });

  test('a word rests until tomorrow and is then learned; only afterwards is it scheduled', () {
    final clock = Clock(start), p = planner(clock, known(5));
    Card c;
    do {
      c = p.next()!;
      answer(p, clock, c);
    } while (!c.isWord);
    expect(p.states[c.itemId]!.state, MasteryState.learning);
    clock.advance(const Duration(days: 1));
    final p2 = planner(clock, p.states, session: 's2');
    p2.nextRequested(Card(itemId: c.itemId, script: 'cyrl', assistance: Assistance.recall, isNew: false, isReview: false, isWord: true));
    answer(p2, clock, p2.issued.last);
    final st = p2.states[c.itemId]!;
    expect(st.state, MasteryState.acquired);
    expect(st.due!.isAfter(clock.t.add(const Duration(hours: 20))), isTrue);
  });

  test('a word that is due is asked', () {
    final clock = Clock(start);
    final due = dueIn(acquiredState('w01', start.subtract(const Duration(days: 9))), start.subtract(const Duration(days: 1)));
    final p = planner(clock, {...known(5), 'w01': due});
    final cards = <Card>[];
    for (var i = 0; i < 6; i++) {
      cards.add(p.next()!);
      answer(p, clock, cards.last);
    }
    expect(cards.where((c) => c.itemId == 'w01' && c.assistance == Assistance.recall), hasLength(1));
  });

  test('with hardly any word to write, one unknown letter comes along, shown, and is not taken for known', () {
    final words = [word('far', [0, 7, 8]), word('near', [0, 1, 3]), word('beyond', [0, 9])];
    final clock = Clock(start), p = planner(clock, known(3), words: words);
    Card? shown;
    for (var i = 0; i < 12 && shown == null; i++) {
      final c = p.next()!;
      if (c.isWord) shown = c;
      answer(p, clock, c);
    }
    expect(shown!.itemId, 'near');
    expect(shown.assistance, Assistance.copy);
    expect(p.states['l3']?.state.isAcquiredOrBetter ?? false, isFalse);
  });

  test('with words enough to write, none asks for an unknown letter', () {
    final words = [...pairs, for (var k = 5; k < 8; k++) for (var a = 0; a < 5; a++) word('u$a$k', [a, k], order: 900)];
    final clock = Clock(start), p = planner(clock, known(5), words: words);
    for (var i = 0; i < 12; i++) {
      final c = p.next()!;
      expect(c.itemId, isNot(startsWith('u')));
      answer(p, clock, c);
    }
  });

  test('a Korean block of known letters can stand in a word', () {
    final blocks = {for (final i in learningItemsFor(cat, 'hang')) cat.item(i.id)!.glyph: i};
    expect(blocks['나']!.madeOf, [blocks['ㄴ']!.stateKey, blocks['ㅏ']!.stateKey]);
    expect(blocks['ㄴ']!.madeOf, isEmpty);
  });

  test('the example word changes from one meeting to the next', () {
    final it = cat.itemsForScript('cyrl').firstWhere((i) => i.examples.length == 4);
    expect({for (var n = 0; n < 4; n++) exampleAt(it, 'Cyrl', n)!.text}, hasLength(4));
    expect(exampleAt(it, 'Cyrl', 4)!.text, exampleAt(it, 'Cyrl', 0)!.text);
  });

  group('words of the Scribbles sentences', () {
    List<SentenceWord> of(String lang, bool sound) =>
        wordsOfSentences(parseSentences(File('assets/scribbles/$lang.json').readAsStringSync()), needsSound: sound);

    test('kana say their sound', () {
      expect(kanaSound('しゅくだい'), 'shukudai');
      expect(kanaSound('ケーキ'), 'kēki');
      expect(kanaSound('きっぷ'), 'kippu');
      expect(kanaSound('まっちゃ'), 'matcha');
      expect(kanaSound('ひこうき'), 'hikōki');
      expect(kanaSound('おもう', verb: true), 'omou');
      expect(kanaSound('上'), isNull);
    });

    test('a meaning is cut to what a phone shows', () {
      expect(shortMeaning('noble, put on (shoes), locked'), 'noble, put on (shoes)');
      expect(shortMeaning('kind, precious (offer, gift)'), 'kind');
      expect(shortMeaning('cat'), 'cat');
      expect(shortMeaning('scissors (rock-paper-scissors)'), isNull);
    });

    test('each has a sound, one word, and a meaning no other word has', () {
      for (final MapEntry(key: script, value: lang) in {'hebr': 'he', 'jpan': 'ja', 'hang': 'ko', 'latn-es': 'es'}.entries) {
        final latin = script.startsWith('latn');
        final more = of(lang, !latin);
        expect(more.length, greaterThan(200));
        for (final w in more) {
          expect(w.text, isNot(contains(' ')));
          expect(w.meanings.values.every((m) => m.isNotEmpty && m.length <= 24), isTrue, reason: '${w.meanings}');
          expect(w.sound.isEmpty, latin, reason: w.text);
        }
        final l = learningItemsFor(cat, script);
        final before = {for (final w in wordEntriesFor(cat, script, l)) w.text};
        final after = wordEntriesFor(cat, script, l, explained: more);
        expect({for (final w in after) w.text}, containsAll(before));
        final added = [for (final w in after) if (!before.contains(w.text)) w.meanings['en']!.toLowerCase()];
        expect(added.toSet(), hasLength(added.length));
      }
    });

    test('words that arrive later are asked, and the others stay', () {
      final clock = Clock(start), p = planner(clock, known(5), words: [pairs.first]);
      p.addWords('cyrl', pairs);
      final cards = <Card>[];
      for (var i = 0; i < 20; i++) {
        cards.add(p.next()!);
        answer(p, clock, cards.last);
      }
      expect({for (final c in cards) if (c.isWord) c.itemId}.length, greaterThanOrEqualTo(5));
    });
  });

  // In brackets: the tables of design.md, before and after.
  test('simulated learners meet more words early, and keep at least as much', () {
    for (final (script, who, early, all, lettersKept, wordsKept) in [
      ('cyrl', average, 21, 180, 29.0, 130.0), // 15 → 23, 160 → 205, 30.5 → 31.2, 96 → 159
      ('hebr', weak, 14, 90, 33.0, 50.0), // 8 → 16, 53 → 104, 35.0 → 35.5, 37 → 64
      ('hang', average, 16, 150, 86.0, 100.0), // 7 → 23, 84 → 190, 88.8 → 98.0, 53 → 126
    ]) {
      final deck = varietyDeck(cat, script);
      final r = [for (var seed = 1; seed <= 4; seed++) practise(deck, who, seed: seed)];
      expect(avg(r.map((v) => v.wordsBy[4])), greaterThanOrEqualTo(early), reason: script);
      expect(avg(r.map((v) => v.words.length)), greaterThanOrEqualTo(all), reason: script);
      expect(avg(r.map((v) => v.lettersKept)), greaterThanOrEqualTo(lettersKept), reason: script);
      expect(avg(r.map((v) => v.wordsKept)), greaterThanOrEqualTo(wordsKept), reason: script);
      expect(r.every((v) => v.withNew / v.wordCards < 0.1 && v.mostNew <= 1), isTrue, reason: script);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  // In brackets: before r3-variety, with its halfway state.
  test('two languages each get their share, and a word they share rests in the other', () {
    for (final (one, two, reads) in varietyPairs) {
      final a = varietyDeck(cat, one, explained: false, understood: [reads]), b = varietyDeck(cat, two, explained: false, understood: [reads]);
      final who = one.startsWith('latn') ? average.writing() : average;
      final r = [for (var seed = 1; seed <= 3; seed++) practise(a, who, also: b, seed: seed)];
      for (final v in r) {
        expect(v.leastShare, greaterThanOrEqualTo(0.25), reason: '$one $two');
        expect(v.cardsOf[two]! / v.cards, inInclusiveRange(0.4, 0.6), reason: '$one $two');
      }
      // French with Italian 53 (12) → 4, Spanish with English 68 (22) → 8.
      expect(avg(r.map((v) => v.twinDay)), lessThanOrEqualTo(14), reason: '$one $two');
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a word written in one language rests in the other until tomorrow', () {
    final clock = Clock(start);
    LearningItem of(LearningItem i, String script) =>
        LearningItem(id: '$script.${i.id}', script: script, strokeCount: 4, order: i.order, components: i.components, text: i.id);
    final latin = {for (final t in ['latn-fr', 'latn-it']) t: [for (final l in letters) item(l.id, t, order: l.order, group: l.teachingGroup)]};
    final words = {for (final t in ['latn-fr', 'latn-it']) t: [for (final w in pairs) of(w, t)]};
    final p = SessionPlanner(
      itemsByScript: latin, wordsByScript: words, states: known(5), targets: const ['latn-fr', 'latn-it'],
      baseline: baseline, config: guided, now: clock.now, sessionId: 's1', scheduler: testScheduler(), reader: HandReader(),
    );
    final seen = <String>[];
    for (var i = 0; i < 30; i++) {
      final c = p.next();
      if (c == null) break;
      if (c.isWord) seen.add(c.itemId.split('.').last);
      answer(p, clock, c);
    }
    expect(seen.length, greaterThan(5));
    expect(seen.toSet(), hasLength(seen.length));
  });
}
