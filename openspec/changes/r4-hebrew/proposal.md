# Hebrew letters read by their strokes

## Why
A Hebrew word passed with one letter changed into a look-alike: 37 to 46% of tidy simulated words on the card, 43 to 53% in Scribbles. Careless but right words were refused half of the time.

## What changes
- Every block letter, in a word and by itself, is read by its strokes, against all other letters. One that clearly is another is wrong; what could be either passes.
- Letters written well but not as the font has them are right.
- A wrong word in block letters no longer passes as a word of the cursive hand.

## Impact
`lib/grading/hebrew.dart` (new), `word_grader.dart`, `word_reading.dart`, `handwriting_grader.dart`, `hebrew_points.dart`. The cursive hand keeps its own reading. No content, no asset.
