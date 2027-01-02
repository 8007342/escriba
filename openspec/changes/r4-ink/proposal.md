# Proposal: Rubbing out works the first time, and help neither rushes nor lags

## Why

The owner's requests 45, 54, 55 and 56 of `plan/notebook-round-four.md`, found on an iPad with a Pencil: scribbling over ink has to be repeated, and the ink flashes once more before it goes; the demo strokes start at once and play on under the pen; on Scribbles the stroke order is often missing; the first tap on a hint seems to be missed.

## What changes

- More scratch-outs are seen: slow, small, with few turns, round, over a dot, over a word, in several strokes.
- What is rubbed out is never painted again: it does not fade.
- The demo strokes wait longer, stop at the pen and come back only when asked for.
- Scribbles show the strokes of Arabic letters inside a word, of several Arabic words, and of the kanji they ask for.
- A tapped hint icon answers under the finger, and its first hint is there at once.

## Capabilities

### New capabilities
- `ink-and-help`: the above, where it changes `scribble-erase`, `word-strokes` and `scribbles`.

## Impact

`lib/ink/scribble_erase.dart`, `ink_controller.dart`; `lib/notebook/pages/card/` (`erased_ink`, `wipe_layer`, `breath_layer`, `bling_layer`), `practice_page.dart`, `stroke_demo.dart`; `lib/app/hint_sequence.dart`, `demo_loader.dart`, `word_strokes.dart`, `script_info.dart`; `lib/learning/hint_timing.dart` (three numbers); `lib/scribbles/hint_flow.dart`, `hint_layer.dart`, `scribble_controller.dart`; `tool/refs/`, `assets/refs/arab`, new `assets/refs/kanji_words`.
