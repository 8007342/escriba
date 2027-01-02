# The Scribbles page that explains itself

## Why

Requests 46 to 53, 60, 65 and 66 of `plan/notebook-round-four.md`. A scribble asks without saying how much is to be written, gives its translation away before the answer, explains no joke, can only be heard once it is right, and squeezes several words into one small line.

## What Changes

- A coloured tag and a small drawn icon at the top say what is expected and what kind of text it is.
- Several words get a box each, or one box with up to three guide lines. Ink is read box by box and line by line.
- Hints mark the words that matter and write their meaning over them.
- Tools under the sentence: read aloud, how it sounds in Latin letters, and after the answer what it means.
- The right form of the missing word, and the explanation of a joke, appear after the answer.
- The share icon comes with every accepted answer and holds the page only while it is used.

## Impact

- `lib/scribbles/`: `compose.dart`, `spec.dart`, `hints.dart`, `hint_plan.dart`, `hint_layer.dart`, `spoken_place.dart`, `scribble_controller.dart`, new `cells.dart`, `labels.dart`, `page_icons.dart`, `slips.dart`.
- `lib/notebook/pages/scribble_page.dart`, `lib/scribbles/sticker.dart`, `lib/scribbles/share/share_scribble.dart`.
- No change to the data, the levels, the deck or the grading.
