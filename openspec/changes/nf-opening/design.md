# Design: The notebook opens

Brief: `plan/notebook-flow.md`, "Opening the app". Art and its measurements: `docs/research/cover-art/README.md`. Mockup: `docs/ux/nf/opening-three-moments.svg`.

## D1. Where the closed notebook lies

Nothing may jump when the cover opens, so the closed notebook lies exactly where its half of the open notebook will be. With `layout = NotebookLayout.of(screen, leftHanded:)`:

| | Closed cover rectangle `C` | Spiral |
|---|---|---|
| Landscape | from the spine to the cover's outer edge: `Rect.fromLTRB(layout.pages.last.left, layout.cover.top, layout.cover.right, layout.cover.bottom)` | the open notebook's centre spiral, same x, same coils (`SpiralPainter`, pitch 24) |
| Portrait | `layout.cover` united with `layout.pages.first` | the left spiral of the open page, same coils |

So in landscape the closed notebook is on the right half of the screen and the desk shows on the left. That is where a closed book lies before it is opened to the left; a centred cover would have to slide.

Sizes that follow (right hand):

| Screen | `C` (w×h) | Picture | Stretch |
|---|---|---|---|
| iPad landscape 1180×820 | 536×774 | wide (0.71) | 2% |
| iPad portrait 820×1180 | 741×1113 | wide | 6% |
| phone 390×844 | 343×802 | tall (0.45) | 5% |

Rule: use the picture whose shape is nearer and stretch it to `C` (`BoxFit.fill`). If the stretch is more than 12% (desktop windows), stretch only the plain cover and draw the press layer unstretched, scaled by the smaller of the two factors and centred on the stretched position of its viewBox centre.

