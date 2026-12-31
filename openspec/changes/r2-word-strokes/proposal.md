# Proposal: Stroke order for whole words

## Why

Request 13 of round two: "the stroke order still shows up in characters, but not on whole words anymore, that was the magic sauce!! Please restore the stroke order for whole words, and make sure stroke order also shows up on the Scribble pages after a slightly longer time."

What the history says: no version before this one drew the strokes of a word in Latin, Cyrillic, Greek, Hebrew, Devanagari or Hangul letters. `_loadDemo` passed no text for a word from the first version (`4a2a136`) on. Arabic words got demos in `9add783` (57 words, 152 at the last count), Chinese and Japanese words in `c86a1e4`. Nothing was removed; the learner met words of the scripts that had them, then words of the scripts that never did.

## What changes

- A word shows its strokes, letter by letter, where the model font puts each letter: Latin print, Cyrillic, Greek, Hebrew, Hangul.
- Arabic: more words, from the joined forms the research already settles; the hamza is written after the word's dots.
- Devanagari: words from letters, vowel signs and conjuncts, the headline drawn at the end of the word.
- Long words stay readable: a bounded total time, and finished letters step back.
- On a Scribble the strokes come by themselves after a longer wait than on a card, and stop when the pen comes down.

## Out of scope

Cursive hands (no stroke data and no source for the joins, `docs/research/latin-cyrillic-stroke-order/cursive-plan.md`), Telugu (no letter has strokes), pointed Hebrew (no source says how points are written).

## Impact

`lib/app/demo_loader.dart`, `lib/app/word_strokes.dart` (new), `lib/notebook/pages/stroke_demo.dart`, `lib/app/hint_sequence.dart` and `lib/scribbles/scribble_controller.dart` (a few lines), `tool/refs/`, `assets/refs/`.
