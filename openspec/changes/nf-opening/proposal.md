# Proposal: The notebook opens

## Why

The app starts with a brown page and a square that says "opening your notebook…". The owner wants the first thing seen to be the closed leather notebook on the desk, an axolotl drawn by a pen pressed into its cover, and the cover opening in one movement onto the exercise last used (brief: `plan/notebook-flow.md`, "Opening the app"). The art is finished: `docs/research/cover-art/`.

## What changes

- The first paint, before Flutter has loaded, is the closed notebook: drawn by `web/index.html` from one picture, in the place, size and coils of the open notebook.
- While the app loads, the engraving is drawn on along its strokes. A fast start never waits for it.
- When the content is ready the cover turns over the spiral onto the last exercise: Mix, Letters, Words, Review or Scribbles.
- Slow, offline, failed and reduced-motion starts are defined.
- The "opening your notebook…" sheet is removed.

## What this replaces in other changes

`design-learning-runtime`, notepad-shell, "Installable offline PWA": stands, and the cover pictures join what is kept offline. `LoadingNotebook` in `lib/app/bootstrap.dart` and its test are replaced. See design.md, "Replaces".

## Out of scope

The native apps' launch screens (`native-apps`). A way to close the notebook again.

## Capabilities

### New capabilities
- `opening`: the closed notebook, the drawn engraving, the cover turning, the start states.

## Impact

`web/index.html`, `web/sw.js`, `lib/app/bootstrap.dart`, `lib/app/app.dart`, new `lib/notebook/opening/`, new `assets/cover/`, `pubspec.yaml`. One new setting, `open.last`.
