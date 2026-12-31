import 'package:flutter_test/flutter_test.dart';

import 'word_harness.dart';

void main() {
  // Hebrew cursive letters stand apart; Russian ones join, and may also be
  // written with a lift after each.
  group('cursive words', () {
    testWordsApart('hebr', family: 'GveretLevin', hand: 'hebr-cursive', accept: 0.95, wrong: 0.1);
    testWordsApart('cyrl', family: 'MarckScript', hand: 'cyrl-cursive', accept: 0.95, wrong: 0.2);
    // Latin cursive, in the hand each language's schools teach.
    testWordsApart('latn-en', family: 'PlaywriteUSModern', hand: 'latn-cursive', accept: 0.95, wrong: 0.1);
    testWords('latn-en', family: 'PlaywriteUSModern', hand: 'latn-cursive', accept: 0.85, wrong: 0.2);
    testWords('latn-es', family: 'PlaywriteES', hand: 'latn-cursive', accept: 0.85, wrong: 0.2);
    testWords('latn-fr', family: 'PlaywriteFRModerne', hand: 'latn-cursive', accept: 0.84, wrong: 0.2);
    testWords('cyrl', family: 'MarckScript', hand: 'cyrl-cursive', accept: 0.95, wrong: 0.2);
  });
}
