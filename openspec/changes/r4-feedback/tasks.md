# Tasks

For the builder of `work/r4-feedback`, after `work/r4-marks` is merged. Each task says how it is known to be true. "The harness" is `tool/feedback/measure_test.dart`; a bar is met for each script by itself, tuned on seeds 1 to 9 and tested on seed 10. A note that misses its bar is silent for that script: a wrong note is worse than none.

## Before anything

- [ ] 1 Write the verdicts of the harness to a file with `tool/feedback/verdicts_test.dart`, on the merged result of `r4-marks`. Run the harness as it is and keep its table: it is the "before".
  **Measure:** nothing yet. At the end (task 14) the verdict file must be the same, byte for byte.
- [ ] 2 Plant the new faults in the harness (design D10): marks moved up and down by 0.12, 0.2, 0.3 and 0.45 of the letter and sideways by 0.3; a second fault beside the first; right ink with nothing planted counted apart. Make Greek letters load in it.
  **Measure:** the table of "before" now shows how often each new fault is refused, and what the note says of it today. Expect about what the research found (2.5): 94 % of refused displaced dots told only "not right yet".

## Causes

- [ ] 3 `lib/grading/cause.dart`: `findCauses` with the marks' place (design D2): measure against the body, undo, grade the copy.
  **Measure:** when `marksHigh` or `marksLow` fires, the planted fault is "marks moved" the same way in at least 90 % of cases; it fires on at most 1 % of right ink; and it fires on none of "marks moved sideways". In the research it was 90 % in Arabic and 9 of 9 in Cyrillic. Kana (dakuten) and Hebrew points are measured here for the first time: silent where under the bar.
- [ ] 4 The width of the body, narrow and wide.
  **Measure:** as task 3 with the planted fault "width". On the whole ink "too narrow" was right in 96 % (Hebrew) and 95 % (Cyrillic), "too wide" in about 40 % everywhere, and neither in Arabic. Measured on the body it must reach 90 % or stay silent. Expect "wide" to stay silent: a lean and a stray line widen a letter too.
- [ ] 5 The lean, from `leanAgainst`, never by trying shears.
  **Measure:** planted "lean" of the same sign in 90 % of firings. Tried without a measurement it was 47 to 69 %. Silent for Latin, as the yellow note is.
- [ ] 6 Too high and too low with a rival: one additive field out of `Stage0Verifier` (the rival that won, and whether the target led before its place was weighed).
  **Measure:** planted "height on the line" of the same sign in 90 % of firings, and the rival named is the one that wins on the moved ink in every case (this is a fact of the grader, so 100 %). If fewer than twenty refusals in a script have this cause on seeds 1 to 10, the bar cannot be shown to be met: silent there, and say so.
- [ ] 7 The time: `findCauses` under a `Look`, given up when the pen comes down, at most eight copies.
  **Measure:** on the iPad the owner uses, the ninety-fifth percentile of the search for a letter is under 120 ms (log it with the bench's replay). A test shows that a pen-down during the search leaves the first note standing.

## Choosing

- [ ] 8 Ranks, staying with a fault, and the count of refusals in `NoteMemory` (design D3, D4).
  **Measure:** with two planted faults of different ranks, the note is about the one of the lower rank in 90 % of the cases in which it names either. Unit tests for staying: the same fault twice keeps its note although another of the same rank grew; a fault of a lower rank takes over.
- [ ] 9 The green lead on a refusal (`_gone` asked on refusals too), and the whole word too high or too low (design D8).
  **Measure, lead:** plant fault A and fault B, then only B: the lead names A in 90 % of its firings, and never fires when A is still planted (0 of all such trials: a false "right now" is the worst note there is).
  **Measure, word:** a word moved up or down by 0.3 of its height and refused: the note says so in 90 % of firings. Not met: leave it out and say so.
- [ ] 10 What is missing in "unfinished" (`CompletionEstimate.missing` carried into the verdict) and `unreadInk`.
  **Measure:** these are facts of the check, not guesses: a test for each that the text follows `missing` and the strokes left out by `readInk`. For "add the dot": on the harness's "dot left out" checked as unfinished, the note says dots in 95 % of firings.

## Saying and showing

- [ ] 11 Texts of design D7 in `note_texts.dart`; the second wordings; no text over 72 characters (the test that checks the table checks the new ones).
  **Measure:** a second wording is shown only for the note it belongs to: test. Read every text aloud once; the owner reads them in English, Spanish and French when they are translated.
- [ ] 12 Marks: `MarkForm.arrow`, the dashed ring at the place, `NoteMark.strokes`; the ladder of design D5 in `teacher_feedback.dart`, used by both controllers.
  **Measure:** in the harness the ring lies on the planted marks and the dashed ring on their first place, both within 0.12 of the letter, in 90 % of firings (the `at` function there). Tests for each rung of the ladder: 2, 3, 5 and 10, and that a pass or leaving the card ends the count.
- [ ] 13 The note through a rewrite (design D6): `kept`, marks dropped with their strokes, one change for each check, nothing while the pen is down or hovers, no red note for unfinished rewriting.
  **Measure:** widget tests that count builds and repaints of the note between an erase and the next verdict: one. A test that the keys of sentence and mark are the same when the note is the same. A test that an idle page with a kept note draws no frames. Then on the iPad: rub out one letter of a word ten times and watch for a blink.
- [ ] 14 Verdicts compared with task 1: the same. `flutter analyze`, the whole suite through the queue.

## Remarks

- [ ] 15 `lib/app/remarks.dart` with the catalogue of the research (6), each with its source; the ones marked "check" with an empty source, so that they are never shown.
  **Measure:** a remark is a statement about a script, so its truth is not counted but checked once: each against the page named as its source, and each drawing of a pair of letters rendered from the app's own fonts beside its text with `tool/feedback/pairs_test.dart` and looked at. A test fails when a remark without a source can be shown, or a text is over 72 characters.
- [ ] 16 `remark_line.dart` and `remark_icons.dart`; the place on the ask line and under the note; the stars; seen ids in the profile.
  **Measure:** tests for "one on a card", "not twice running", "first met once for a learner". Screenshots on iPad landscape, iPad portrait and phone of a letter card with a remark, a refused card with note and remark, and a scribble: looked at. Reduced motion: no frame after the first.

## Last

- [ ] 17 Replay real ink (design D10): every refused attempt saved by the pen bench, the note beside the picture of its ink, looked at one by one; the owner's Arabic first.
  **Measure:** of the notes that name a cause, how many does a person who can see the ink agree with? Under nine in ten for a script: silent there. Fewer than thirty refusals with a cause for a script: say that it is not known, and leave the notes on only where the harness was clear of its bar by five points.
- [ ] 18 (May be left out.) The space between letters that stand apart, as a yellow note on a pass: the gaps from `LetterSplit` against the model's.
  **Measure:** plant one gap halved and one doubled in words of the harness: right in 80 % of firings (the yellow bar), and on at most 2 % of right words of real people (the UJI words).
- [ ] 19 The harness's table written into `design.md` under "What measuring changed", with every note that went silent and why.
