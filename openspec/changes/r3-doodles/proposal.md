# Drawings of idle hands

## Why
Request 34 of `plan/notebook-round-two.md`: an old notebook is full of little drawings, and new ones bring mayhem over old ones. Today the library has 182 drawings, the same few come back soon, and most missing words have no picture.

## What changes
- 467 small drawings more ("accents") in 25 groups, tagged with what they show. They scatter over a page, and show a missing word as a hint.
- Stick figures drawn in code: a skeleton, 38 poses, faces, hats, and anchors.
- 59 small scenes written as data: figures hold, push, sit on, hang from, or are squashed by drawings, also by those already on the page.
- An accent here and there on other pages of the notebook.

## Impact
- New: `lib/scribbles/{doodles,figures,scenes,art_shape}.dart`, `tool/scribbles/{idle,accents}.lua`, `tool/scribbles/trace/`, `docs/research/scribbles/accents/`.
- Changed: `library.dart`, `model.dart`, `pictures.dart`, `spec.dart`, `painter.dart`, the built files in `assets/scribbles/`.
- The Scribbles download grows by about 0.35 MB (0.2 MB compressed).
