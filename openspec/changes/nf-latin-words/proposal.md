# Proposal: Latin words read by a small line model

## Why

A Latin word passes today only when every letter fits one print font, or the whole outline does: 3% of right words written in real letters pass, and 11% of joined ones. The owner wants print or cursive accepted from the first card. A small open text-line model, asked only "is this the word I asked for, rather than a word one letter away?", accepts 91% and 96% (`docs/research/latin-recognition/README.md`, L §2).

This is its own change so that it can be left out of the release without touching the letters.

## What changes

- Latin words are checked by PP-OCRv6 tiny (Apache-2.0), cut down to Latin, run on the device.
- It is fetched once, only for learners who reach Latin words, and kept for offline use.
- What happens before it has arrived, and if it never does.
- The numbers and the speed it must meet to ship.

## What this replaces in other changes

`design-learning-runtime` practice-session "Word grading" and handwriting-assessment "Words graded letter by letter" for Latin tracks; `writing-hands` hand-grading "Words in a joined hand" for Latin. See design.md, "Replaces".

## Out of scope

Cyrillic words (the Cyrillic model reads cursive poorly; it needs real ink first, L §2). Free reading of what was written. Any server.

## Capabilities

### New capabilities
- `latin-words`: the word check, its download, its fallback, its bars.

## Impact

New `lib/grading/line_model.dart`, `lib/grading/ctc_score.dart`, `lib/grading/latin_word_judge.dart`, `web/models/latn-words/` (model 2.3 MB and ONNX Runtime Web, about 3.8 MB compressed), `web/sw.js` (one rule), `tool/linemodel/`. About 6 MB fetched once by learners of a Latin language; nothing for anyone else.
