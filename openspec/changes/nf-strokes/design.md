# Design: Strokes for words, Taiwan order, small kana, Hebrew

Everything here follows `docs/research/cjk-hebrew-strokes/README.md` (R); section numbers refer to it. Nobody who writes Chinese, Japanese or Hebrew has reviewed the data, and the app says so (Settings, "What is beta").

## D1. Layout

This change draws nothing new on the page. The demo is step 6 of the hint sequence (`nf-hint-breathing`), in the writing box of `nf-practice-page`:

| Screen | Box for a 2-character word (cell × 1.10) | Stroke numbers |
|---|---|---|
| iPad landscape | 312×156 | 11 px, as today |
| iPad portrait | 312×156 | 11 px |
| phone | 208×104 (fitted to the width) | 10 px |

A word of `n` characters is `n` cells side by side, one em each, centred on the frame: the grader's `cellFrames` (R §4).

## D2. Word demo

In `loadDemo` (`lib/app/demo_loader.dart`, moved there from `_loadDemo` in wave 0), for a word card of a script with `info.cjk`:

1. Split the text into characters, spaces dropped. Load each with `s.refs(char, info.refSets)`. If any is missing: no demo for the word.
2. Fit each character alone, as single cards do: `fitStrokes(strokes, await s.modelInk(char, font))`.
3. Move character `i` of `n` to its cell: add `i + 0.5 − n/2` to every x.
4. Join in reading order.
5. Return `StrokeDemoView(glyph: word.text, strokes, charStarts, beta)` with `beta` true when any character is beta. Check `identical(card, current)` after each await.

