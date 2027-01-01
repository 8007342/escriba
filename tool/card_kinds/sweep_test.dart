// ignore_for_file: invalid_use_of_visible_for_testing_member
// Every prompt a card can give, over all languages: what the learner reads.
//   flutter test --no-pub --dart-define=OUT=<file.tsv> tool/card_kinds/sweep_test.dart
import 'dart:io';

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/card/card_ask.dart';
import 'package:escriba/notebook/pages/card/card_theme.dart';
import 'package:escriba/notebook/pages/card/word_art.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';

void main() {
  const out = String.fromEnvironment('OUT');
  setUpAll(testCatalog);
  testWidgets('sweep', (tester) async {
    final lines = <String>[];
    for (final lang in const String.fromEnvironment('LANGS', defaultValue: 'en').split(',')) {
      for (final t in (await testCatalog()).tracks) {
        final s = await testServices(profile: calibratedProfile(targets: [t.id]).copyWith(knownLanguages: [lang]));
        if (s.targets.isEmpty) continue;
        debugPrint('$lang ${t.id}');
        final p = (await pumpReal(tester, const Size(1180, 820), s)).practice as PracticeController..setAutoAdvance(false);
        for (final (id, word) in [for (final i in s.itemsFor(t.id)) (i.id, false), for (final w in s.wordsFor(t.id)) (w.item.id, true)]) {
          for (final f in learning.CardFacet.values) {
            for (final a in [learning.Assistance.copy, learning.Assistance.recall]) {
              if (f != learning.CardFacet.form && a == learning.Assistance.copy) continue;
              p.present(learning.Card(itemId: id, script: t.id, assistance: a, isNew: false, isReview: false, isWord: word, facet: f));
              final c = p.card;
              if (c == null) continue;
              final v = c.target;
              lines.add([lang, t.id, word ? 'word' : 'letter', f.name, a.name, CardTheme.of(c).name, v.glyph, SpotContent.of(c).text, LiftHintContent.of(c)?.text ?? '', askOf(c), wordArtFor(c) ?? '', v.name, v.transliteration, v.exampleMeaning, v.scriptName, c.known.glyph].join('\t'));
            }
          }
        }
        await tester.pumpWidget(const SizedBox());
        s.dispose();
      }
    }
    File(out).writeAsStringSync('${lines.join('\n')}\n');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
