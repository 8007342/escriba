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

`stroke-dashoffset`, a mask and `left` are painted by the main thread. Only opacity and transform are not. So the finished engraving is cut once, on a canvas, into some 100 short pieces along its strokes and 1 for the rest (the body's shallow press), no pixel in two of them; each fades in as the pen passes. Over them lie half as many pieces in the colour of light that come up with the pen and fade within half a second: the ink is wet, then sets. A point of light is the pen's tip.

- **No delays.** WebKit gives an animation to the compositor only when its active time begins, and that needs the main thread. So every animation begins at once, lasts as long as the whole drawing, and has its moment in its keyframes. For the same reason no `steps()` and no playback rate.
- **Strokes as numbers** (`INK`, 2.2 KB, made by `docs/research/cover-art/src/ink.lua`) instead of SVG paths (10.5 KB).
- **Rhythm.** Eyes, smile, six gills as quick flicks, the outline from the tail's tip to the nib, then the pen. Between strokes the light lifts off (larger, fainter) and comes down again. Within a stroke the speed goes with the cube root of the radius of the bend, as measured of hands, and starts and ends at rest. 3.0 s in all, 2.5 before; nobody waits for it.
- **Ready early** (`hurry`, called by the app as it makes its last preparations, else by `finish`): what is left is played in the same order within 320 ms. Before: it faded in within 150 ms.
- **Late.** Each 6 s a soft band of light crosses the pressed lines in 2 s; one animation of 90 s, then still.
- **Not chosen:** a worker with OffscreenCanvas. Safari has it only since 16.4, whether its frames reach the screen without the main thread could not be measured here, and it needs a fallback that stutters. Opacity needs none.

Reduced motion, no picture, a page that is turned while closed: the whole engraving at once, as before. A cover that the app finds elsewhere is moved with its drawing and not drawn anew.

## D3. The turn

Once the notebook is built under the cover, while the page still shows ink:

1. `hurry()`.
2. The left page's picture is taken (only that half).
3. The turning cover is built and, on the web, rehearsed: one frame each at four angles, so that its shaders and textures are there. Then back to 0, where it looks like the closed one.
4. It waits for three even frames, at most 700 ms.
5. `finish()`: the page goes, the cover turns.

The turn has its own clock: a frame moves it on by what has passed, but never by more than 34 ms.

`RasterizedPaint` shares the last large pictures, so that the closed notebook's desk and the open one's are one.

## D4. The iPad app

Same code from D3, without a page: the closed cover has the whole engraving, the picture is made by the graphics card at once, and there is no rehearsal (Impeller compiles its shaders beforehand).

## D5. Seams

An older page under a new app has no `hurry`: `finish` does it all. An older app under this page calls `finish`, which hurries by itself.
