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

Then, for a word that passed, the ink of each letter that has two shapes is compared with both; the other case is named only when it is nearer by a clear margin.

## D4 Joined words, Cyrillic, Greek

They are judged by outline. One that does not pass is compared with its own word small, with a big first letter, and all big. The letters that differ and have two shapes are the ones named.

## D5 Reasons

`lib/app/letter_case.dart` finds the reason from short lists of days, months, languages and countries in English, Spanish and French, "I", and the place in the sentence; else a word with a capital "is a name". It never calls a city a country: what is not in a list is a name.

## D6 Measured

Filled in with the numbers of `tool/uji/capitals_test.dart`.
