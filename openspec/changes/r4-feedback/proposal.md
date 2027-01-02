# A refusal says what to fix

## Why

Requests 40 to 44 of `plan/notebook-round-four.md`. An Arabic ب was refused again and again and the note only said "This is not right yet. Compare it with the green model." When it was at last written lower it passed, with "sits right on the line". The praise knew what had been wrong and the refusal did not.

`docs/research/feedback-after-grading.md` traced it. The dot stood too near the body. The grader fits the whole letter, dot included, into the model's outline, so a dot that is a tenth of the letter too high pulls the body off the model: the match falls from 0.90 to 0.59 and nothing in the assessment says why. On simulated ink with one planted fault, 69 % of refused Arabic letters, 81 % of Hebrew, 87 % of Cyrillic and 92 % of Devanagari get that same catch-all sentence.

## What changes

- **A cause is proven by repair.** For a refused attempt the app measures what is off (where the marks stand to the body, the width, the lean, the height on the line), undoes that one thing on a copy of the ink and grades the copy. If the copy passes, that thing is the cause, and the note names it. Nothing else may name a cause that the verdict rests on.
- **The cause is marked on the ink**: a ring around what is off, a dashed ring or line where it belongs, and a short arrow from one to the other.
- **One step at a time, the most important first.** What makes it another letter comes before what is missing, that before what is out of place, that before the look. The note stays with one fault until it is gone. When it is gone and the attempt still fails, a short green line says so and the next step follows.
- **The note lives through a rewrite.** After a part is rubbed out the sentence stays, fainter, the marks on ink that is still there stay, and both change once, when the new check is done. Nothing changes while the pen is down or hovering.
- **Repeated refusals change the help, not the volume.** The second time the sentence is said another way and the model is laid on the ink. From the third a remark about the script is added. At the fifth the learner writes over the model once. At the tenth the card lets go and comes back later. A letter can no longer be refused a hundred times.
- **More special remarks**, one catalogue for every script, each with its text and a small ballpoint drawing, written in blue ballpoint and not in the teacher's red, yellow or green.
- "It looks unfinished" says what is missing where the check knows it, and ink that was left out because it lies outside the box is said in words.

The verdict does not change. The false refusal of a near dot itself is the grader's: see "For the owner" in the design.

## Impact

New `lib/grading/cause.dart` and `lib/app/remarks.dart`, `lib/notebook/pages/card/remark_line.dart`, `remark_icons.dart`. Changed: `lib/grading/teacher_note.dart`, `detail.dart` (additive), `lib/app/note_texts.dart`, `teacher_feedback.dart`, `lib/notebook/pages/error_highlight.dart`, `lib/notebook/pages/card/teacher_note.dart`; a few lines in `lib/app/practice_controller.dart`, `lib/scribbles/scribble_controller.dart`, `lib/grading/handwriting_grader.dart` and `stage0.dart` (one additive field). `tool/feedback/measure_test.dart` grows the new faults. Built after `r4-marks`, which owns the reading of dots in `lib/grading/`.
