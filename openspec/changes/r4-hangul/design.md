# Design

## What was wrong
1. **The outline of a syllable hides one letter.** The stroke that makes 거 of 기 is a tenth of the ink.
2. **Too much alike to be compared.** Two models nearer than 0.8 of a grid pixel are never weighed against each other, and syllables that differ by one short stroke can be that near: the likeliest mistake is the one left out.
3. **The font is cut to the texts of the app.** The second look draws the syllables one letter away, but of most there is no glyph in the font, so they were no rivals. (In the first measurement a third of the wrong words were written with such missing glyphs and refused for that: the real number is 57% of tidy wrong words, not 35%.)
4. **Why the second look made ㅣ to ㅓ worse.** In a syllable of up to three strokes one stroke more is refused by the count. The second look asks only how well the outline fits, so it passed what the count had refused.

## D1 Letters laid over the ink
`HangulReader` draws a syllable from the strokes of its letters, without the font. All of it is laid over the ink, then each letter by itself (moved and sized, a compound vowel in two parts, none pressed flat). Each side then pays for line that has no counterpart: near, and in the same direction. Strokes of two letters on the same ink pay too. The same is done for all 65 syllables with one other letter, and the nearest ones are laid again from each other's places. What counts is the difference: another letter must fit better by 0.05 of the syllable's size (0.02 where only the tick of ㅊ differs). Less is doubt, and passes.

## D2 The second look
Scribbles reads a word when in every syllable at most 1.2 sizes of line are left over, no stroke lacks more than 0.4 of its ink, and no other letter stands there.

## D3 The card
A card passes what the outline passes, unless another letter stands there. It also passes what the outline refuses when it is well written: no other letter fits better at all, at most 0.7 left over, no stroke lacks more than 0.3. Before, ㅎ or ㅌ in the shape of a school book was refused for not being the font's.

## D4 Numbers
`tool/reading/hangul_test.dart`, two simulated hands: the app's strokes, and one that draws its own letters in fewer strokes (`test/grading/hangul_hands.dart`). The limits were chosen on syllables of both, so real Korean hands will say more.

## D5 Hebrew points
Fourteen cards ask for a vowel point. Nearly all of their outline is the letter, so most other points passed. The points are now told by their dots and bars: how many, side by side or stacked, a bar with or without a stem, over or under. Only a point that clearly is another is refused. In words points stay free, as before.
