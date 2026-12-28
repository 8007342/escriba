import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'word_harness.dart';

/// Words of the languages in files of their own, written by ordinary hands.
void main() {
  setUpAll(loadUiFonts);
  for (final t in ['latn-pt', 'latn-it', 'latn-ro', 'latn-hr', 'latn-nah', 'grek', 'cyrl-mk']) {
    testWordsApart(t, accept: 0.95, wrong: 0.1, sample: 20);
  }
  for (final t in ['grek', 'telu']) {
    testWords(t, accept: 0.95, wrong: 0.5);
  }
}
