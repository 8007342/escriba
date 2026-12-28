import 'package:flutter_test/flutter_test.dart';

import 'word_harness.dart';

void main() {
  // Hebrew cursive letters stand apart; Russian ones join, and may also be
  // written with a lift after each.
  group('cursive words', () {
    testWordsApart('hebr', family: 'GveretLevin', hand: 'hebr-cursive', accept: 0.95, wrong: 0.1);
    testWordsApart('cyrl', family: 'MarckScript', hand: 'cyrl-cursive', accept: 0.95, wrong: 0.2);
    testWords('cyrl', family: 'MarckScript', hand: 'cyrl-cursive', accept: 0.95, wrong: 0.2);
  });
}
