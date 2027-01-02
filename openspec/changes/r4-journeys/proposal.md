# Menus that explain themselves

## Why

Requests 68, 69, 70 and 72 of `plan/notebook-round-four.md`. The owner likes the settings tabs and their drawings, but knows them only because they were asked for. A new user does not. The pages also grew and overlap: going on by itself stands on two pages, hints on two, languages under a mouth.

## What changes

- Five groups, each thing in one place: ink, hand, voice, help, topics. Every tab shows its name under its drawing.
- What happens by itself after writing (check, wait, next card, next Scribble) stands together.
- A tiny axolotl on the pages shows what a setting does when it changes.
- A small note comes from a tab once, at the moment its page would help, and never again after the page was opened.
- Until the learner circles an ink, every launch writes in another pleasant one.

## Out of scope

Whimsicalness, transliteration, the sharing switch and the scratch-out themselves: this change only keeps room for them. The figure and the first launch are `r4-axolotl`'s.

## Capabilities

### New capabilities
- `notebook-menus`

## Impact

`lib/notebook/pages/quick/`, the settings page, the tabs, `lib/ink/render/` (the pairs), three lines in `lib/app/services.dart`. No stored setting changes its key or meaning.
