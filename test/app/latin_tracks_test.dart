// English, French and Spanish as languages to learn, and the language of
// every explanation (openspec change language-pairs-and-latin).
import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart' show KnownReferenceMode;
import 'package:escriba/audio/audio.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

Future<AppServices> speaking(List<String> known, List<String> targets, {bool placed = true}) => testServices(
  profile: calibratedProfile(targets: targets).copyWith(knownLanguages: known),
  placed: placed,
);

learning.Card card(String script, String id, {bool word = false, learning.Assistance level = learning.Assistance.copy}) =>
    learning.Card(itemId: id, script: script, assistance: level, isNew: false, isReview: false, isWord: word);

void main() {
  late Catalog cat;
  List<WordEntry> words(String t) => wordEntriesFor(cat, t, learningItemsFor(cat, t));
  setUpAll(() async {
    await loadUiFonts();
    cat = await testCatalog();
  });

  group('letters', () {
    test('one state per letter, an id per track', () {
      final fr = learningItemsFor(cat, 'latn-fr');
      expect(fr, hasLength(42));
      expect(fr.first.id, 'latn-fr.c', reason: 'by how the pen moves, not by the alphabet');
      expect(fr.first.stateKey, 'latin.c');
      expect(learningItemsFor(cat, 'latn-en'), hasLength(26));
      expect(learningItemsFor(cat, 'latn-es'), hasLength(33));
      expect(fr.every((i) => i.teachingGroup != null), isTrue);
    });

    test('a letter introduced in English is not new again in French', () async {
      final s = await speaking(['ar'], ['latn-en', 'latn-fr']);
      final planner = learning.SessionPlanner(
        itemsByScript: {for (final t in s.targets) t: s.itemsFor(t)},
        targets: s.targets,
        states: const {},
        config: const learning.PacingConfig(asksNewScripts: false, silentProbeAfter: 1000),
        baseline: s.baseline!,
        now: s.clock,
      );
      final introduced = <String>[];
      for (var i = 0; i < 60; i++) {
        final c = planner.next();
        if (c == null) break;
        final key = 'latin.${c.itemId.split('.').last}';
        if (c.isNew) introduced.add(key);
        planner.recordOutcome(learning.AttemptOutcome(
          itemId: c.itemId, script: c.script, level: c.assistance, legible: true, shapeScore: .9,
          duration: const Duration(seconds: 1), at: DateTime(2026, 1, 1, 0, 0, i)));
      }
      expect(introduced, isNotEmpty);
      expect(introduced.toSet(), hasLength(introduced.length), reason: '$introduced');
      expect(planner.states.keys.every((k) => k.startsWith('latin.')), isTrue);
    });
  });

  group('words', () {
    test('come from the topics in the language itself', () {
      final counts = {for (final t in ['latn-en', 'latn-fr', 'latn-es']) t: words(t)};
      for (final e in counts.entries) {
        expect(e.value.length, greaterThanOrEqualTo(180), reason: e.key);
        expect([for (final w in e.value) if (w.text.runes.length < 2 || w.text.runes.length > 7 || w.text.contains(' ')) w.text], isEmpty);
      }
      expect(counts['latn-en']!.map((w) => w.text), containsAll(['eat', 'mother']));
      expect(counts['latn-fr']!.map((w) => w.text), contains('mère'));
      expect(counts['latn-es']!.map((w) => w.text), contains('madre'));
      expect(counts['latn-en']!.firstWhere((w) => w.text == 'eat').item.id, 'word.latn-en.eat');
    });

    test('spelled alike in two languages stay two words', () {
      final en = {for (final w in words('latn-en')) w.text: w.item.id};
      final es = {for (final w in words('latn-es')) w.text: w.item.id};
      final both = en.keys.toSet().intersection(es.keys.toSet());
      expect(both, isNotEmpty);
      for (final t in both) {
        expect(en[t], isNot(es[t]));
      }
    });
  });

  group('explanations', () {
    test("a Japanese speaker sees Arabic أم as お母さん", () async {
      final s = await speaking(['ja'], ['arab']);
      final p = PracticeController(s);
      final w = s.wordsFor('arab').firstWhere((w) => w.text == 'أم');
      expect(p.buildWordCard(card('arab', w.item.id, word: true), w).target.exampleMeaning, 'お母さん');
    });

    test('a needed meaning nobody ticked is marked English', () async {
      final s = await speaking(['ko'], ['arab']);
      final p = PracticeController(s);
      final marked = [
        for (final w in s.wordsFor('arab')) p.buildWordCard(card('arab', w.item.id, word: true), w).target.exampleMeaning,
      ].where((m) => RegExp('[a-z]').hasMatch(m));
      expect(marked, isNotEmpty);
      expect(marked.every((m) => m.endsWith('(en)')), isTrue, reason: '$marked');
    });

    test("sound hints exist in en/fr/es only and are not shown to others", () async {
      final s = await speaking(['ja'], ['arab']);
      final hints = cat.item('arab.alef')!.anchors.sound;
      expect(hints, isNotEmpty);
      expect(s.explained(hints, needed: false), isNull);
    });

    test('English-only extras need English', () async {
      Future<(String?, String?)> extras(List<String> known) async {
        final s = await speaking(known, ['arab']);
        final p = PracticeController(s);
        final w = s.wordsFor('arab').firstWhere((w) => w.etymology != null || w.morphology != null);
        await s.saveState(learning.ItemState(key: w.item.id, progress: const learning.MasteryProgress(state: learning.MasteryState.fluent)));
        final e = p.buildWordCard(card('arab', w.item.id, word: true), w).enrichment;
        return (e?.etymology, e?.morphology);
      }

      expect(await extras(['ko']), (null, null));
      expect(await extras(['en']), isNot((null, null)));
    });
  });

  group('the language itself', () {
    test('English to English: sound and model, no translation', () async {
      final s = await speaking(['en'], ['latn-en']);
      final p = PracticeController(s);
      final w = s.wordsFor('latn-en').first;
      final shown = p.buildWordCard(card('latn-en', w.item.id, word: true), w);
      expect(shown.target.exampleMeaning, isEmpty);
      expect(shown.target.transliteration, isEmpty);
      expect(shown.knownReference, KnownReferenceMode.none);
      final recall = p.buildWordCard(card('latn-en', w.item.id, word: true, level: learning.Assistance.recall), w);
      expect(recall.isDictation, isTrue);
      expect(recall.target.exampleMeaning, isEmpty);
    });

    test('a recalled word is spoken when its card opens', () async {
      final speech = StubSpeechService();
      final s = await testServices(
        profile: calibratedProfile(targets: ['latn-en']).copyWith(knownLanguages: ['en']),
        speech: speech,
      );
      final p = PracticeController(s);
      final w = s.wordsFor('latn-en').first;
      p.present(card('latn-en', w.item.id, word: true, level: learning.Assistance.recall));
      await pumpEventQueue();
      expect([for (final r in speech.spoken) r.text], contains(w.text));
    });

    test('French for a Spanish speaker: the meaning in Spanish', () async {
      final s = await speaking(['es'], ['latn-fr']);
      final p = PracticeController(s);
      final w = s.wordsFor('latn-fr').firstWhere((w) => w.text == 'mère');
      final c = p.buildWordCard(card('latn-fr', w.item.id, word: true, level: learning.Assistance.recall), w);
      expect(c.isDictation, isFalse);
      expect(c.target.exampleMeaning, 'madre');
      expect(c.target.scriptName, 'francés');
    });
  });

  test('Alphabets and Progress list the languages being learned', () async {
    final s = await speaking(['en'], ['latn-fr', 'latn-en', 'cyrl']);
    final vms = realViewModels(s);
    expect([for (final x in vms.alphabets.scripts) (x.id, x.name)],
        [('latn-fr', 'French'), ('latn-en', 'English'), ('cyrl-ru', 'Cyrillic')]);
    vms.alphabets.select('latn-fr');
    expect(vms.alphabets.glyphs, hasLength(42));
    final ecute = vms.alphabets.glyphs.firstWhere((g) => g.glyph.toLowerCase() == 'é');
    vms.alphabets.inspectGlyph(ecute.id);
    expect(vms.alphabets.selectedGlyph!.name, isNot(contains('acute')));
    vms.alphabets.practiceInspectedGlyph();
    expect(vms.practice.card!.target.scriptName, 'French');
    expect([for (final x in vms.progress.scripts) (x.name, x.total)].take(2), [('French', 42), ('English', 26)]);
  });
}
