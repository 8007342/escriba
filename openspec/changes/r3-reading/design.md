# Design

## D1 The pen bench

`lib/bench/`, opened by `main.dart` when the address has `?bench`. It reads through `AppServices`, with a repository in memory: the same graders, model hand and second hand as the practice page, and nothing of the learner's is touched. Recordings are kept in a store of their own (`escriba-bench`) one by one, and saved as one JSON file, a record a line.

`Assessment.measures` carries what the verdict rests on (size, drop, costs, margin, the nearest word) for this page and the replay. It is not stored with attempts.

The browser's own pointer events on the paper are counted beside what Flutter gives (`pen_watch_web.dart`), so that a driver that hides pressure can be told from a fault of ours.

The replay is a Flutter test (`tool/bench/replay_test.dart`), since the models are drawn with Flutter.

Seen at once with letters of a UJI writer on the bench: a word begun a little left of the box lost its first letter before it was graded, and was "wrong". See D2.

## D2 Ink outside the box

A stroke was read only with half its length in the box and a tenth of its height around it. A word begun beside the box lost its first letter, and a right word was refused. Now a stroke outside belongs to the answer as well when it comes within 0.35 of a letter's size of ink that does, one letter bringing the next, up to 1.5 box heights beside the box and 0.6 above and below it (`readInk`). A finger beside a pen is the hand and never ink.

Measured by `tool/reading/sizes_test.dart` (`CASES=place`): 14 letters and 14 words of each script, two hands each, moved 0.4 to 0.45 box heights over each edge, and small and far to the left. Accepted, in %, worst place, before and after:

| script | right letters | right words | in the box |
|---|---|---|---|
| Latin (held-out writers) | 89 -> 96 | 54 -> 79 | 100, 79 |
| Cyrillic | 82 -> 100 | 82 -> 100 | 100, 100 |
| Arabic | 71 -> 93 | 0 -> 100 | 100, 100 |
| Hebrew | 79 -> 86 | 86 -> 100 | 96, 100 |
| Hindi | 54 -> 93 | 64 -> 100 | 100, 100 |
| Chinese | 32 -> 54 | 54 -> 93 | 64, 100 |
| Japanese | 54 -> 79 | 68 -> 96 | 89, 100 |
| Korean | 50 -> 64 | 46 -> 89 | 93, 100 |

Wrong words (54 to 56 a script) are never accepted more often than the same ink in the box. Wrong single letters stay within 3 points of it (Hebrew above and below 11% against 8%, Hindi small and left 17% against 15%, Korean 5% against 3%: one to three letters of 59 to 104). At a given place wrong words pass more often than before in some scripts (Cyrillic below 9 -> 13%, Arabic small and left 6 -> 11%, Hebrew left 13 -> 16%, Hindi above 27 -> 51%), since ink had been lost there and right words were refused with the wrong ones.

The heel of the hand lower than that under the word, taps in the margin and strokes over the undo arrow stay out.

## D3 Reading mode

Scribbles ask whether the answer can be read, not whether it is well written. With `forReading` a grader that does not pass the ink looks again (`lib/grading/reading.dart`, `word_reading.dart`), and `readable` says what it found. `legible` is never changed, so practice is as strict as before.

- **Complete.** At least 0.7 of every stretch of the model (0.8 of a letter by itself) must have ink near it. A word with a letter left out or written twice is a rival like any other.
- **Correct.** The asked word must fit better than its rivals: its look-alikes, one letter fewer, one doubled, and any letter of the alphabet where the word looks least like itself. Characters in cells are weighed against their look-alikes, the Hangul syllables one letter away, and their neighbours among those taught.
- **However ugly.** The ink is fitted more freely before it is compared: any width and height, a slant up to 0.4, ink up to 4 px from the line instead of 3.
- **Latin.** The judges of real letters decide, joined or not: a letter up to 0.3 away instead of 0.2; a word up to 3.5 dearer than its nearest rival instead of 2.5, with letters that are only doubtful allowed.

A readable verdict keeps the marks, says only "shape", and names no other word.

### Measured

