# Fitted reference strokes: Arabic, and print

Two tools share `src/lib.rs` (drawing, thinning, walking the centreline): `arabic-refs` (the default, below) and `print-refs` for printed Latin, Cyrillic and Devanagari, described in `../print/README.md`.

## Arabic

Writes `assets/refs/arab/` from the researched stroke order and the model font.

```bash
cd tool/refs/arabic
cargo run --release -- ../../.. --preview /tmp/sheet.png      # everything
cargo run --release -- ../../.. --preview /tmp/one.png باب    # try a word, writes no assets
```

- `docs/research/arabic-stroke-order/ductus.json`: order and direction, with sources.
- `templates.json`: waypoints that differ on this font, and the forms on hold with the reason.

On the sheet a stroke runs from red to blue, late strokes are orange, green marks a pen-down and a red bar means "no demo". A text gets a demo only when every letter form has two sources and is not on hold, the path stays on the ink and covers it, the dots add up, and every loop turns clockwise. Two exceptions are written in ductus.json as `loop`: the final ه and ة turn counter-clockwise (up the stem, round to the left), and the two strokes of لا cross, so nothing goes round the eye at its foot. لا is fitted as one figure, and the mark of ك on its own centreline, after the body. `BOXES=1 ZOOM=8` with a few texts prints where each letter's box lies on the sheet, to place waypoints. The rest is listed with its reason.

## Hindi words

`deva-words` composes whole Hindi words into `assets/refs/deva_words`, from the letters `print-refs` wrote and the signs in `tool/refs/print/deva-marks.json`, with one headline at the end. Run it after `print-refs`:

```bash
cargo run --release --bin deva-words -- ../../.. --preview /tmp/words.png
```
