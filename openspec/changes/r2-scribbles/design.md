# Design: Scribbles, round two

## D1. The marker (request 5)

`spoken_place.dart` lays the spoken text (`ScribbleSentence.full`, line breaks as spaces) over the page's own lines. It walks both character by character, passing over spaces, joiners, and the commas and quotation marks a list or a conversation loses on the page. The gap stands for the answer. If one character does not fit, the whole page has no map. A range becomes one stroke of the marker per line piece, and one over the box when the range reaches into the answer. Right to left and unspaced scripts need nothing special, since the text layout gives the boxes of a range.

Drawn over the sheet with the `swash` of the scribbles, multiplied, so the ink stays dark; on the blackboard it is laid under a screen blend. One repaint per word, no animation. Nothing for `null`, for another text, or for a place that is only worked out from the time (`certain: false`).

## D2. The level (request 7)

There is one estimate: the planner's `ScriptProficiency` (ability θ on letters, offset δ on words) and its difficulty scale. `SessionPlanner` gets two methods: the chance that the learner writes something of a given difficulty, and `wroteOutside`, which folds an answer in with the same score and weight as a card. A scribble answered right counts with the weight of the help used; a miss counts as a miss; another word than the one asked, or ink only the eye can compare, counts nothing.

What is asked follows from the chances, with the limit the Mix uses for words (0.6):

| chance of a two-letter word | letters | words |
|---|---|---|
| below 0.45 | 3 in 4 | 1 in 4 (the Mix's `wordShare`) |
| 0.45 to 0.6 | falling to none | rising |
| 0.6 and up | none | all, and sentences in the same way from the chance of a six-letter word |

The reading level (1 to 5) comes from the same chances and replaces the count of acquired items. The shuffle no longer fixes a level for a whole round of 400 pages: the order is drawn once, and each showing takes the first suitable one in it. What was shown this round is kept as a set. The page's look still comes from the seed of the showing.

## D3. Whole sentences (request 8)

Only if they can be graded. Measured first (D3a below), then offered by script and paper. The learner gets the meaning in a language they understand; the box takes the whole line.

## D4. Another word (request 8)

`answer_judge.dart` is the one place that says whether what was written completes the sentence. Today: only the seeded answer. When the grader refuses the ink, other words of the language of about the same length are tried; if one is read, the page says which word it reads and which was meant, in amber, and it is no miss.

## D5. The letter box (request 10)

`ScribbleSpec.letter`: narrower (0.72 of its height; square but smaller for Japanese), a third of the space to its neighbours, a narrower band around it, and a dashed outline. The width is the same for every letter of a script, so that it does not tell i from m.

## D6. Notes around the page (request 11)

`hints.dart` chooses what is said and `notes_layout.dart` where. Notes are placed from the seed, each with its own angle and size, on paper that is free of the sentence, the box, the art, the controls and the top two rules (the verdict). The composer keeps some paper free for them when hints are on. A doodle may make way for a note, the art of a template not. A note without a place is left out. In landscape the left page holds most of them.

Mistakes: `misspell.dart` has a short list of the mistakes people make in each language (Spanish b/v, silent h; French accents and double letters; Hebrew ת/ט; Arabic ة/ه; Japanese small っ, long vowels, シ/ツ). A mistake is struck out in red beside the right word with its meaning. It is never the answer, never a rude word (a list per language, and every mistake that the shipped sentences can give is checked by a test).

A note that holds the answer, or for a letter the whole word around the gap, is not written; in the reading and the explanation of "lots" the answer is replaced by a line.
