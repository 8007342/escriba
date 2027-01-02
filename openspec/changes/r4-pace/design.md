# Design: Pace by distance

Research and numbers: `docs/research/pace-by-distance.md`.

## Decisions

- **D1 Nearness** (`lib/learning/nearness.dart`): `script` and `language`, 0 to 1, from the learned language and all understood ones. The planner gets one per track; without one (children, old tests) nothing changes. It is worked out when a planner is made and never stored, so a learner with progress gets the new pace at once, and a language ticked later counts.
- **D2 The same alphabet, Latin**: no probe. All letters of the own languages are presumed known. Words hold them; a letter counts as placed when a word with it was right. One missed in a word is asked alone next; two misses alone in one teaching group, and that group is taught; two such groups and the script is taught like a new one. One word that does not come at all says nothing about its letters; the third such word in a sitting does.
- **D3 The same script, not Latin** (understands Russian, learns Russian or Macedonian; one Chinese script and the other): the placement probe starts at words, as understanding is not writing, and falls back to letters.
- **D4 One card in passing**: a letter new to the own alphabet (ñ), the same letter in the other script (к, κ), an accent or mark on a known letter (ά, が). It is shown once; from then on it may stand in words written from memory. Missed there, it is asked alone and climbs the ordinary ladder. With the same alphabet such letters are at least five cards apart.
- **D5 False friends**: no more than two not met yet at a time; no shortcut by a guess from how the model was copied.
- **D6 Pace of the rest**: up to two more letters at once and a larger share of words, by `script`.
- **D7 The first words soon**: while fewer than four words can be written, the next letter is the one that completes a short word, before the order of the shapes. The very first word may be copied while its letters are only begun (one look each): the one exception to `r3-variety`'s "never more than one unknown letter in a word".
- **D8 Korean blocks**: a block whose letters are known and that stands in a word gets no card of its own. A word with it, right, places the block and is a recall for its letters.
- **D9 Length of words**: new words begin near the length that suits the language's nearness, instead of at two letters. Their repetitions stay as they are. Tried and dropped: words nearly the same in a known language (foto) learned after one answer instead of two. Weak learners then kept a tenth fewer words after 30 sessions.
- **D10 Scribbles start at words, for everyone** (the owner's request 66, which replaced the letter step). The steps are one word, several words, a sentence.
  - *A new alphabet*: Scribbles are open from the first day, not after some letters. A word is possible because it stands in grey in the box from the start, with its strokes soon after, whenever it has a letter never met, or is a new word while the learner begins (until 12 words were read). A word written on a card, or one of letters all met once past the beginning, starts blank as before. The eraser leaves the model. Who switched off the help that comes by itself keeps it off.
  - *Which words first*: words written on the cards, then words of letters met, then those with the fewest letters not met; of these the short ones (3 letters, 2 blocks; two more when every letter was met; one more for every 3 words read). A letter is met on a card, in two words written, or when it is shared with a known script. A Chinese character not met counts as three letters, so Japanese starts in kana.
  - *What it counts for*: with the model a word is recorded as copied. It never lowers or raises the estimate, and Practice still teaches its letters.
  - *The same alphabet*: no model; words of 5 to 7 letters by nearness; several words after 5 read, sentences after 10.
  - *From before*: `from: letter` reads as words. The points for single characters stay stored and unused. A sentence answered stays answered, with its id and number.
  - *Sentences with a letter gap* become word gaps when read (`wordOf`), until the content files have them. Where the word cannot be told or is long they are left out.
- **D11 Nothing stored changes its meaning.** No state or date is rewritten, so nothing becomes due that was not.

## Numbers

See the end of this file (before and after).