The corner radius, the stitching and the hinge are in the picture. The app draws the desk, the shadow (`CoverPainter`'s: offset 5, 9, blur 14, 40% black) and the coils. The coils' holes fall on the picture's clear strip (0 to 90 image px).

In landscape the closed notebook has no left page: its coils have no holes on the left, and the wire's way back under the cover is drawn (`SpiralPainter(closed:)`).

`ClosedCoverLayout.of(Size screen, {bool leftHanded})` in `lib/notebook/opening/closed_cover.dart` returns `C`, the picture (`wide` or `tall`), the press rectangle and the spiral's rectangle. `web/index.html` holds the same arithmetic in a function `coverRect(w, h)` of about 25 lines. Both are pinned by one table of five screens (the three above, 1366×1024, 1920×1080) in `test/app/opening_test.dart` and, read by the end-to-end test, in the page (`window.__escribaCover.rect()`). The app's rectangle counts: `up()` gives it to the page, which moves there if it was elsewhere and keeps it in `localStorage` (`escriba.cover`, by screen size, with the hand), so that the next start is right from the first paint also when the open notebook's layout has changed or is mirrored.

## D2. The first paint, before Flutter

`web/index.html` gets one fixed, full-screen layer `#cover` above everything, `pointer-events: none`, built by an inline script of plain JavaScript and no library. Its markup, art and script all stand in `<head>`: a page that is still arriving is painted as far as it has come, and would otherwise be a bare brown desk first:

1. **Desk.** A canvas with `WoodPainter`'s planks, grain and knots, drawn by the same arithmetic and the same random numbers, so that not even the desk changes at the hand-over. The page background changes from `#6B4423` to `#8B5A2B` so nothing brown-on-brown flashes.
2. **Shadow and placeholder.** The cover 200 px wide (2 and 4 KB) as a data URI: already leather with its stitching. The shadow is on the desk's canvas. This stands there until the picture arrives, and for ever if it never does.
3. **Cover picture.** `cover-wide.webp` or `cover-tall.webp` (the plain cover), inside one inline `<svg>` stretched to `C`. It fades in over 120 ms when decoded.
4. **Press layer.** `press-*.webp` as an `<image>` in the same `<svg>`, exactly on the cover, with an SVG `<mask>` made of the paths of `engraving-strokes.svg`, inlined (10.5 KB, about 4 KB compressed). It is drawn twice, the second time at 40% opacity, so the lit and shadowed edges are stronger than in the art's preview: the engraving is dark on dark and must still read on a dim screen.
5. **Coils.** A canvas, `SpiralPainter` once more, laid down as `RasterizedPaint` does.

Loading:

- The script in `<head>` asks for the one pair that D1's rule picks, with high priority. Preload tags with `media` could pick another pair than the rule.
- The pictures are ordinary Flutter assets (`assets/cover/…`, served at `assets/assets/cover/…`), so the page and the app use the same files and the app decodes them from the browser's cache.
- `web/sw.js`: requests under `assets/assets/cover/` are answered **from the cache first** when kept, and refreshed in the background; every other request keeps today's network-first rule, but the page itself waits 1.5 s for the network and not 4, since until it is there nothing can be shown. So a second start shows the picture in the first frame, also offline. The four pictures are in `precache.json` like every asset.
- Bytes on a first visit: 131 KB + 53 KB (wide) or 118 KB + 25 KB (tall). `cover-*-debossed.webp` and `endpaper.webp` are not shipped.

## D3. The pen draws the axolotl

The mask's paths are revealed along their length (`stroke-dashoffset`, CSS animation, no script per frame):

| Part | Starts at | Lasts | Curve |
|---|---|---|---|
| wait | cover picture shown | 300 ms | – |
| `outline`, tail tip to nib | 300 ms | 1500 ms | ease-in-out |
| gills | 1500 ms | 500 ms | ease-out |
| face | 1900 ms | 200 ms | linear |
| pen | 2100 ms | 300 ms | ease-out |
| body (the shallow press) | 2200 ms | 300 ms, opacity | linear |
| **glint**: a soft band of light, 18% of the engraving's width, crossing it once from upper left to lower right, clipped to the press layer, at most +12% lightness | 2500 ms | 700 ms | ease-in-out |

**The learner is never held back for the drawing.**

| When the app is ready | What is seen |
|---|---|
| before the cover picture has been up 400 ms (a warm start) | the cover with the whole engraving, shown at once; the cover opens at 400 ms. No drawing, no glint |
| during the drawing | whatever is undrawn fades in over 150 ms, then the cover opens. No glint |
| after the drawing | the cover opens at once |

So the fixed cost of a start is at most 400 ms of closed cover, 150 ms to finish the engraving, the 180 ms hand-over and the turn itself.

## D4. From the page to the app

1. Flutter starts under `#cover`. `EscribaBootstrap` builds `CoverOpening`, which draws the same closed notebook with `ClosedCoverLayout` (wood from `WoodPainter`, the shadow, cover and press pictures, `SpiralPainter`) and reports its first painted frame and the cover's place through `window.__escribaCover.up()`.
2. The page keeps drawing. When `startEngines()` has finished, the first card (or scribble) is built off-stage and its fonts are loaded, `CoverOpening` calls `window.__escribaCover.finish()`: the page completes the engraving by D3's table, then fades `#cover` out over 180 ms and removes it. Under it is the same notebook in the same place, on the same desk (measured: 1.5 of 255 mean difference at 390×844, from resampling).
3. `CoverOpening` then plays D5.

On native builds and in tests there is no page layer: `CoverOpening` draws the closed cover from its first frame, shows the whole engraving, and opens as soon as the app is ready, 400 ms after its first frame at the earliest.

**Nobody is locked out.** An app from before the cover (an old `main.dart.js` kept by the browser or by `sw.js` under a new page) never calls `up()`: a script of its own removes `#cover` 1.5 s after `flutter-first-frame`. An error in the cover's script removes the cover. The app waits at most 1.5 s for its pictures and 3 s for the page, and opens whatever fails.

## D5. The cover turns

One `AnimationController`, run once with `forward()`, then disposed. The open notebook is built underneath from the first frame of the turn.

| | Landscape | Portrait |
|---|---|---|
| Axis | the spine | the left edge, at the spiral |
| Movement | the cover turns 0° to −180° over the first 650 ms with the perspective of `PageFlip`; its back is a picture of the open notebook taken when the turn starts, so the tabs may come out only once it lies | the cover turns 0° to −90° and is gone: it folds round behind the notebook, where `CoverPainter` already shows its edge |
| Faces | front: the leather with its engraving. Back (after 90°): the left page of the open spread, as `PageFlip` shows the back of a leaf | front only |
| Duration, curve | 900 ms, `Curves.easeInOutCubic` | 600 ms, `Curves.easeIn` |
| Tabs, tags, stickers | slide out from under the page edges over the last 250 ms (their protrusion from 0 to full, easeOut) | the same |
| Shadow | the closed notebook's shadow widens into the open notebook's over the whole turn | the same |

The turn lands on **the last exercise**: `Section.practice` with the stored mode and leaf (D7). It never lands on Settings, Progress or another section, whatever was open when the app was closed. Speech and the automatic check start only when the turn has ended (`vm.setCardShown(true)` is called then).

## D6. Starts that are not ordinary

| Start | What is seen |
|---|---|
| **Slow** (engine or data still loading after the drawing) | The finished, still cover. Nothing moves and no frame is drawn. After 8 s a torn slip of ruled paper, 236×58, lying on the lower part of the cover (below its edge there is no room), in Kalam pencil: "still fetching the pages…". No spinner, no bar |
| **Offline, visited before** | As an ordinary start: everything comes from the service worker's cache |
| **Offline, never visited** | The browser's own error page; the app cannot help there |
| **The engine does not arrive** (`flutter_bootstrap.js` or `main.dart.js` fails; or nothing has called `up()` 20 s after the app's script came, or 90 s after the start: a slow download must not be thrown away by a reload) | The slip reads "the notebook needs the network once more. tap to try again"; `#cover` takes pointer events and a tap reloads the page |
| **The data does not open** (`startEngines` throws) | The Flutter slip, in red pen: "the notebook didn't open" and the error on a second line; a tap retries `startEngines`. The cover stays closed |
| **Storage is not persistent** | Opens as usual; Settings already says "not saved!" |
| **No exercise to land on** (no language chosen) | Lands on Practice, which shows "nothing to learn" with its way to Languages, as today |
| **Reduced motion** (`prefers-reduced-motion` in the page, `MediaQuery.disableAnimations` in the app) | No drawing, no glint, no turn. The cover with its whole engraving, then the open notebook in one frame when ready; `#cover` is removed without a fade |
| **Rotation or resize while closed** | Both layers lay out again from the new size; the drawing goes on |
| **Rotation during the turn** | The turn jumps to its end |

## D7. Data

| Key | Where | Value |
|---|---|---|
| `open.last` | `profile.settings` | `{"leaf": "now" \| "scribble"}`. Written when the learner opens the card or a scribble. The mode (mix, letters, words, review) is already stored by `practice-modes` ("Focus is stored") |

Until the Scribbles page exists (`scribblePageReady` in `bootstrap.dart`), a stored `scribble` opens Mix.

The page layer reads only `escriba.cover` (D1).

## D8. Files

**Owned:** `web/index.html`, `web/sw.js`, `lib/app/bootstrap.dart`, `lib/app/app.dart`, `lib/notebook/opening/closed_cover.dart`, `cover_opening.dart`, `cover_page.dart` with its `_stub` and `_web` (the two calls into the page), `slip.dart`, `assets/cover/` (four files copied from `docs/research/cover-art/`: two covers, two press layers, and a `NOTICE.txt`; the strokes are inlined in the page), `test/app/opening_test.dart`.

**Touched at a seam:** `lib/notebook/notebook.dart` only through `Notebook(initial:)` and the tab protrusion factor (`Notebook(reveal: Animation<double>?)`), both added in wave 0; `lib/notebook/spiral_painter.dart` (`closed`); `pubspec.yaml` under its comment line; `lib/app/services.dart` to read and write `open.last` (two lines).

`nf-drive-draft` does not touch `web/index.html`.

## D9. Replaces

| Where | What | Becomes |
|---|---|---|
| `lib/app/bootstrap.dart` | `LoadingNotebook` ("opening your notebook…") and the key `loading` | removed; `CoverOpening` |
| `design-learning-runtime`, notepad-shell, "Notebook on a desk" | stands; the notebook may now also be closed | "Closed notebook on the first paint" |
| `design-learning-runtime`, notepad-shell, "Sticky-tab navigation with page flips" | landing on "now" stands for taps; the start follows "The cover opens onto the last exercise" | |
| `design-learning-runtime`, notepad-shell, "Installable offline PWA" | stands; cover pictures are cache-first | "The cover is there offline" |

## D10. Reduced motion

D6's row. In short: whole engraving, no glint, one frame from closed to open.

## D11. Tests

`test/app/opening_test.dart`:

1. `ClosedCoverLayout` for the five screens of D1 equals the table; in landscape `C.left` is the spine and `C` is inside the open notebook's cover; in portrait `C` contains the page.
2. With a start that completes after 50 ms: the engraving is whole at once and the turn starts at 400 ms. With one that completes at 1 s: the turn starts then. With one at 5 s: the turn starts at once.
3. Before, during and after the turn the right page's rectangle (landscape) and the page's rectangle (portrait) are the same, and the spiral's rectangle does not change.
4. The turn lands on Practice with the stored mode; with `open.last.leaf = scribble` on a scribble; never on another section.
5. Reduced motion: one frame from closed to open, no ticker.
6. `startEngines` throws: the red slip, the cover closed, a tap retries.
7. After the turn: `expectIdle` (no frame, no ticker, no repaint). While the cover is closed and the drawing is done: the same.
8. No widget with the key `loading` exists.

`test/offline_wiring_test.dart`: `index.html` has all of `#cover` before `<body>`, the guard in its own script, no external URL; `sw.js` answers `assets/assets/cover/` from the cache first.

End to end (host browser, one run each at 1180×820, 820×1180, 390×844): a screenshot at first paint shows the cover at `window.__escribaCover.rect()`; screenshots just before and after `#cover` is removed differ only by resampling; the right page does not move between the last closed frame and the first open one.
