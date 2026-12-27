# Proposal: Stroke order for Arabic letters and words

## Why

Han, kana and Hangul cards play the strokes, hint at the next one and check order and direction. Arabic cards do none of that: there is no reference data for the script. A learner sees a finished shape and has to guess where the pen goes down, which way it runs, what is one stroke, and when the dots come.

Order was never why Arabic words failed: it has never been checked for Arabic. Words failed because the word grader mistook short strokes for dots and cut letters in half, and because deep tails fell outside the box (both fixed on 2026-12-27; simulated correct words went from about 46% accepted to 97%). This change adds teaching. It must not add a new way to fail.

## What Changes

- **Reference strokes for the 32 Arabic letters**, isolated first, then their initial, medial and final forms: where the pen starts, its path, and the order of dots and marks.
- **Stroke-order demo and next-stroke hint** on Arabic letter cards, with the same player as Japanese.
- **Words**: the same per-letter strokes joined along the connected pieces, right to left, played as one demo.
- **Order notes, never failures**: "start at the top", "write right to left", "dots after the body" are notes on a legible attempt.

- **A path built on joining**: letters ordered so that joined words open early, new joined shapes traced before they are recalled, movement hints that borrow what English writers already do, and words whose pieces are visible.

## Out of scope

- Grading calligraphic proportion (the dot-measured naskh system).
- Other hands (ruqʿah, nastaʿlīq), vowel marks (harakat).

## Impact

- New: `tool/refs/arabic/` (authoring and build), `assets/refs/arab/`.
- Changed: `ScriptInfo` (Arabic gets a reference set), the word demo, `WordGrader` (order notes on joined scripts).
- Nobody on the project writes Arabic. The order comes from published sources (`docs/research/arabic-stroke-order/ductus.md`), at least two for each letter form shown.
- The cursive comparison and its limits: `docs/research/arabic-stroke-order/cursive-bridge.md`.
