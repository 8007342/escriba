# Feedback a learner can act on

## Why

Requests 14, 15 and 16 of `plan/notebook-round-two.md`. "Steadier lines", "a part is missing" and "extra marks" tell the learner nothing: not whether it is good or bad, not where, not what to do. `docs/research/handwriting-feedback.md` is the specification; this change builds it.

## What changes

- One sentence a card: what was seen, then what to do, with a verb.
- The place of the fault is marked on the ink in the colour of the sentence: red pen for an error, yellow highlighter for something to improve, green highlighter for progress.
- In a long word up to three places are marked; the sentence is about the most important.
- Praise in green says which fault is gone.
- A specific note needs more evidence than the verdict. A note that is not true often enough when it fires is silent, and the catch-all ("does not look right yet") covers it.

The verdict does not change.

## Impact

`lib/grading/assessment.dart`, `quality.dart`, and additive data out of `stage0.dart`, `pipeline.dart`, `word_grader.dart`, `word_shape.dart`, `latin_judge.dart`; new `lib/grading/teacher_note.dart`, `lib/app/note_texts.dart`, `lib/notebook/pages/card/teacher_note.dart`; `error_highlight.dart`. The practice page and the scribble page only replace one widget each.
