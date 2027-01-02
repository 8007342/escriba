# Proposal: The axolotl comes first

## Why

Request 71: at the very first launch, with no history, the book opens and shows a very simple axolotl; red strokes show how to draw it. Who has drawn it knows how the app works. No words are needed. The axolotl is also the owner's signature figure.

Today a new notebook opens straight onto a card of a language nobody chose, with the red strokes, the icons and twenty tabs to work out at once.

## What changes

- A figure of six strokes in the format of our letters, a judge that lets every honest try pass, and a page that teaches by doing.
- After it the page turns by itself to the first card, as today, and the tabs come out.
- The learner's own axolotl is kept on the device and waves at the end of a round.
- What the drawing surely shows (left hand, finger or pen, much smaller or larger writing) becomes the starting setting.
- `AxolotlSample`: the axolotl drawn with given settings, for the quick settings (request 72, builder journeys).

## Impact

New: `lib/axolotl/`, `lib/notebook/pages/hello_page.dart`. A few lines in `bootstrap.dart`, `section.dart`, `pages.dart`, `notebook.dart`, `top_tabs.dart`, `view_models.dart`, `practice_page.dart` (round end). `services.dart` is not touched.
