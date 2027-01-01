# Proposal: The card holds together, starts again over the shape, and rubs out by scribbling

## Why

The owner's requests 9, 12 and 17 of `plan/notebook-round-two.md`: practice cards overflow and overlap on their iPad; the button that starts again over the grey shape is missed; ink should go by scribbling over it.

## What changes

- The paper grows with the system's text size: rules, rows and text together, capped where a card still fits. Until now only the text grew, inside rows of a fixed height.
- A test measures everything painted on a card over many screens and states and fails on overlap, on anything outside the page and on text that is cut off.
- A fourth icon beside the box: clear the ink and start again over the grey shape.
- A quick zigzag over ink rubs out every stroke it touches, on the practice page and on Scribbles, before and after the check. One tap brings the ink back.

## Capabilities

### New capabilities
- `scribble-erase`: what counts as rubbing out, what goes, how it comes back, what is recorded.

### Changed capabilities
- `practice-card`: four icons, the text size, the measured layout.

## Impact

New `lib/ink/scribble_erase.dart`, `lib/notebook/pages/card/erased_ink.dart`. Changed: `lib/ink/ink_controller.dart`, the card's layout and rail, a few lines in `practice_controller.dart`, `hint_sequence.dart`, `scribble_controller.dart`, `scribble_page.dart`, `app.dart` and `theme.dart`.

## Out of scope

Apple Pencil double tap and squeeze (what is known is in `design.md`, D8). The wording of notes (`r2-feedback`).
