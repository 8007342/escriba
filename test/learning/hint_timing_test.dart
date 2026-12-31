import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

HintWaits waits(MasteryState state, int strokes, int chars, {int n = 0, double known = 0.5, double patience = 3}) => hintWaits(
  HintInputs(
    state: state,
    strokes: strokes,
    characters: chars,
    known: known,
    fullShown: n,
    patience: Duration(milliseconds: (patience * 1000).round()),
  ),
);

List<double> seconds(HintWaits w) => [
  for (final d in [w.blank, w.flash, w.blankAgain, w.fadeIn, w.full]) d.inMilliseconds / 1000,
];

void main() {
  // docs/research/flow-and-rewards, section 2. Strokes of the words: two to
  // three per letter.
  for (final (name, w, want) in [
    ('a new letter of one stroke', waits(MasteryState.newItem, 1, 1), [1.4, 0.4, 0.8, 0.6, 0.8]),
    ('a new 我', waits(MasteryState.newItem, 7, 1), [1.6, 0.6, 1.0, 0.6, 0.8]),
    ('山, learning, shown once', waits(MasteryState.learning, 3, 1, n: 1), [2.5, 0.4, 1.5, 0.6, 2.4]),
    // Known better than not: 1.12.
    ('山, acquired, shown twice', waits(MasteryState.acquired, 3, 1, n: 2, known: 0.8), [3.5, 0.4, 2.1, 0.6, 4.8]),
    ('a word of three, acquired', waits(MasteryState.acquired, 7, 3, n: 2, known: 0.8), [4.9, 0.7, 2.9, 1.1, 4.8]),
    ('a word of eight, acquired', waits(MasteryState.acquired, 14, 8, n: 3), [6.0, 0.9, 3.6, 2.7, 6.0]),
  ]) {
    test(name, () {
      final got = seconds(w);
      for (var i = 0; i < 5; i++) {
        expect(got[i], closeTo(want[i], 0.1), reason: 'step ${i + 1} of $got');
      }
    });
  }

  test('no wait leaves its range', () {
    for (final state in MasteryState.values) {
      for (final strokes in [0, 1, 5, 60]) {
        for (final chars in [0, 1, 4, 30]) {
          for (final known in [0.0, 1.0]) {
            for (final patience in [0.1, 2.2, 7.0]) {
              for (final n in [0, 3, 9]) {
                final s = seconds(waits(state, strokes, chars, n: n, known: known, patience: patience));
                expect(s[0], inInclusiveRange(0.8, 6));
                expect(s[1], inInclusiveRange(0.35, 0.9));
                expect(s[2], inInclusiveRange(0.6, 4));
                expect(s[3], inInclusiveRange(0.6, 3));
                expect(s[4], inInclusiveRange(0.8, 6));
              }
            }
          }
        }
      }
    }
  });

  test('the strokes back off, and come back sooner', () {
    expect([for (var n = 0; n < 4; n++) seconds(waits(MasteryState.learning, 3, 1, n: n)).last], [1.2, 2.4, 4.8, 6.0]);
  });
}
