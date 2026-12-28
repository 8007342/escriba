import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'word_harness.dart';

/// Printed English, French and Spanish words, written unevenly, against the
/// print these languages are learned in.
void main() {
  setUpAll(loadUiFonts);
  // Measured: every right word accepted (país and cocinar, with their thin í
  // and i, were not always); one letter off accepted in 8 to 21 % of whole
  // words, and in 2 to 5 % of words written apart.
  for (final t in ['latn-en', 'latn-fr', 'latn-es']) {
    testWords(t, accept: 0.98, wrong: 0.25);
    testWordsApart(t, accept: 0.98, wrong: 0.08);
  }
}
