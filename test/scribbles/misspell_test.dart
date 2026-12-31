import 'package:escriba/scribbles/misspell.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scribble_helpers.dart';

void main() {
  test('mistakes people make', () {
    expect(mistakesOf('es', 'abeja'), contains('aveja'));
    expect(mistakesOf('es', 'hola').first, 'ola');
    expect(mistakesOf('fr', 'bateau'), contains('batau'));
    expect(mistakesOf('en', 'friend').first, 'freind');
    expect(mistakesOf('ar', 'مدرسة'), contains('مدرسه'));
    expect(mistakesOf('he', 'שעון'), contains('שאון'));
    expect(mistakesOf('ja', 'きっぷ').first, 'きぷ');
    expect(mistakesOf('ko', '학교'), isEmpty, reason: 'a language without a list');
  });

  test('never the ñ, and never rude', () {
    for (final w in ['año', 'caña', 'moño']) {
      expect(mistakesOf('es', w).where((x) => !x.contains('ñ')), isEmpty);
    }
    // These mistakes would be.
    expect(mistakesOf('he', 'מעונן'), isNot(contains('מאונן')));
    expect(mistakesOf('es', 'pollo'), isNot(contains('poyo')));
  });

  test('every mistake the shipped words can give is one, and clean', () {
    for (final lang in scribbleLangs) {
      final words = {for (final s in loadShippedSentences(lang)) for (final w in s.words) w.text};
      var with_ = 0;
      for (final w in words) {
        final wrong = mistakesOf(lang, w);
        if (wrong.isNotEmpty) with_++;
        for (final x in wrong) {
          expect(x, isNot(w));
          expect(x.trim(), x);
          expect((x.length - w.length).abs(), lessThanOrEqualTo(2), reason: '$w $x');
          expect(isRude(lang, x), isFalse);
        }
      }
      // Enough of them that nearly every page can have one.
      expect(with_ / words.length, greaterThan(0.2), reason: lang);
    }
  });
}
