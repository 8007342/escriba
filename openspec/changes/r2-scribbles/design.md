# Design: Scribbles, round two

## D1. The marker (request 5)

`spoken_place.dart` lays the spoken text (`ScribbleSentence.full`, line breaks as spaces) over the page's own lines. It walks both character by character, passing over spaces, joiners, and the commas and quotation marks a list or a conversation loses on the page. The gap stands for the answer. If one character does not fit, the whole page has no map. A range becomes one stroke of the marker per line piece, and one over the box when the range reaches into the answer. Right to left and unspaced scripts need nothing special, since the text layout gives the boxes of a range.

Drawn over the sheet with the `swash` of the scribbles, multiplied, so the ink stays dark; on the blackboard it is laid under a screen blend. One repaint per word, no animation. Nothing for `null` or for another text.

A place worked out from the time (`certain: false`) may be a little early or late, so it is drawn as a softer stroke that covers the word and a little of the next, glides on to the next place in about a fifth of a second, never goes back, and stops at the last word. With reduced motion it steps instead of gliding. It asks for frames only while it glides.

## D2. The level (request 7)

There is one estimate: the planner's `ScriptProficiency` (ability θ on letters, offset δ on words) and its difficulty scale. `SessionPlanner` gets two methods: the chance that the learner writes something of a given difficulty, and `wroteOutside`, which folds an answer in with the same score and weight as a card. A scribble answered right counts with the weight of the help used; a miss counts as a miss; another word than the one asked, or ink only the eye can compare, counts nothing.

What is asked follows from the chances, with the limit the Mix uses for words (0.6):

| chance of a two-letter word | letters | words |
|---|---|---|
| below 0.45 | 3 in 4 | 1 in 4 (the Mix's `wordShare`) |
| 0.45 to 0.6 | falling to none | rising |
| 0.6 and up | none | all, longer as the chances grow |

The reading level (1 to 5) comes from the same chances and replaces the count of acquired items. The shuffle no longer fixes a level for a whole round of 400 pages: the order is drawn once, and each showing takes the first suitable one in it. What was shown this round is kept as a set. The page's look still comes from the seed of the showing.

Simulated (`test/scribbles/level_sim_test.dart`, 40 runs of 300 scribbles, medians): 

| learner | first word | last single letter | long words are likely right from |
|---|---|---|---|
| strong, says he knows the letters | 1 | none | 11 |
| strong, starts as a beginner | 3 | 17 | 31 |
| average, starts as a beginner | 3 | 39 | 74 |
| new | 3 | 208 | 278 |

Cards of the Mix in between make it quicker, since both move the same estimate.

## D3. Whole sentences (request 8)

Not offered: the present word grader cannot judge them. Measured with `tool/scribbles/sentence_grading_test.dart`, three to six words each:

| right sentences accepted | en | es | fr | he | ar | ja |
|---|---|---|---|---|---|---|
| simulated hands, traced from the model font | 66/66 | 62/62 | 84/84 | 78/80 | 64/96 | 62/80 |
| letters of real writers (UJI), set in a line | 0/99 | 0/93 | 0/72 | - | - | - |

The second row is what counts. It is not the length alone: with the same real letters "on" passes 9 of 40 times, "cat" 3 of 40, and no word from four letters on passes at all (0 of 40 each), against 91% for the line model measured in `docs/research/latin-recognition/`. A word passes only when each of its letters does, so a sentence multiplies the error. Size is a second limit: at a readable letter height a line holds about 32 characters on an iPad upright, 21 on its right page, 13 to 15 on a phone. Whole sentences wait for the line model; the judge has its place (D4). Meanwhile the hardest scribbles are long words in hard sentences.

## D4. Another word (request 8)

`answer_judge.dart` is the one place that says whether what was written completes the sentence. Today: only the seeded answer. When the grader refuses the ink, other words of the language of about the same length are tried; if one is read, the page says which word it reads and which was meant, in amber, and it is no miss.

## D5. The letter box (request 10)

`ScribbleSpec.letter`: narrower (0.72 of its height; square but smaller for Japanese), a third of the space to its neighbours, a narrower band around it, and a dashed outline. The width is the same for every letter of a script, so that it does not tell i from m.

## D6. Notes around the page (request 11)

`hints.dart` chooses what is said and `notes_layout.dart` where. Notes are placed from the seed, each with its own angle and size, on paper that is free of the sentence, the box, the art, the controls and the top two rules (the verdict). The composer keeps some paper free for them when hints are on. A doodle may make way for a note, the art of a template not. A note without a place is left out. In landscape the left page holds most of them.

Mistakes: `misspell.dart` has a short list of the mistakes people make in each language (Spanish b/v, silent h; French accents and double letters; Hebrew ת/ט; Arabic ة/ه; Japanese small っ, long vowels, シ/ツ). A mistake is struck out in red beside the right word with its meaning. It is never the answer, never a rude word (a list per language, and every mistake that the shipped sentences can give is checked by a test).

A note that holds the answer, or for a letter the whole word around the gap, is not written; in the reading and the explanation of "lots" the answer is replaced by a line.
