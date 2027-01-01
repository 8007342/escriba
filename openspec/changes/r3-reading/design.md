# Design

## D1 The pen bench

`lib/bench/`, opened by `main.dart` when the address has `?bench`. It reads through `AppServices`, with a repository in memory: the same graders, model hand and second hand as the practice page, and nothing of the learner's is touched. Recordings are kept in a store of their own (`escriba-bench`) one by one, and saved as one JSON file, a record a line.

`Assessment.measures` carries what the verdict rests on (size, drop, costs, margin, the nearest word) for this page and the replay. It is not stored with attempts.

The browser's own pointer events on the paper are counted beside what Flutter gives (`pen_watch_web.dart`), so that a driver that hides pressure can be told from a fault of ours.

The replay is a Flutter test (`tool/bench/replay_test.dart`), since the models are drawn with Flutter.

Seen at once with letters of a UJI writer on the bench: a word begun a little left of the box lost its first letter before it was graded, and was "wrong". See D2.
