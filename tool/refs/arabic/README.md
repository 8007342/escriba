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

On the sheet a stroke runs from red to blue, late strokes are orange, green marks a pen-down and a red bar means "no demo". A text gets a demo only when every letter form has two sources and is not on hold, the path stays on the ink and covers it, the dots add up, and every loop turns clockwise. The rest is listed with its reason.