`StrokeDemoView` gains `charStarts: List<int>` (index of each character's first stroke; `[0]` for a letter). `StrokeOrderDemo` uses it: numbers restart at 1 in each character, a finished character loses its numbers, and the sweep of `nf-hint-breathing` D3 can go character by character.

Hangul files are in cell space (`isCellSpace`): Hangul words are left out of this step. A card of a second hand (`c.hand != null`) still returns no demo.

**Shown, not judged by this.** `_refStrokes` stays null for words. `WordGrader` already loads the references itself and judges order per cell; the demo changes no verdict.

**Timing** (today's `demoDurationFor`): 你好 6 s, 日本語 10 s, 中國文學 16 s. The pencil icon replays.

## D3. Small kana

`tool/refs/refs.lua`: add ゃ ゅ ょ ャ ュ ョ to `kana_set`, from KanjiVG r20250816 (CC BY-SA 3.0, covered by the notices already in `assets/refs/kana`). 6 files, 6,105 bytes. Their cells in a word are then judged for order like every kana.

## D4. Traditional: Taiwan order first

- New folder `assets/refs/hant` with 我 國 學 from AnimCJK `graphicsZhHant.txt` (Arphic Public License), commit `5bcfadee`. Canonical order: Taiwan. Accepted as well, the mainland order, as index lists (0-based): 我 `[0,1,2,3,4,6,5]`, 國 `[0,1,2,3,4,5,6,7,9,8,10]`, 學 `[4,5,6,7,0,1,2,3,8,9,10,11,12,13,14,15]`.
- 花 stays as shipped (7 strokes): the model font draws the joined grass top, and eight strokes would not lie on the grey letter.
- `hant` gets `refSets: ['hant', 'han', 'strokes']`.
- `WordGrader` looked references up with `ScriptInfo.refSetsForGrading('hani')`, which returns the Simplified sets. `gradeWord` and `estimateWord` take the track id (`c.script`) for the lookup and keep `hani` for thresholds.
- Licence duty (R §6): `refs.lua` writes a `modified` field (date and what was changed) into every file it writes from Arphic-licensed data, the shipped `han` files included, and `ARPHICPL.TXT` stays beside them.

## D5. Hebrew block letters

- Copy `docs/research/cjk-hebrew-strokes/templates-hebr.json` to `tool/refs/print/`. In `print-refs.rs`: a `hebr` line in `SETS` (`NotoSansHebrew-Regular`, ductus `hebrew-devanagari`), the array branch of `ready` takes the set's letter range (א to ת), and `forms.block` is read. The tool copies `tool/refs/print/NOTICE-hebr.txt` beside the set, and `--set hebr` leaves the other sets alone. In `ductus.json` the 27 block forms get `"demo_evidence": "one source"`; `ready` is not set.
- Output: `assets/refs/hebr/` (27 files and an index, 22,825 bytes) with a `NOTICE.txt` carrying the MIT notice of `motizzle/how-to-write-letters` (commit `62dba106`, "Copyright (c) 2026 Moti Sorkin") and the sentence that the fit to Noto Sans Hebrew, the roof of ו and the base of מ are ours.
- `script_info.dart`, `hebr`: `refSets: ['hebr']`, `demoOnly: true`, `demoFont: ScriptFontFamilies.notoSansHebrew`, and all 27 letters in `betaStrokes`.
- `demoOnly` keeps the set from the grader and the automatic check: the order is shown with the red "beta" mark and never judged. The project note that MIT is not an accepted licence for data is changed in `docs/research/app-stores/licensing.md` by one line recording the owner's decision.

## D6. Two defects

1. **Words of the other script.** `wordEntriesFor` (`lib/app/adapters.dart`) reads `it.examples` whatever their script and accepts both forms of an item. It uses `it.examplesFor(iso)` and only the forms of the track.
2. **Kanji falling back to Chinese.** `jpan` lists `han` last in `refSets`. Remove it: a kanji without its own file then shows no demo instead of a Chinese order. No taught kanji loses a demo (R §1).

## D7. States and transitions

None of its own. The demo plays as today inside step 6; with reduced motion all strokes show at once, and then every character keeps its numbers.

## D8. Data

| What | Where |
|---|---|
| 6 kana files | `assets/refs/kana/` |
| 3 Taiwan files with `accepted` orders | `assets/refs/hant/` |
| 27 Hebrew files, index, notice | `assets/refs/hebr/` |
| `modified` in Arphic-derived files | `assets/refs/han/`, `assets/refs/hant/` |

Nothing is stored for the learner.

## D9. Files

**Owned:** `lib/app/demo_loader.dart`, `lib/notebook/pages/stroke_demo.dart`, `tool/refs/`, `assets/refs/hant/`, `assets/refs/hebr/`, the six kana files, `test/app/word_demo_test.dart`, `test/grading/taiwan_order_test.dart`.

**Touched at a seam:** `lib/app/script_info.dart` (entries `hant`, `hebr`, `jpan` only); `lib/app/adapters.dart` (`wordEntriesFor` only); `lib/grading/word_grader.dart` (the lookup parameter); `lib/app/view_models.dart` (`charStarts`, added in wave 0); `pubspec.yaml` under its comment line; the offline file list (`tool/pwa/precache.sh` picks assets up by itself; check it).

## D10. Replaces

| Change, capability | Requirement | What happens |
|---|---|---|
| `fluid-learning-tts-and-ml`, neural-handwriting-engine | "Complete open kana stroke references and exact glyph lookup" | Completed by the six small kana |
| `design-learning-runtime`, practice-session | "Word grading" and the comment "no stroke order" in `_commitAttempt` | Words of square-cell scripts show order; the grader already judged it per cell |
| `design-learning-runtime`, handwriting-assessment | "Stroke order and direction" | Stands; Traditional accepts two orders for three characters |
| `arabic-stroke-order`, arabic-stroke-order | "Sourced references only" | Stands for graded sets. Hebrew is one unsourced order, shown as beta, never graded (the project's fixed rule) |
| `signature-and-beta-notes`, settings-notes | "What is beta" | Stands; its sentence on stroke orders now also covers Hebrew |

## D11. Tests

1. 學生 gives 21 strokes in two cells; the first 16 lie in the left one; `charStarts` is `[0, 16]`.
2. きょう finds its three characters.
3. A word with a missing character shows no demo.
4. `_refStrokes` stays null on a word card, and a word's verdict is the same with and without the demo.
5. 我 in either order is accepted on the Traditional track, alone and in a word; on the Simplified track the mainland order is the only one.
6. No Simplified word has a Traditional form, and the reverse (all 56 words of each track).
7. A Hebrew letter card shows a demo with the beta mark, and its assessment has no stroke-order key whatever the order written.
8. `jpan` no longer lists `han`; every taught kanji still finds a file.
9. Every file from Arphic data has `modified`; `assets/refs/hebr/NOTICE.txt` exists; the precache list holds the new files.
