# Browser end-to-end check (task 10.3)

A manual / CDP-driven check of the release build in a real browser:
calibration, then one practice card per target script, each written with
synthetic pen strokes and graded.

## 1. Build and serve

```bash
flutter build web --release
# serve build/web (the host preview, preview.publish, or any static server)
```

Open the app with **`?e2e=1`**, e.g. `http://www.escriba.localhost/?e2e=1`,
at 1194×834 dpr 2 (iPad Air landscape) and once at 390×844 (phone).
Use a fresh profile (or clear site data) so calibration shows.

`?e2e=1` (see `lib/app/e2e.dart`):

- switches Flutter semantics on, so controls appear in the DOM as
  `<flt-semantics>` nodes; controls with a string key carry it as
  `flt-semantics-identifier` (`calibration-done`, `practice-check`,
  `practice-next`, `tab-<section>`, the ticks of the Languages page
  `understand-box-<tag>` and `learn-box-<tag>` (`en`, `ja`, `zh-Hans`, ...),
  and the writing surfaces
  `slot-calibration`, `slot-known`, `slot-target` / `slot-target-rtl`);
- prints events to the console:

| line | when |
|---|---|
| `escriba:e2e ready` | hook on |
| `escriba:e2e catalog loaded scripts=<n>` | bundled catalog parsed |
| `escriba:e2e repository opened idb` (or `memory`) | storage ready (`memory` = IndexedDB unavailable) |
| `escriba:e2e calibration shown letters=6` | first visit, no baseline |
| `escriba:e2e calibration letter done <i>/6` | after each "done" |
| `escriba:e2e calibration stored lpm=<x> sps=<y>` | baseline saved (`… unusual raw=<lpm> dropped=<n>` when letters over 8 s were dropped or the pace was clamped to 10–120 lpm; Settings then says "pace looked unusual — measure again later") |
| `escriba:e2e card shown <script>:<itemId> level=<level> planned=<n>` | each card |
| `escriba:e2e auto-check commit reason=<complete\|idle\|stall\|manual\|slotChange> class=<complete\|plausible\|incomplete\|overfull>` | the attempt is committed for grading |
| `escriba:e2e attempt graded legible=<bool> <script>:<itemId> reason=<reason>[ retry]` | after the automatic check or "check" |
| `escriba:e2e attempt recorded <script>:<itemId>[ retry]` | stored (after the grace window for automatic checks, at once for "check") |
| `escriba:e2e auto-check reopened` | pen-down or undo within the grace window |
| `escriba:e2e session finished done=<n>` | no more cards |

## 2. Drive it

Evaluate `tool/e2e/strokes.js` in the page once (CDP `Runtime.evaluate`, or
`browser.eval`); it defines `window.escribaE2E`. Then, each call with
`awaitPromise: true`:

```js
await escribaE2E.ids()                           // what is on screen
// Calibration: six letters, each written then "done".
for (let i = 0; i < 6; i++) {
  await escribaE2E.write('slot-calibration', 'n');
  await escribaE2E.tap('calibration-done');
  await escribaE2E.sleep(300);
}
// One card per target script (default targets: Arabic, Cyrillic, ...):
await escribaE2E.write('slot-known', 'o');       // box 1: the known letter
await escribaE2E.write('slot-target', 'cross');  // box 2 ('slot-target' matches -rtl too)
await escribaE2E.waitForVerdict();               // checked automatically (≤ 8 s)
// or, to check at once: await escribaE2E.tap('practice-check');
await escribaE2E.tap('practice-next');
// repeat until a card for every target script was shown
```

Shapes: `o l i c n cross one zigzag`, or pass strokes as arrays of `[u, v]`
points in the slot's square lesson box (0..1, y down). Strokes are
`PointerEvent`s with `pointerType: 'pen'`, varying pressure and tilt, a short
hover before pen-down and real time between samples, dispatched on
`<flutter-view>`.

## 3. Pass criteria

1. Console shows `catalog loaded`, `repository opened idb` (memory is
   acceptable only in a private window), `calibration shown`.
2. Ink appears where the strokes were drawn; the page does not scroll.
3. After the sixth letter: `calibration stored` with lpm > 0, then
   `card shown`.
4. For each target script in the profile: a `card shown <script>:…` line and,
   after check, `attempt graded legible=…` (true or false; synthetic shapes
   are usually not legible, the point is that grading runs), with the red-pen
   verdict on the page.
5. The tally reads `n / <planned>` with `<planned>` matching the
   `card shown … planned=` value (not 80).
6. Idle performance: on an idle page (calibration, a card, any section)
   `Page.captureScreenshot` returns in well under a second, and a DevTools
   Performance recording of a few idle seconds shows no Flutter frames
   (no `drawFrame` / raster work). Frames appear only while writing, during a
   page turn or a short mark animation.
7. No uncaught errors in the console.
