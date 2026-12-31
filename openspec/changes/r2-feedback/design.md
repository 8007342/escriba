# Design

## D1 The verdict is out of reach

`Assessment.legible`, `scores` and `feedbackKeys` keep their values: the pipelines read `feedbackKeys` to decide (`_thin`, "too little ink", "known, untidy"). The new sentence is chosen after the verdict from the assessment and from new, additive fields. Proof: `tool/feedback/verdicts_test.dart` writes every verdict of the harness to a file; before and after must be the same.

## D2 What the assessment carries in addition

- `detail.dots`: how many dots the letter has, how many were written, above or below, and the place of the one that is missing, extra or misplaced.
- `detail.letters`: for words judged letter by letter, each letter with its strokes and its own assessment.
- `detail.stretches`: for words judged as a line, the failing stretches in canvas coordinates.
- `detail.headline`: the share of the Devanagari headline that has ink, and its line.
- `detail.lean`: the signed lean against the model.
- `StrokeOrderResult.lateStroke`: the first stroke that came too late, and its number.
- The model's lines on the ink for failing words as well.

## D3 Choosing (`lib/grading/teacher_note.dart`, pure Dart)

`chooseNote(assessment, context, memory)` returns one `TeacherNote`: an id, parameters (letter, look-alike, counts), a tone, and the marks. Order and margins are those of sections 4 and 6 of the research; where measuring moved a margin it is said in the code. `silentNotes` lists the notes under their bar.

Two sentences of the research disagree: stroke count and order are "red in Han, kana, Hangul", and "legible attempts show no red at all". A red note beside a green tick contradicts itself, so a passed attempt never has red.

## D4 Words of the notes (`lib/app/note_texts.dart`)

One table from id and parameters to a sentence, nothing built from pieces, so that it can be translated. At most 72 characters. The look-alike pairs have their own table.

## D5 Marks

`InkMark`: a form (ring, underline, ghost, swash, line, dot), points, a tone, and whether it belongs to the sentence (full) or is another place (fainter, no sentence). The painter draws marks and nothing else. Form and colour go together: red is a thin pen line, yellow and green are a wide highlighter.

## D6 Memory

`NoteMemory` (one per controller, for the session) keeps the last note and the mildly low qualities per item: green when the fault is gone, yellow when a mild fault comes twice in a row.

## D7 Measuring

`tool/feedback/measure_test.dart` plants one known fault in simulated ink (a part left out, cut short, moved, added, turned round, swapped; dots; size, width, place, lean; one letter of a word replaced) and asks whether the note names it in its place. Real ink: the UJI writers held out, the saved Hebrew ink. Bars: red 90 %, yellow 80 %, named look-alike 95 %.
