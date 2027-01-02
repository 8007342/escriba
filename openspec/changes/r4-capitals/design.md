# Design

## D1 What was there

| where | case expected | where the learner sees it | uncle, Uncle, UNCLE before |
|---|---|---|---|
| letter cards, all alphabets | always small; `forms.upper` is only listed on the alphabets page | the model, when it is shown; never at recall | only the small one is known to the judge |
| word cards | as in the topic lists: small, but Earth and Mars in every language, and the words Scribbles explain (Sunday, March, Italy, "so can I") | the model when it is shown; never at recall, where the clue is a meaning ("domingo" for Sunday) | only as spelt |
| Scribbles, a word | as it stands in the sentence | the grey model, late | only as spelt |
| Scribbles, a letter | small, but K and J three times | as above | the small ones by the letter's judge, the big ones as a word of one letter |
| Scribbles, a sentence | a capital first | as above | a small first letter was accepted too |

There is no German, and nothing teaches capitals as a pair. The cause of the refusals: a letter in its other case was no candidate of the judge, so the ink went to whatever letter was nearest, and the note named that one.

## D2 The rule

- What can be read passes whatever its case. The case is a matter of spelling; the page teaches writing, and the verdict answers "can it be read".
- The case is spoken of only when it is certain. Letters whose forms differ in size alone (c o s u v w x z, p k y nearly, and most of Cyrillic) are never said to be in the wrong case. Saying nothing costs little; blaming a right letter costs trust.
- The note says the rule and the word as it is spelt: "Hungary is a country, so it starts with a big H." It is yellow, and the letter is marked. The record counts a pass.
- A letter card asks for the small letter in words when no model is shown. A big one does not pass there, and the note says "That is the big A."
- Beyond a letter card, no card insists on a case.

## D3 The judge of Latin words

The word is read as asked first, exactly as before: what passed still passes. Only a word that did not pass is read again:

1. each letter in either case, a capital inside a word at a small cost and an I there at a large one (it is an l to the eye), against the same rivals in both cases;
2. all in capitals.

The better reading gives the verdict and the note, so that a word with a small h and a bad y is told about the y.

Every letter that may be big as well is one more chance for a wrong word to pass: hh is an H, cc a wide C. So the other case must be seen and not only allowed. A capital inside a word must be one by a clear margin and not fit two small letters; a word in capitals must have seven in ten of its telling letters clearly big, a bar not counted.

Then, for a word that passed, the ink of each letter that has two shapes is compared with both; the other case is named only when it is nearer by a clear margin, in shape and in height (many draw a big A as a tall a). A single big letter inside a word that reads as it is spelt is not spoken of: there it is rather the stroke that joins it.

## D4 Joined words, Cyrillic, Greek

They are judged by outline. One that does not pass is compared with its own word small, with a big first letter, and all big, and passes where one of them fits clearly better. The letters that differ and have two shapes are the ones named. One that passes as it stands is not looked at again, so its case is then not spoken of.

## D5 Reasons

`lib/app/case_reason.dart` finds the reason from short lists of days, months, languages and countries in English, Spanish and French, "I", and the place in the sentence; else a word with a capital "is a name". It never calls a city a country: what is not in a list is a name.

`caseCue` says beforehand what is wanted: a word card without its model asks "Write the word for this, with a big first letter:", a letter card "Write the small letter ...". For the page of Scribbles `ScribbleController.caseCue` gives the same words ("with a big first letter", "with a big I", "a big letter"; null for most). Its place there is the page builder's: small, in pencil, under the box at its left, from the start and not as a hint, since the sentence of a gap in the middle shows nothing of it; and the first letter of the grey model big.

After a pass with a case note the model lies over the ink at once, as after a miss: it shows how the word is spelt.

## D6 Measured

Print words of writers whose ink trained nothing, 240 each, passed in a hundred (`tool/uji/capitals_test.dart`; the limits were chosen on half the writers, and the other half does not differ by more than chance):

| asked | written | before | after | its case spoken of |
|---|---|---|---|---|
| Uncle | Uncle | 81.7 | 84.6 | never wrongly |
| Uncle | uncle | 15.0 | 87.5 | 67.9 |
| Uncle | UNCLE | 9.2 | 76.3 | 65.8 |
| uncle | uncle | 91.3 | 91.3 | never wrongly |
| uncle | Uncle | 38.3 | 80.4 | 57.9 |
| uncle | UNCLE | 2.9 | 75.0 | 70.8 |

What must not get worse, before and after: right words of 720 passed 86.5 and 86.5 in a hundred (`print_words_test.dart`, EACH=12); wrong ones passed: one like letter 2.8 and 2.9, any letter 0.6 and 0.9, one left out 0.0 and 0.1, one doubled 3.3 and 3.5, an accent 1.4 and 1.4, another word 0 and 0. Simulated hands: Latin words with one letter off 38 and 42 of 580, Cyrillic 23 and 23 of 390, all right ones the same. The page's own judge (`real_judge_test.dart`): the same verdicts for right and wrong Latin words. A word takes longer, as every refused one is read again: 29 and 47 ms in the middle, 95 and 145 at the slowest twentieth, on a busy computer. Simulated words of Cyrillic and Greek in another case pass 88 to 100 in a hundred (Greek before: 0 to 25).
