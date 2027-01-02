# Hangul read letter by letter

## Why
A Korean word passed with one wrong letter: 35% of tidy simulated words, far more than in any other script. Right but ugly words were refused more than half of the time.

## What changes
- Every syllable is read by its letters, on cards and in Scribbles. A letter that clearly is another is wrong; what could be either passes.
- Letters written well in other shapes than the font's are right.
- A Hebrew letter with clearly another vowel point than the one asked is refused.

## Impact
`lib/grading/hangul.dart` and `hebrew_points.dart` (new), `pipeline.dart`, `word_grader.dart`, `word_reading.dart`, `handwriting_grader.dart`. No content, no asset.
