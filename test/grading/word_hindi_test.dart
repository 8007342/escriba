import 'word_harness.dart';

/// Hindi words: half the list, with those that hold ड and ड़ (झंडा, सड़क),
/// once taken for ङ, which no Hindi word has on its own.
void main() {
  testWords('deva', accept: 0.95, wrong: 0.50, sample: 75);
}
