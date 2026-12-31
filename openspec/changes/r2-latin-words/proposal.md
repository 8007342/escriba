# Proposal: Latin words in print letters, judged on real letters

## Why

A Latin word written in separate letters passes only when every letter fits the app's print font, or the whole outline does. Real people's letters rarely do: 3% of right words pass (`docs/research/latin-recognition`), none of 4 letters or more in the check of 2026-12-31. Single letters are fine since `nf-latin-letters`; Scribbles now ask for words sooner.

## What changes

- A word in print letters is read letter by letter against real people's letters, and decided as a whole, against the words one letter away.
- Three answers: right, wrong, unsure. Unsure is the neutral "compare it with the model" that joined words already have.
- Capitals, marked letters, đ, ß, œ and æ, apostrophe and hyphen are known to the word judge.
- The result of every letter, with its strokes, is kept for the feedback notes.

## Capabilities

### New capabilities
- `latin-words`: words in separate Latin letters.

## Out of scope

Joined words, single letters, other scripts: they keep their judges. No download, no line model.
