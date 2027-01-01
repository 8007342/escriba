# Design

## The sentences
D1. The rules of `plan/scribbles-content.md`. A particle whose form depends on the answer's last sound stands behind the gap in its right form; it narrows the answer and never contradicts it. A sentence for which that leaves the answer open is changed.
D2. A letter's gap is one syllable block, a taught one where the word allows it. Blocks that are not taught have no item and are graded as a character.
D3. `reading` is Revised Romanization, made by `tool/scribbles/romanize_ko.lua` with the sound changes inside a word, so one word is always spelled one way.

## Build
D4. `tool/scribbles/vocab.lua` has one row per language: track, packs, fonts, and how its words behave (`join`: what may stand before or behind a word in the same token; `solid`: words are not divided by spaces; `marks`). `text.lua` holds what `build.lua` and the writers' `check.lua` both had a copy of.
D5. An answer is given away in Korean when it stands anywhere at the start of a written word, whatever particle follows.

## Page
D6. `ScribbleFace` is the one place in the app that knows a language: font, direction, line, whether its characters are square (the width of the box) and whether words are divided by spaces (where a line breaks). Korean is square and divided by spaces.
D7. The names in the Settings note come from the catalogue.

## Font
D8. GowunDodum is subsetted again with every syllable the sentences use; the build refuses a sentence with one that is missing.