`tool/reading/reads_test.dart`, 40 letters and 40 words a script, strict > read, in percent. Latin is written by held-out writers, the other scripts by simulated hands; `tool/reading/ugly.dart` makes it ugly: 0.6 untidy, 1.0 ugly, 1.4 hard to read for a person too. Wrong: another letter in a place, one letter more or fewer than asked, or the end missing.

| | tidy | 0.6 | 1.0 | 1.4 | wrong | end missing | look: median, 95%, longest ms |
|---|---|---|---|---|---|---|---|
| Latin letters | 90 > 90 | 95 > 95 | 92 > 95 | 92 > 95 | 3 > 5 | 14 > 19 | 5, 12, 24 |
| Latin words | 82 > 90 | 88 > 90 | 52 > 72 | 58 > 65 | 2 > 4 | 1 > 3 | 16, 32, 64 |
| Cyrillic letters | 98 > 100 | 92 > 100 | 75 > 75 | 48 > 75 | 3 > 3 | 3 > 9 | 2, 26, 37 |
| Cyrillic words | 98 > 98 | 82 > 95 | 32 > 38 | 5 > 20 | 3 > 7 | 0 > 0 | 30, 326, 983 |
| Hebrew letters | 95 > 98 | 90 > 90 | 78 > 80 | 50 > 58 | 12 > 13 | 3 > 9 | 5, 30, 49 |
| Hebrew words | 100 > 100 | 72 > 85 | 35 > 42 | 18 > 20 | 8 > 11 | 6 > 6 | 27, 182, 489 |
| Arabic letters | 100 > 100 | 98 > 100 | 80 > 90 | 65 > 78 | 1 > 1 | 9 > 11 | 3, 29, 43 |
| Arabic words | 100 > 100 | 90 > 92 | 65 > 70 | 52 > 58 | 5 > 6 | 0 > 0 | 8, 44, 416 |
| Hindi letters | 100 > 100 | 98 > 98 | 60 > 72 | 52 > 58 | 11 > 12 | 1 > 2 | 3, 33, 171 |
| Hindi words | 98 > 98 | 80 > 92 | 32 > 45 | 5 > 18 | 11 > 14 | 2 > 2 | 16, 178, 529 |
| Chinese letters | 100 > 100 | 95 > 100 | 75 > 88 | 50 > 70 | 6 > 10 | 4 > 8 | 7, 46, 67 |
| Chinese words | 100 > 100 | 90 > 95 | 48 > 72 | 12 > 48 | 1 > 2 | 2 > 4 | 24, 175, 481 |
| Japanese letters | 100 > 100 | 92 > 98 | 70 > 85 | 48 > 58 | 6 > 7 | 2 > 6 | 10, 59, 152 |
| Japanese words | 98 > 100 | 88 > 92 | 50 > 70 | 12 > 30 | 1 > 2 | 1 > 1 | 34, 166, 436 |
| Korean letters | 98 > 98 | 90 > 95 | 65 > 80 | 38 > 55 | 6 > 9 | 4 > 7 | 10, 51, 92 |
| Korean words | 100 > 100 | 70 > 80 | 22 > 48 | 18 > 25 | 3 > 5 | 0 > 1 | 30, 152, 470 |

The limits were chosen on other words and half of the Latin writers. Two were then made stricter after seeing this table (the Latin margin from 4.5 to 3.5, Hindi no doubt at all), so those two rows are not a blind test.

Limits: a part missing from a single letter often leaves another good letter or nearly the same one. Hindi words let in the most wrong ones (13%), as they do when strict (11%).

### Time

The second look starts from the plain verdict (`WordGrader.read`, `HandwritingGrader.read`) and reuses what that read of a Latin word. Cheap refusals come first. Of the alphabet only the 8 letters most like the ink in the doubtful place are put into the word, where all were before (up to 1.4 s, now 1.0 s at the very most and given up then). Between pieces a `Look` gives the thread back once 8 ms have passed. The times in the table include the plain grade before the look, on a desktop in a test run with other jobs beside it; the parts that are plain Dart take about as long compiled to JavaScript (node). Drawing the models in a browser, and an iPad, were not measured.
