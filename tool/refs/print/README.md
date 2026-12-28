# Print reference strokes: Latin, Cyrillic, Devanagari

Writes `assets/refs/latn`, `cyrl` and `deva` from the researched stroke order and the model fonts. The program is `print-refs` in `tool/refs/arabic`, which shares its centreline code with the Arabic tool.

```bash
cd tool/refs/arabic
cargo run --release --bin print-refs -- ../../.. --preview ../../../docs/research/print-stroke-order  # everything
cargo run --release --bin print-refs -- ../../.. --preview /tmp --grid क B   # try letters, writes no assets
```

- `docs/research/{latin-cyrillic,hebrew-devanagari}-stroke-order/ductus.json`: order, direction and sources. Only letters marked `ready` are looked at.
- `templates.json`: where the waypoints lie on these fonts, and the ready letters on hold with the reason.

A letter is written only if every stroke stays on the ink and all ink is near a stroke; the rest is listed. That does not prove the order: look at the sheets. On them a stroke runs from red to blue with arrows, green marks its numbered start, and a red bar means "no demo".

Cyrillic files carry `borrowedFrom`: their evidence was partly measured on the Latin letter or digit of the same shape.
