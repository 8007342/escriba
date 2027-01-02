# Design: Pace by distance

Research and numbers: `docs/research/pace-by-distance.md`.

## Decisions

- **D1 Nearness** (`lib/learning/nearness.dart`): `script` and `language`, 0 to 1, from the learned language and all understood ones. The planner gets one per track; without one (children, old tests) nothing changes. It is worked out when a planner is made and never stored, so a learner with progress gets the new pace at once, and a language ticked later counts.
- **D2 The same alphabet, Latin**: no probe. All letters of the own languages are presumed known. Words hold them; a letter counts as placed when a word with it was right. One missed in a word is asked alone next; missed alone three times over in one teaching group, that group is taught; two such groups and the script is taught as if it were half near.
- **D3 The same script, not Latin** (understands Russian, learns Russian or Macedonian; one Chinese script and the other): the placement probe starts at words, as understanding is not writing, and falls back to letters.
- **D4 One card in passing**: a letter new to the own alphabet (ñ), the same letter in the other script (к, κ), an accent or mark on a known letter (ά, が). It is shown once; from then on it may stand in words written from memory. Missed there, it is asked alone and climbs the ordinary ladder. With the same alphabet such letters are at least five cards apart.
- **D5 False friends**: no more than two not met yet at a time; no shortcut by a guess from how the model was copied.
- **D6 Pace of the rest**: up to two more letters at once and a larger share of words, by `script`.
- **D7 The first words soon**: while fewer than four words can be written, the next letter is the one that completes a short word, before the order of the shapes.
- **D8 Korean blocks**: a block whose letters are known and that stands in a word gets no card of its own. A word with it, right, places the block and is a recall for its letters.
- **D9 Length of words**: new words begin near the length that suits the language's nearness, instead of at two letters. Their repetitions stay as they are.
- **D10 Scribbles**: with the same alphabet no single letters, longer words sooner, and several words after a few right ones. The further the script, the more single characters first, at most what it is today.
- **D11 Nothing stored changes its meaning.** No state or date is rewritten, so nothing becomes due that was not.

## Numbers

See the end of this file (before and after).
