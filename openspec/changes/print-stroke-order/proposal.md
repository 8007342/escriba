# Proposal: Stroke order for printed Latin, Russian and Hindi

## Why

Han, kana, Hangul and Arabic cards can show how a letter is written. Printed Latin, printed Russian and Devanagari cards show only the finished shape: where the pen starts, which way a bowl turns and when the headline comes is left to guessing. The research for these scripts is done, and for part of the letters two sources agree.

## What Changes

- **Stroke-order demos** for 31 Latin forms, 20 Russian forms and 20 Devanagari letters, fitted to Noto Sans and Noto Sans Devanagari.
- **Only what two sources settle.** 77 letters are marked ready; six of them are held back because the model font or the wording leaves the path open. Everything else keeps its card as it is, without a "show me" button.
- **Shown, never judged.** Stroke order and count do not reach the grader, the automatic check, hints or any verdict.
- **Borrowed evidence is marked.** The Russian letters rest partly on Latin letters of the same shape; every file says so.
- **One hand.** The strokes fit one model font; a learner who chose another hand gets no demo.

## Out of scope

- Hebrew: the app teaches block letters, and only cursive has evidence.
- Latin letters whose start is agreed but whose stroke count has one source: f z D E F G I J L Q R S T U V W Z 0 2 3 4 6 7 9.
- Accented letters, matras, conjuncts and whole words.
- Demos for the school hand (Kalam), the default model of Latin.

## Impact

- New: `tool/refs/print/`, the `print-refs` program beside the Arabic one, `assets/refs/{latn,cyrl,deva}/`.
- Changed: `ScriptInfo` (three show-only reference sets and the font they fit), the demo's numbers when two strokes start at one point.
- Evidence: `docs/research/latin-cyrillic-stroke-order/ductus.md`, `docs/research/hebrew-devanagari-stroke-order/ductus.md`. No teacher or native writer has reviewed it.
