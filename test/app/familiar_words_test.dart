// Words a learner understands on hearing them, found from the languages they
// know (openspec change reads-your-hand).
import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/familiar_words.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_helpers.dart';

void main() {
  test('likeness of the same word in two languages', () {
    expect(familiarityOf('muzyka', ['music']), greaterThanOrEqualTo(0.6));
    expect(familiarityOf('muzyka', ['música']), greaterThan(familiarityOf('muzyka', ['music'])));
    expect(familiarityOf('sukar', ['sukkar']), 1);
    expect(familiarityOf('kôfī', ['coffee']), greaterThanOrEqualTo(0.6));
    expect(familiarityOf('sobaka', ['dog', 'perro']), lessThan(0.4));
    expect(familiarityOf('pisat’', ['to write']), lessThan(0.5));
    expect(familiarityOf('muzyka', const []), 0);
    expect(familiarityOf('', ['a']), 0);
  });

  test('words shared with a known language are found in every script but Chinese', () async {
    final cat = await testCatalog();
    for (final script in ['cyrl', 'arab', 'hebr', 'deva', 'hang', 'jpan', 'latn-es']) {
      final letters = learningItemsFor(cat, script);
      final shared = wordEntriesFor(cat, script, letters, knownLanguages: ['en']).where((w) => w.item.familiarity >= 0.6);
      expect(shared.length, greaterThanOrEqualTo(20), reason: script);
    }
  });

  test('a language known in other letters helps too: Arabic for Hebrew', () async {
    final cat = await testCatalog();
    final letters = learningItemsFor(cat, 'hebr');
    double of(String word, List<String> known) =>
        wordEntriesFor(cat, 'hebr', letters, knownLanguages: known).firstWhere((w) => w.text == word).item.familiarity;
    expect(of('סוכר', ['ar']), greaterThanOrEqualTo(0.6));
    expect(of('כלב', ['ar']), greaterThan(of('כלב', ['en'])));
  });

  test('the world words are for everyone and are no interest to choose', () async {
    final s = await testServices();
    expect(RealLanguages(s).interests.map((i) => i.id), isNot(contains(worldWords)));
    expect(s.wordsFor('cyrl').map((w) => w.text), containsAll(['такси', 'кофе', 'банан']));
  });
}
