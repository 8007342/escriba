import 'word_harness.dart';

/// Words of scripts whose letters stand apart, written unevenly.
void main() {
  testWordsApart('hebr', accept: 0.9, wrong: 0.15);
  testWordsApart('cyrl', accept: 0.95, wrong: 0.08);
}
