# The closed notebook: cover art

Art for "Opening the app" in `plan/notebook-flow.md`, 2026-12-31. Nothing here is app code. See [contact-sheet.webp](contact-sheet.webp): top row iPad 1180 × 820, phone 390 × 844, and the phone again built from plain cover + press layer; bottom row the parts.

## Files

| File | Pixels | What it is |
|---|---|---|
| `cover-wide-debossed.webp` | 976 × 1380 | First picture for an iPad or desktop, engraving pressed in |
| `cover-tall-debossed.webp` | 620 × 1380 | First picture for a phone held upright |
| `cover-wide.webp`, `cover-tall.webp` | same | The same covers, no engraving |
| `press-wide.webp`, `press-tall.webp` | same | Only the light and shadow of the engraving, transparent elsewhere |
| `engraving.svg` | viewBox -50 0 1080 900 | One colour (`currentColor`); parts `line`, `gills`, `face`, `pen` |
| `engraving-body.svg` | same viewBox | Closed body silhouette, for the shallow press inside the line |
| `engraving-strokes.svg` | same viewBox | Centre lines for a draw-on mask |
| `placeholder-*.webp` | 36 high | About 100 bytes each; or use flat `#272F3F` |
| `endpaper.webp` | 720 × 1008 | Inside of the cover; or use flat `#F2EAD9` |
| `src/` | | Workflow and the scripts that made everything |

| File | Bytes |
|---|---|
| `cover-wide-debossed.webp` | 135100 |
| `cover-tall-debossed.webp` | 116268 |
| `cover-wide.webp` | 131210 |
| `cover-tall.webp` | 118350 |
| `press-wide.webp` | 53302 |
| `press-tall.webp` | 25130 |
| `endpaper.webp` | 45612 |
| `engraving.svg` | 32363 |
| `engraving-body.svg` | 9114 |
| `engraving-strokes.svg` | 10511 |
| `contact-sheet.webp` | 184892 |

## How they fit together

1. Show `#272F3F` or the placeholder, clipped to the cover's rounded rectangle.
2. Show a debossed cover. **Or**, to animate, show the plain cover with the press layer exactly on top, at the same size, and fade the press layer in. Plain + press looks nearly the same as the debossed picture.
3. To draw it on: mask the press layer with `engraving-strokes.svg`. `outline` starts at the tail tip and ends at the nib; reveal it along its length. The gill stems are wide enough to uncover the feathers. Then reveal the face, pen and body. The strokes were checked to cover the whole line and all gills.

**Which picture.** Two pictures, not one crop: the stitching and corners would be cut. Wide is 0.71 (width / height), tall is 0.45. Use the nearer one and stretch it to the cover; about 10% either way should not show. The preview stretches neither by more than 1%.

| In image pixels | Wide | Tall |
|---|---|---|
| Engraving viewBox, as pressed: left, top, width, height | 181, 344, 710, 592 | 143, 440, 432, 360 |
| Safe area inside the stitching: x, y | 146–926, 50–1330 | 146–570, 50–1330 |
| Clear strip for the spiral (left of the hinge) | 0–90 | 0–90 |

The nib touches the line at (755.3, 686.4) in SVG units; the pen's axis from there is (0.44, −0.898).

**The app still draws** the desk, the shadow (`CoverPainter`'s suits it) and the spiral. The coils and holes are not in the art, because their spacing follows the page height. In the preview they are an approximation of `SpiralMode.left`. Its holes sit 15 px inside the edge, on the clear strip.

**Colour.** Navy, a little lighter than the app's cover (`#26314A` to `#141A27`), so the press can be seen. The outline and rounded corners are in the alpha channel; the corner radius is about 14 px on the iPad preview, against 7 in the app.

## How it was made

**Leather and paper:** FLUX.2 klein 4B (`flux-2-klein-4b`, text encoder `qwen_3_4b`, `flux2-vae`), all Apache-2.0 and already on disk. `studio.run_workflow` with `src/leather-workflow.json`, 1088 × 1536, 4 steps, cfg 1, about 5 s each. Nothing was downloaded.

| Seed | Kept as | Prompt |
|---|---|---|
| 41 | leather, crop 990 × 1394 + 50 + 72 | Leather texture swatch, dark slate navy goatskin glued perfectly flat and taut on a board, orthographic scan from directly above, filling the entire frame. Regular fine pebbled grain, crisp and even across the whole picture, very soft cloudy patina from years of careful handling, matte. Uniform soft light from the upper left. No wrinkles, no folds, no creases, no scratches, no seams, no edges, no text. |
| 62 | endpaper, crop 1000 × 1400 + 44 + 68 | Seamless material photo of plain warm ivory cotton paper, flat, filling the frame, barely visible fibres, very even tone, soft light from the upper left. No folds, no stains, no edges, no corners, no text, no marks. |

Not kept: seeds 11, 12, 21, 22 and 51 to 53 (too blue, wrinkled or glossy, some with a spine), 42 and 43 (even but lifeless), 31, 32 and 61 (paper with edges, spots or yellower). Lesson: "swatch on a board" gave flat leather; "vintage leather" gave a jacket.

**Axolotl and pen:** drawn by `src/engraving.lua`, no model. The outline's width follows a broad nib held at a fixed angle.

**Cover:** `src/cover.rs` takes grain and creases from the photograph and adds colour, rounded edges, hinge, stitching, wear and the press, all lit from the upper left.

To rebuild, in a scratch folder holding the contents of `src/`:

```bash
magick SEED41.png -crop 990x1394+50+72 +repage -depth 8 leather.ppm
magick SEED62.png -crop 1000x1400+44+68 +repage endp.png
mkdir -p art && lua engraving.lua art
rustc -O cover.rs && rustc -O press.rs && sh build.sh && sh finish.sh OUTDIR   # OUTDIR needs engraving.svg from art/
```

Licence: the drawing and scripts are original, offered under the project's GPL-3.0. Whether model output carries copyright is unsettled.

## Weak points

- On a phone the gill feathers merge into leaf shapes and the pen's slit is barely visible. The animal and pen still read.
- The engraving is dark on dark by nature. On a dim screen it is quiet.
- The photograph's own creases cross the tail and the upper right. They look like real hide, but they are the same in both covers.
- Seen in previews only, not in the app or on a real iPad.
