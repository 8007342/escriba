import 'word_harness.dart';

/// Hebrew words written unevenly. The whole list passes 92% (five letters:
/// 84%), so thirty words are too few to tell: half the list is written.
void main() {
  testWordsApart('hebr', accept: 0.9, wrong: 0.15, sample: 120);
}
