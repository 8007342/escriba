# Design: a smooth opening

Changes D3, D4 and D5 of `nf-opening`.

## D1. Measured before

Release build, Chromium on the host (iPad screen, 981×682 at 2.5, real graphics card), processor slowed by CDP, network 20 Mbit/s and 40 ms. Frames of the page's main thread, which drew all three parts. "Lost" is frames that should have been shown at 60 Hz and were not.

| Start | Ink: longest stop, lost of 150 | Wait: longest stop | Turn: longest stop, lost of 60 |
|---|---|---|---|
| second, 4× slower | 853 ms, 112 / 669 ms, 103 | 198 ms | 500 ms, 52 / 533 ms, 50 |
| second, 6× slower | 867 ms, 97 | 962 ms | 726 ms, 56 |
| first, 4× slower | 50 ms, 2 (the files are still coming) | 1467 ms | 589 ms, 55 |
| first, 6× slower | 50 ms, 3 | 1600 ms | 790 ms, 57 |

The turn lasts 900 ms: more than half of it was one frozen frame, then a jump. Where the time went, by the profiler: `Picture.toImageSync` reads the pixels back on the web. The wood of the desk was painted that way twice, and the whole screen once more for the back of the cover, in the frame before the turn.

## D2. The ink is the compositor's

`stroke-dashoffset`, a mask and `left` are painted by the main thread. Only opacity and transform are not. So the finished engraving is cut once, on a canvas, into some 50 pieces along its strokes and 1 for the rest (the body's shallow press). Neighbours overlap and fade into each other, so that together they add up to the engraving pixel by pixel: pieces cut edge to edge showed hairlines in WebKit. Each fades in as the pen passes. Over them lie about half as many pieces in the colour of light that come up with the pen and fade within half a second: the ink is wet, then sets. A point of light is the pen's tip.

- **No delays.** WebKit gives an animation to the compositor only when its active time begins, and that needs the main thread. So every animation begins at once, lasts as long as the whole drawing, and has its moment in its keyframes. For the same reason no `steps()` and no playback rate.
- **Strokes as numbers** (`INK`, 2.2 KB, made by `docs/research/cover-art/src/ink.lua`) instead of SVG paths (10.5 KB).
- **Rhythm.** Eyes, smile, six gills as quick flicks, the outline from the tail's tip to the nib, then the pen. Between strokes the light lifts off (larger, fainter) and comes down again. Within a stroke the speed goes with the cube root of the radius of the bend, as measured of hands, and starts and ends at rest. 3.0 s in all, 2.5 before; nobody waits for it.
- **Ready early** (`hurry`, called by the app as it makes its last preparations, else by `finish`): what is left is played in the same order within 320 ms. Before: it faded in within 150 ms.
- **Late.** Each 6 s a soft band of light crosses the pressed lines in 2 s; one animation of 90 s, then still.
- **Not chosen:** a worker with OffscreenCanvas. Safari has it only since 16.4, whether its frames reach the screen without the main thread could not be measured here, and it needs a fallback that stutters. Opacity needs none.

Reduced motion, no picture, a page that is turned while closed: the whole engraving at once, as before. A cover that the app finds elsewhere is moved with its drawing and not drawn anew.

## D3. The turn, on the web

Prepared by the app alone, the turn no longer froze, but at 4× slower each of its frames still took 50 to 100 ms: the whole screen is painted anew for each. So the page turns its own cover, with the same geometry, shading and times as `CoverOpening`, as transform and opacity (`window.__escribaCover.turn`).

1. `hurry()`.
2. In landscape the app makes a picture of the left page only, at most 1.5 pixels to a point, and gives its bytes to the page for the back of the cover.
3. The app takes its closed cover away: the open notebook lies painted under the page.
4. `turn(...)`: when the ink is done the cover turns (650 ms, portrait 600), then fades in 140 ms onto the real page. The tabs come out meanwhile, drawn by the app.

The desk on the left stays the page's until the cover lies. Turned or resized meanwhile: the page's cover goes at once and the notebook is open. Nothing heard from the page for 3 s: `finish`, and it is open.

After the drawing, one picture takes the place of the pieces (78 canvases, 4 MB at 2×), and their memory is given back. If cutting them takes more than 400 ms the whole engraving fades in instead.

## D4. The turn in the iPad app, and under an older page

`CoverOpening` turns its own cover. Its picture and the turning cover are made before it starts, it waits for three even frames (at most 700 ms), and its clock goes on by at most 34 ms a frame: a late frame delays the turn and is not jumped over. The notebook underneath is no longer built anew at each step of the opening.

`RasterizedPaint`: the same constant painter at the same size has one image, so the desk is painted once and not twice, and the coils are not painted again in the middle of the turn.

Not done for the iPad: the ink. There the closed cover has the whole engraving from its first frame, as before; Flutter has no animation that runs without its own thread.

## D6. Measured after

As D1. "Page" is the page's own thread, as busy as before; "screen" is the beat of the browser's compositor, read from a worker, which now draws all three parts. The browser tool allows no trace, so the compositor's frames are not counted directly.

| Start | Ink: page / screen | Turn: page / screen | App ready to cover moving |
|---|---|---|---|
| second, 4× | 600 ms / 19 ms, 0 lost (one run of three: 92 ms, 5) | 83 ms / 18 ms, 0 lost | 0.42 s (before 0.3, then 0.5 frozen) |
| second, 6× | 900 ms / 44 ms, 2 lost | 83 ms / 17 ms, 0 | 0.64 s (before 0.4, then 0.7 frozen) |
| second, not slowed | 234 ms / 31 ms, 1 lost | 17 ms / 17 ms, 0 | 0.32 s (before 0.33 by its timers) |
| first, 4× | 217 ms / 188 ms at its very start, 10 lost | 67 ms / 17 ms, 0 | 0.46 s |
| first, 6× | 262 ms / 178 ms at its very start, 15 lost | 134 ms / 17 ms, 0 | 0.70 s |

## D5. Seams

An older page under a new app has no `hurry` and no `turn`: `finish` does it all and the app turns its cover. An older app under this page calls `finish`, which hurries by itself.

## After a look in WebKit

- The page leaves the safe area free, as the app's `SafeArea` does, so the cover no longer moves on a first start. Flutter passes those insets on the web from 3.50 (the release's); an older local Flutter does not, and there the cover still moves on a screen that has them.
- `.low` has the leather's colour behind its small picture, which is not decoded yet in the first frame.
- `sw.js` answered only when the copy of a file was written, or after 4 s; a failed write made the answer fail. Now the copy is made on the side. This fits the one start in five fast reloads that had not ended after 6.3 s, but that start was not reproduced.
