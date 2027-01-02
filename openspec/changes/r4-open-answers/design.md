# Design

## D1 The writer's file

`docs/research/scribbles/also/<lang>.txt`, one line for each sentence that has other answers:

    people_family.4 brother = sibling
    sports.2 Football = Soccer ~ Futbol

The id without its language, the missing word as it was when the line was written, `=` before other words, `~` before other spellings of the same word. Several are parted by commas. A sentence that is not listed asks for its exact word, so no flag is needed.

## D2 The tools, `tool/scribbles/also/`

- `propose.lua` asks the local models for candidates and judges them. It writes a list to be read, never the writer's file.
- `build.lua` checks the writer's file and ships it. It fails when an id is gone, the missing word has changed, the sentence is a saying, proverb, tongue twister, pun, joke or verse, an alternate stands in the sentence or is one of the words or meanings shown before the answer, cannot be written with the letters taught, or looks too much like another accepted word.
- `trial.lua` and `candidates_test.dart` are the measurements of the research.

## D3 The shipped file

`assets/scribbles/<lang>.also.json`, by the number of the sentence: `{"schema":1,"lang":"en","also":[[3,"brother",["sibling"],[]], ...]}`: number, the missing word, other words, other spellings. The precache takes it as a language of its own, so only devices that asked for it keep it.

A file that is missing or broken, and a line whose missing word is not the sentence's, mean exact answers.

## D4 The page

The word asked is judged first. Only ink that is not plainly that word is tried as each other word, plainly; then the slow second look at the word asked, then at the others, all in the time there was before. An accepted word is right in every way: score, rewards, and the sentence is read and shown with the learner's word. One line says what the sentence had.

What the learner knows of the asked word does not change when another was written: nothing was learnt about it.

## D5 Lookalikes

Every accepted word is one more the ink may be taken for. Other words differ from the asked one and from each other by at least two letters; spellings may differ by one, for both are right.
