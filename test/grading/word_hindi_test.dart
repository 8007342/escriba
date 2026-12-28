import 'word_harness.dart';

/// Hindi words. The whole list passes 98%; a few with a dot (झंडा, सड़क) are
/// refused most of the time, so half the list is written, not a sample that
/// may or may not hold them.
void main() {
  testWords('deva', accept: 0.95, wrong: 0.50, sample: 75);
}
