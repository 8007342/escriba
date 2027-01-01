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
