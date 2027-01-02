# Design

## D1 The writer's file

`docs/research/scribbles/also/<lang>.txt`, one line for each gap that was looked at:

    people_family.4 brother = sibling
    home.1 window = curtains, shutters ~ windows
    home.3 key

The gap's id without its language (a further gap of a sentence has its own, `food.3b`), the missing word as it was when the line was written, `=` before other words, `~` before other forms and spellings of the same word. An id with its word alone: looked at, and nothing else is right. A gap that is not listed asks for its exact word, so no flag is needed; the build counts those nobody has looked at.

## D2 The tools, `tool/scribbles/also/`

- `propose.lua --listed` has the model judge the words already listed and prints those it refuses, to be read again.
- `propose.lua` asks the local models for candidates and judges them, for gaps not looked at yet or whose word has changed. It prints a list to be read, never the writer's file. Answers are kept, so it goes on where it was.
- `build.lua` checks the writer's file and ships it. It fails when an id is gone, the missing word has changed, the sentence is a saying, proverb, tongue twister, pun, joke or verse, an alternate stands in the sentence or is one of the words or meanings shown before the answer, has a letter no sentence has, does not go with the article, elision or particle beside the gap, or differs from the asked word by one letter only.
- `trial.lua` and `candidates_test.dart` are the measurements of the research.

## D3 The shipped file

`assets/scribbles/<lang>.also.json`, by the id of the gap: `{"schema":1,"lang":"en","also":[["en.people_family.4","brother",["sibling"],[]], ...]}`: id, the missing word, other words, other forms and spellings. The precache takes it as a language of its own, so only devices that asked for it keep it.

A file that is missing or broken, and a line whose missing word is not the gap's, mean exact answers.

## D4 The page

The word asked is judged first. Only ink that is not plainly that word is tried as each other word, plainly; then the slow second look at the word asked, then at the others, all in the time there was before. An accepted word is right in every way: score, rewards, and the sentence is read and shown with the learner's word. One line says what the sentence had.

What the learner knows of the asked word does not change when another was written: nothing was learnt about it.

## D5 Lookalikes

Every accepted word is one more the ink may be taken for. Another word differs from the asked one by at least two letters. Other forms and spellings may differ by one: both are right, and only the line of praise would change.

## D6 Big and small letters

Another word passes in any case as the asked one does (`r4-capitals`), since the same judge reads it. What is said of a big letter is said of the word that was written and for its own reason. Then the line about the sentence's word is short ("fits too! it had: Football") and stands before the note, in the place of the praise: a phone has two lines for both.
