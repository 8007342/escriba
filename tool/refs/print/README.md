# Print reference strokes: Latin, Cyrillic, Greek, Devanagari, Hebrew

Writes `assets/refs/latn`, `cyrl`, `grek`, `deva` and `hebr` from the researched stroke order and the model fonts. The program is `print-refs` in `tool/refs/arabic`, which shares its centreline code with the Arabic tool.

```bash
cd tool/refs/arabic
cargo run --release --bin print-refs -- ../../.. --sans <NotoSans-Regular.ttf> --preview ../../../docs/research/print-stroke-order  # everything
cargo run --release --bin print-refs -- ../../.. --preview /tmp --grid क B   # try letters, writes no assets
cargo run --release --bin print-refs -- ../../.. --set hebr --preview /tmp   # one set only, the others keep their files
```

- `docs/research/{latin-cyrillic,greek,hebrew-devanagari}-stroke-order/ductus.json`: order, direction and sources. A letter is looked at when it is `ready` (two sources agree) or carries `demo_evidence` (`two sources`, `one source` or `general rule`: shown, with the weaker evidence named in the asset's `evidence`). A letter named on the command line is tried whatever its state.
- `templates.json` and `templates-<set>.json`: where the waypoints lie on these fonts, and the letters on hold with the reason.
- `NOTICE-<set>.txt`: a notice the source asks for, copied beside the set. Hebrew's order is that of one MIT-licensed source: beta, never graded.
- `marks.json`: letters made by rule, the base letter's strokes first and then the mark (á ñ ç ё й ά ...). The mark is the ink the base letter does not explain; the asset names both in `composedFrom`.

`--sans`: the app's `assets/fonts/script/NotoSans-Regular.ttf` is a subset without ș ț and the Macedonian letters. For a full run, take the Noto Sans variable font from github.com/google/fonts (`ofl/notosans`) and make the regular instance; its outlines are those of the subset:

```bash
uv tool run --from fonttools fonttools varLib.instancer 'NotoSans[wdth,wght].ttf' wght=400 wdth=100 -o NotoSans-Regular.ttf
```

A letter is written only if every stroke stays on the ink and all ink is near a stroke; the rest is listed. That does not prove the order: look at the sheets. On them a stroke runs from red to blue with arrows, green marks its numbered start, and a red bar means "no demo".

Cyrillic and Greek files carry `borrowedFrom` where their evidence was partly measured on the Latin letter or digit of the same shape.

## A new alphabet

1. Research: a `ductus.json` with, per letter, the strokes in order (rough waypoints in the letter's box), the sources, and `ready` or `demo_evidence`.
2. A line in `SETS` (script id, font, research folder) and `- assets/refs/<id>/` in `pubspec.yaml`.
3. `templates-<id>.json`: waypoints for the letters whose rough ones miss the font. Try them with `--grid`, look at the sheet, correct, repeat. Ruled letters take a minute each, round ones a few tries.
4. Accented letters: a table in `marks.json`, no drawing.
5. The app shows a set once its script names it in `refSets` with `demoOnly` (`lib/app/script_info.dart`).
