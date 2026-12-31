import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/bootstrap.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/storage/storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(testCatalog);

  group('adapters', () {
    test('shared Han items share one state key; Traditional variants wait for Simplified', () async {
      final cat = await testCatalog();
      final hans = learningItemsFor(cat, 'hans');
      final hant = learningItemsFor(cat, 'hant');
      final ren = hans.firstWhere((i) => i.id == 'hans.u4eba');
      final renT = hant.firstWhere((i) => i.id == 'hant.u4eba');
      expect(ren.stateKey, renT.stateKey);
      expect(ren.stateKey, 'han.u4eba');
      final xueT = hant.where((i) => i.variantOf != null).toList();
      expect(xueT, isNotEmpty);
      expect(hans.map((i) => i.id), contains(xueT.first.variantOf));
    });

    test('jpan keeps hiragana before katakana before kanji', () async {
      final items = learningItemsFor(await testCatalog(), 'jpan');
      final sorted = [...items]..sort((a, b) => a.order.compareTo(b.order));
      expect(sorted.first.id, startsWith('hira.'));
      expect(sorted.last.id, startsWith('jpan-kanji.'));
    });
  });

  group('8.1 languages', () {
    test('deselecting a target removes it from planning but keeps its progress', () async {
      final s = await testServices(profile: calibratedProfile());
      final arabItem = s.itemsFor('arab').first;
      final st = learning.ItemState(key: arabItem.stateKey);
      await s.saveState(st);
      final langs = RealLanguages(s);
      expect(langs.rows.firstWhere((o) => o.tag == 'ar').learning, isTrue);

      langs.setLearning('ar', false);
      await pumpEventQueue();
      expect(s.targets, isNot(contains('arab')));
      expect(langs.rows.firstWhere((o) => o.tag == 'ar').learning, isFalse);
      expect((await s.repo.loadProfile()).targetScripts, isNot(contains('arab')));
      expect(await s.repo.itemState(arabItem.stateKey), isNotNull, reason: 'progress kept');

      final practice = PracticeController(s);
      for (var i = 0; i < 12 && practice.plannerCard != null; i++) {
        expect(practice.plannerCard!.script, isNot('arab'));
        practice.next();
      }

      langs.setLearning('ar', true);
      await pumpEventQueue();
      expect(s.targets, contains('arab'));
      expect(s.states[arabItem.stateKey], isNotNull);
    });

    test('interests and known languages persist', () async {
      final s = await testServices();
      final langs = RealLanguages(s);
      expect([for (final r in langs.rows) if (r.understood) r.tag], ['en', 'es', 'fr']);
      expect(langs.interests.where((i) => i.hobby), isNotEmpty);
      expect(langs.interests, hasLength(32), reason: 'every topic but the world words');
      expect(langs.interests.every((i) => i.selected), isTrue);
      langs.setInterest('gardening', false);
      langs.setUnderstood('fr', false);
      await pumpEventQueue();
      final p = await s.repo.loadProfile();
      expect(p.interests, isNot(contains('gardening')));
      expect(p.knownLanguages, ['en', 'es']);
    });
  });

  group('8.2 alphabets', () {
    test('glyph grid coloured by mastery; votes choose the model hand', () async {
      final s = await testServices(profile: calibratedProfile(targets: [...Profile.defaults().targetScripts, 'deva']));
      final a = RealAlphabets(s);
      expect(a.scripts.map((x) => x.id), containsAll(['arab', 'cyrl-ru', 'hira', 'kana', 'jpan-kanji']));
      a.select('cyrl-ru');
      final first = s.catalog.itemsForPack('cyrl-ru').first;
      await s.saveState(
        learning.ItemState(key: first.id, progress: const learning.MasteryProgress(state: learning.MasteryState.acquired)),
      );
      expect(a.glyphs.first.state, MasteryState.acquired);
      expect(a.glyphs.last.state, MasteryState.unseen);

      a.select('deva-hi');
      expect(s.modelStyle('deva').id, 'deva-print');
      a.vote('deva-hand', true);
      await pumpEventQueue();
      expect(s.modelStyle('deva').id, 'deva-hand');
      expect((await s.repo.styleVotes())['deva-hand'], 1);
      expect(a.styles.firstWhere((x) => x.id == 'deva-hand').vote, isTrue);
      a.vote('deva-hand', null);
      await pumpEventQueue();
      expect(s.modelStyle('deva').id, 'deva-print');
    });
  });

  group('8.3 progress and settings', () {
    test('state counts and the tier map', () async {
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl', 'arab']));
      final group = s.catalog.teachingGroups('cyrl').first;
      for (final id in group.itemIds) {
        await s.saveState(
          learning.ItemState(key: id, progress: const learning.MasteryProgress(state: learning.MasteryState.acquired)),
        );
      }
      final p = RealProgress(s);
      final cyr = p.scripts.first;
      expect(cyr.counts[MasteryState.acquired], group.itemIds.length);
      expect(cyr.total, s.catalog.itemsForScript('cyrl').length);
      expect(p.tierScriptName, 'Cyrillic');
      final tiers = p.tiers;
      expect(tiers, hasLength(12));
      expect(tiers[3].unlocked, isTrue, reason: 'words unlock at 80% of the first group');
      expect(tiers[6].unlocked, isFalse);
      expect(tiers[6].hint, contains('speed'));
    });

    test('settings: toggles persist, touch toggle reaches the ink, erase', () async {
      final s = await testServices(profile: calibratedProfile());
      final settings = RealSettings(s);
      final practice = PracticeController(s);
      expect(practice.inkFor(PracticeSlot.target).allowTouch, isTrue);
      settings.touchWriting = false;
      expect(settings.calligraphyFeedback, isTrue, reason: 'on by default');
      settings.calligraphyFeedback = false;
      await pumpEventQueue();
      expect(practice.inkFor(PracticeSlot.target).allowTouch, isFalse);
      expect(practice.inkFor(PracticeSlot.known).allowTouch, isFalse);
      expect((await s.repo.loadProfile()).settings['calligraphyFeedback'], isFalse);
      expect(settings.baseline, '40 letters/min');

      s.handReader.learnPace(3);
      await s.saveHandReader();
      expect(settings.baseline, isNot('40 letters/min'), reason: 'the pace follows the writing');
      final before = practice.plannerCard;

      settings.eraseAll();
      await pumpEventQueue();
      expect(await s.repo.hasProfile(), isFalse);
      expect(s.profile, Profile.defaults());
      expect(settings.baseline, '30 letters/min', reason: 'a usual pace, until they write');
      expect(s.handReader.seen, 0);
      expect(practice.plannerCard, isNotNull);
      expect(practice.plannerCard, isNot(same(before)), reason: 'practice starts anew');
      expect(settings.attributions.map((a) => a.work), containsAll(['Amiri', 'KanjiVG stroke data']));
      expect(settings.attributions.length, greaterThan(bundledAttributions.length + 5));
    });

    test('startup falls back to memory when IndexedDB will not open', () async {
      final (repo, persistent) = await openRepository(() => throw StateError('no IndexedDB'));
      expect(repo, isA<MemoryRepository>());
      expect(persistent, isFalse);
      final (repo2, persistent2) = await openRepository(MemoryRepository.new);
      expect(persistent2, isTrue);
      expect(await repo2.hasProfile(), isFalse);
    });

    test('memory fallback is reported', () async {
      final s = await testServices(persistent: false);
      expect(RealSettings(s).storageNote, isNotNull);
    });
  });

  group('7.5 starter exercises', () {
    test('a session starts for each default target script', () async {
      final s = await testServices(profile: calibratedProfile());
      final practice = PracticeController(s);
      for (final script in ['arab', 'cyrl', 'jpan', 'hebr', 'deva', 'hans', 'hant', 'hang']) {
        practice.allLanguages();
        practice.toggleLanguage(script);
        final c = practice.plannerCard;
        expect(c, isNotNull, reason: script);
        expect(c!.script, script);
        final card = practice.card!;
        expect(card.target.glyph, isNotEmpty);
        expect(card.known.scriptCode, 'Latn');
        expect(card.known.names, hasLength(3), reason: 'en/fr/es names');
        expect(card.target.name, isNotEmpty, reason: script);
      }
      practice.allLanguages();
      practice.toggleLanguage('jpan');
      expect(practice.card!.target.scriptCode, 'Hira');
      expect(practice.card!.target.squareCell, isTrue);
    });
  });
}
