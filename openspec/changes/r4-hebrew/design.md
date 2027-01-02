# Design

## What was wrong
1. **The word overruled its letters.** Each letter was judged, and ר written for ד was refused and even named. Then the outline of the whole word decided, and there one letter is a small part: a word with one bad letter passed when that letter still looked 70% like the one asked, which every look-alike does.
2. **The outline of one letter hides what tells it apart.** It is fitted and blurred until ם and ס, ג and נ are nearly the same: 20% of tidy single letters passed for their look-alike.

The common cause with Hangul (`r4-hangul`) is the first part of both: one small difference is averaged over a larger shape, and the larger shape decides.

## D1 Letters laid over the ink
`HebrewReader` has the strokes of the 27 letters as in `assets/refs/hebr`, and for some a second way they are written. A letter is laid over its strokes, moved, sized and leaned no further than a hand does on one line: size and place on the line tell י, ו and ן apart. Both sides pay for line without a counterpart, near and in the same direction. All other letters are laid over the same ink. Another letter is there when it leaves over less by 0.05 of a letter's height, and little of itself.

## D2 Words
The strokes are shared out over the letters so that the sum left over is least; then the size and the line most letters agree on are taken (a י says little of either), and it is done again. Letters written without lifting the pen are cut where the line turns sharply. The word is wrong when one letter clearly is another and the rest is as asked. It is right on the card when every letter is written well. Scribbles reads it when every letter leaves at most 1.6. When the strokes cannot be shared out, the outline decides as before.

## D3 Numbers
`tool/reading/hebrew_test.dart`, two simulated hands: one traced from the font, one that draws its own letters (`test/grading/hebrew_hands.dart`). The limits were chosen on these.

What stays: a hurried ב with a round foot is a כ to the reader, as to people; ו and ן, ר and ך differ by length only, and in between they pass.

## D4 The two hands
The reader knows block letters only. A word refused there is asked again in the cursive hand; it does not pass there when its ink reads as block letters written well, one of them another. 27 of 27 cursive letters and 99 of 99 cursive words pass as before.

## D5 Vowel points
In a word they stay free: with and without them, the better reading counts. By itself a letter is read without its points, which `otherPoints` (`r4-hangul` D5) judges.
