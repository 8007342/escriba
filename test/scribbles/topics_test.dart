import 'dart:io';

import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/scribbles/items.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import 'scribble_helpers.dart';

void main() {
  setUpAll(testCatalog);

  Future<RealLanguages> learning(List<String> tracks) async =>
      RealLanguages(await testServices(profile: calibratedProfile(targets: tracks)));

  test('a topic is listed only where it leads somewhere', () async {
    final ru = await learning(['cyrl']);
    expect(ru.interests, hasLength(22));
    expect(ru.interests.map((i) => i.id), isNot(contains('chemistry')));
    expect(ru.topicsNote, 'chemistry, physics and 8 more: so far in English, Spanish, French, Japanese, Arabic, Hebrew, Korean');
    final both = await learning(['cyrl', 'latn-es']);
    expect(both.interests, hasLength(32));
    expect(both.topicsNote, isNotNull);
    expect((await learning(['latn-es'])).topicsNote, isNull);
    expect((await learning([])).interests, hasLength(32), reason: 'nothing learned: nothing hidden');
  });

  test('"all topics" ticks the listed ones and keeps the hidden ones', () async {
    final v = await learning(['cyrl', 'latn-es']);
    v.selectAllTopics();
    expect(v.interests.every((i) => i.selected), isTrue);
    v.setLearning('es', false);
    v.setInterest('food', false);
    v.selectAllTopics();
    expect(v.s.profile.interests, containsAll(['food', 'chemistry']));
  });

  test('a topic is passed over in a language that lacks it', () async {
    final v = await learning(['cyrl']);
    List<String> words() => [for (final w in v.s.wordsFor('cyrl').take(80)) w.item.id];
    v.s.updateProfile(v.s.profile.copyWith(interests: const []));
    final none = words();
    v.s.updateProfile(v.s.profile.copyWith(interests: const ['chemistry']));
    expect(words(), none);
  });

  test('most sentences count for something the app teaches', () async {
    final s = await testServices(profile: calibratedProfile(targets: ['latn-es', 'jpan']));
    for (final (lang, track) in const [('es', 'latn-es'), ('ja', 'jpan')]) {
      final keys = {
        for (final i in s.itemsFor(track)) i.stateKey,
        for (final w in s.wordsFor(track)) w.item.stateKey,
      };
      final named = [for (final x in loadShippedSentences(lang)) if (x.item != null) x];
      final found = named.where((x) => scribbleItemKey(x, track, keys.contains) != null).length;
      // ignore: avoid_print
      print('$lang: $found of ${named.length}');
      // Japanese asks for many words in kana that are taught in kanji.
      expect(found / named.length, greaterThan(lang == 'ja' ? 0.5 : 0.75));
    }
  });

  test('the index names the languages and their tracks', () async {
    final index = ScribbleIndex.parse(readScribbles('index.json'));
    expect(index.languages.keys, unorderedEquals(scribbleLangs));
    expect(index.ofTrack('cyrl'), isNull);
    final s = await testServices();
    for (final e in index.languages.entries) {
      expect(s.catalog.track(e.value.track), isNotNull, reason: e.key);
      expect({for (final x in loadShippedSentences(e.key)) x.sentence}, hasLength(e.value.sentences));
      expect(File('assets/scribbles/${e.key}.json').existsSync(), isTrue);
    }
    expect(index.topicsFor(['es']), contains('business'));
  });
}
