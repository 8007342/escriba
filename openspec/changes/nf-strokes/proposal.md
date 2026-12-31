# Proposal: Strokes for Chinese and Japanese words, Taiwan order, and Hebrew block letters

## Why

Chinese and kana words never show stroke order, although every taught character has stroke data: the code passes no text for a word (`_loadDemo`). Traditional Chinese is graded by the mainland order, so a learner writing 我 the Taiwan way is told to watch the demo. Six small kana have no file. Hebrew block letters have no demo at all. Each Chinese track also offers words spelled in the other script. Research: `docs/research/cjk-hebrew-strokes/README.md` (R).

## What changes

- Word cards of square-cell scripts show stroke order, character by character.
- Six small kana (ゃゅょャュョ) get stroke files.
- Traditional Chinese gets the Taiwan order for 我 國 學 as canonical, with the mainland order accepted.
- Hebrew block letters show the one open stroke order, marked beta, never graded.
- Two defects are fixed: words of the other Chinese script, and kanji that could silently fall back to Chinese order.

## What this replaces in other changes

`fluid-learning-tts-and-ml` neural-handwriting-engine "Complete open kana stroke references and exact glyph lookup" is completed (the six kana). `arabic-stroke-order` "Sourced references only" stands; Hebrew is shown under its beta rule, not as sourced. See design.md, "Replaces".

## Out of scope

More characters than are taught today (R §1, "If the packs grow"); demos for words of scripts that are not in cells (Hebrew, Latin, Cyrillic, Greek); Hangul words; a Taiwan-form font for 花.

## Capabilities

### New capabilities
- `stroke-data`: word demos, Taiwan order, small kana, Hebrew block letters, the two fixes.

## Impact

`lib/app/demo_loader.dart`, `lib/app/script_info.dart` (entries `hant`, `hebr`, `jpan`), `lib/app/adapters.dart` (`wordEntriesFor`), `lib/grading/word_grader.dart`, `lib/app/view_models.dart` (`StrokeDemoView.charStarts`), `lib/notebook/pages/stroke_demo.dart`, `tool/refs/`, new `assets/refs/hant/`, `assets/refs/hebr/`, six files in `assets/refs/kana/`. About 32 KB of assets.
