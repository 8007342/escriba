import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'word_harness.dart';

/// Printed English, French and Spanish words, written unevenly.
void main() {
  // The school hand is a page font, not one of the script fonts.
  setUpAll(loadUiFonts);
  // Limits set from the first measurement: one letter off was accepted in 20 to
  // 39 % of whole words, and in 2 to 9 % of words written apart (English most).
  for (final t in ['latn-en', 'latn-fr', 'latn-es']) {
    testWords(t, accept: 0.95, wrong: 0.40);
    testWordsApart(t, accept: 0.95, wrong: 0.10);
  }
}
