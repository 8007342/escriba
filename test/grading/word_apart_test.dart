import 'word_harness.dart';

/// Words of scripts whose letters stand apart, written unevenly.
void main() {
  testWordsApart('cyrl', accept: 0.95, wrong: 0.08, sample: 90);
}
