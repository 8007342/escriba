# Design

## What was wrong
Measured with simulated hands that write the app's own pen strokes and sixteen kinds of dots (`test/grading/mark_hands.dart`, `tool/reading/marks_test.dart`).

1. **ة alone.** A small part of the model counts as dots only when it is less than a fifth of its ink. The two dots of ة are more: they were taken for a second letter part. The model had no dots, the page waited for a missing stroke, and the dots were half of the shape compared. A round ة with two dots never passed.
2. **A dash for two dots** shorter than 0.11 of the letter size counted as one dot, in every word.
3. **Dots over the neighbour** were taken for a piece of that letter.
4. **Two dots alone** could also be too few: the font draws the pair as one part, and one tap was allowed for it.

## D1 The spelling says how many
For one Arabic letter as for a word, the number and the side come from the spelling, never from the size of a part.

## D2 The letter without its dots
Ink and model are split into letter and dots; only the letters are fitted onto each other and compared. Dots far off, close or large then no longer move the letter.

## D3 One stroke, several strokes
One short stroke (to 0.075 of the letter size) is one dot. A longer one may be two, a bent or closed one three. Two strokes are two dots, or three when one is a dash and the other a dot. Otherwise each stroke is one dot: two large dots are never three.

## D4 Dots in order
In a word the strokes of each side are shared out over the letters in the order of the line, each letter getting what its spelling needs, none too far from its place. Dots over the neighbour still reach their letter; a dot too few or on the wrong side still fails.

Latin, Cyrillic, Hebrew and kana keep their own rules.
