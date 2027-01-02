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
- **D9 Length of words**: new words begin near the length that suits the language's nearness, instead of at two letters. They get longer as longer ones probably succeed, by the same estimate as everything else, so they get shorter again too. (How often a word is repeated: D12.)
- **D10 Scribbles start at words, for everyone** (the owner's request 66, which replaced the letter step). The steps are one word, several words, a sentence.
  - *A new alphabet*: Scribbles are open from the first day, not after some letters. A word is possible because it stands in grey in the box from the start, with its strokes soon after, whenever it has a letter never met, or is a new word while the learner begins (until 12 words were read). A word written on a card, or one of letters all met once past the beginning, starts blank as before. The eraser leaves the model. Who switched off the help that comes by itself keeps it off.
  - *Which words first*: words written on the cards, then words of letters met, then those with the fewest letters not met; of these the short ones (3 letters, 2 blocks; two more when every letter was met; one more for every 3 words read). A letter is met on a card, in two words written, or when it is shared with a known script. A Chinese character not met counts as three letters, so Japanese starts in kana.
  - *What it counts for*: with the model a word is recorded as copied. It never lowers or raises the estimate, and Practice still teaches its letters.
  - *The same alphabet*: no model; words of 5 to 7 letters by nearness; several words after 3 read, sentences after 6. A word written on a card is a little more likely, so that it returns in a sentence.
  - *From before*: `from: letter` reads as words. The points for single characters stay stored and unused. A sentence answered stays answered, with its id and number.
  - The word gaps themselves, with their ids, come from `r4-content`.
- **D12 Learned at first sight.** A word written right the first time it is asked, from memory, without help or a second try, readable (0.8) and quick, is learned with that one card. Quick is within 1.5 of the learner's own expected time where they write the alphabet, and 1.2 in letters new to them, so an able learner gets it in every script and a slow one seldom. The next meeting is its first review: after about 15 days for a word near to a known one (likeness 0.6), 5 for another; half as long again when the answer was as fast and neat as the best; 21 days at most. Then FSRS goes on from there. Anything less than that goes the old way, two recalls on two days.
  - *The learner's results move it*: when the last first reviews came out right 9 times in 10, the wait doubles; 8 in 10, 1.4 times; under 7 in 10, 0.6. It is read from the stored answers, nothing is added to the store.
  - The first try at this (one answer for every near word, quick or not) had cost weak learners a tenth of their words. Asking for quick and readable answers took that away.
- **D13 New words by results.** No limit on new words while they come out right. After a missed word none comes until another was written right; misses in a row add up, to three. How a new word probably goes is taken from how the last new ones went, so they may also stand where the round wants an easy card. A word half learned (right from memory once) and then left for three days comes before every new one, so none stays behind, above all those of who used the app before. Measured on the store of 1.2.1 with 170 half-learned Spanish words, strong learner, 28 sessions: 125 were learned in 1.3.0, 88 with the new pace before this rule, 167 with it. New words met for that: 208, 385, 306. In the first ten sessions there are as many new ones as in 1.3.0 (74 and 72).
  - A word that took more than one answer waits as long for its first review as one learned at sight, when the last answer was as good. Else all those finished at once came back after three days together.
- **D14 No training of the hand where it is not needed.** Who writes the alphabet never starts a word by tracing or copying; that only follows a miss. A learned word is not asked before its time only to go over letters written for years.
- **D15 Reviews take a third.** Past a third of the cards a due word that is probably still known (0.85) waits, as long as new words go well and no more than 15 are due. Then reviews come first again.
- **D11 Nothing stored changes its meaning.** No state or date is rewritten, so nothing becomes due that was not.

## Numbers

### First round

Simulated average learners, 8 runs each, 30 cards a session; before (1.3.0) -> after. Made by `test/learning/pace_tables_test.dart`, which also has weak and strong ones and more pairs. Nobody here is a real person: the numbers compare rules, they do not say how long anyone needs.

| pair | card of the first word | letters asked alone, session 1 | words met by 5 | by 10 | by 30 | reviews a session, 2-10 | 11-30 | most in one |
|---|---|---|---|---|---|---|---|---|
| en -> es | 1 -> 1 | 16 -> 8 | 56 -> 61 | 104 -> 109 | 234 -> 232 | 2.5 -> 2.1 | 10.8 -> 11.5 | 22 -> 21 |
| es -> fr | 1 -> 1 | 22 -> 10 | 46 -> 69 | 102 -> 109 | 226 -> 240 | 2.2 -> 2.2 | 11.1 -> 11.3 | 21 -> 24 |
| fr -> it | 1 -> 1 | 12 -> 7 | 65 -> 66 | 108 -> 110 | 207 -> 209 | 3.0 -> 3.0 | 11.5 -> 11.8 | 24 -> 22 |
| es -> ru | 12 -> 5 | 25 -> 23 | 27 -> 32 | 68 -> 72 | 200 -> 206 | 1.0 -> 1.0 | 9.0 -> 9.2 | 19 -> 19 |
| en -> el | 18 -> 5 | 28 -> 25 | 23 -> 31 | 70 -> 75 | 196 -> 201 | 0.8 -> 1.0 | 9.2 -> 9.5 | 20 -> 20 |
| en -> ar | 21 -> 8 | 28 -> 26 | 26 -> 25 | 69 -> 76 | 215 -> 215 | 0.9 -> 0.7 | 8.1 -> 8.5 | 20 -> 20 |
| es -> ko | 33 -> 4 | 30 -> 26 | 19 -> 24 | 53 -> 56 | 171 -> 181 | 1.6 -> 1.4 | 5.1 -> 6.1 | 20 -> 18 |

The gain is at the start, where the letters were in the way. After ten sessions the words themselves set the pace, and in the first round their repetitions were the same as before.

### Second round: words learned at first sight

1.3.0 -> first round -> now. Words in the deck as in the app (with those the Scribbles explain). Known: words still known right after session 30. In this table a word can be forgotten and is then missed when it is asked by its meaning, and a word near a known one is remembered up to four times as long. Both are assumptions of the simulator, the same for all three columns.

| pair | learner | words met by 10 | by 30 | known at 30 | reviews a session, 11-30 |
|---|---|---|---|---|---|
| en -> es | able | 133 -> 150 -> 220 | 334 -> 333 -> 519 | 314 -> 315 -> 466 | 6.9 -> 7.3 -> 10.2 |
| en -> es | average | 113 -> 114 -> 150 | 244 -> 269 -> 356 | 227 -> 243 -> 312 | 10.7 -> 10.6 -> 10.1 |
| en -> es | struggling | 63 -> 70 -> 87 | 128 -> 130 -> 174 | 121 -> 121 -> 162 | 8.9 -> 10.8 -> 9.0 |
| es -> fr | able | 120 -> 143 -> 209 | 303 -> 339 -> 560 | 288 -> 321 -> 515 | 7.6 -> 7.0 -> 5.8 |
| es -> fr | average | 100 -> 128 -> 153 | 230 -> 260 -> 412 | 218 -> 243 -> 367 | 9.9 -> 10.8 -> 5.1 |
| es -> fr | struggling | 61 -> 90 -> 88 | 142 -> 146 -> 176 | 130 -> 128 -> 162 | 9.3 -> 10.3 -> 8.2 |
| fr -> it (209 words in all) | able | 125 -> 134 -> 209 | 209 -> 209 -> 209 | 200 -> 199 -> 199 | 7.2 -> 7.1 -> 5.6 |
| fr -> it (209 words in all) | average | 105 -> 108 -> 149 | 207 -> 209 -> 209 | 199 -> 201 -> 190 | 11.8 -> 12.2 -> 9.5 |
| fr -> it (209 words in all) | struggling | 67 -> 70 -> 81 | 141 -> 116 -> 162 | 135 -> 111 -> 150 | 10.3 -> 11.3 -> 9.1 |
| es -> ru (263 in all) | able | 89 -> 96 -> 123 | 263 -> 260 -> 263 | 248 -> 246 -> 247 | 6.7 -> 6.9 -> 11.3 |
| es -> ru (263 in all) | average | 67 -> 76 -> 89 | 193 -> 208 -> 250 | 183 -> 197 -> 227 | 9.0 -> 9.9 -> 10.9 |
| es -> ru (263 in all) | struggling | 42 -> 44 -> 39 | 114 -> 115 -> 116 | 106 -> 105 -> 109 | 7.3 -> 7.1 -> 5.9 |
| en -> el (203 in all) | able | 92 -> 96 -> 129 | 203 -> 203 -> 203 | 191 -> 192 -> 195 | 7.6 -> 6.5 -> 10.1 |
| en -> el (203 in all) | average | 70 -> 75 -> 81 | 199 -> 199 -> 203 | 189 -> 189 -> 188 | 9.2 -> 9.7 -> 11.1 |
| en -> el (203 in all) | struggling | 39 -> 40 -> 40 | 111 -> 112 -> 116 | 104 -> 105 -> 109 | 6.8 -> 7.1 -> 6.2 |
| en -> ar (352 in all) | able | 107 -> 109 -> 126 | 290 -> 296 -> 346 | 273 -> 278 -> 318 | 6.4 -> 6.3 -> 12.0 |
| en -> ar (352 in all) | average | 79 -> 72 -> 79 | 221 -> 214 -> 247 | 205 -> 200 -> 224 | 9.2 -> 8.9 -> 10.2 |
| en -> ar (352 in all) | struggling | 39 -> 40 -> 37 | 136 -> 136 -> 132 | 116 -> 117 -> 122 | 6.1 -> 5.3 -> 5.6 |
| en -> he | able | 85 -> 89 -> 113 | 312 -> 309 -> 380 | 291 -> 288 -> 346 | 5.3 -> 5.3 -> 9.5 |
| en -> he | average | 60 -> 66 -> 70 | 231 -> 229 -> 254 | 211 -> 209 -> 230 | 8.0 -> 8.2 -> 8.7 |
| en -> he | struggling | 36 -> 42 -> 37 | 109 -> 108 -> 120 | 98 -> 93 -> 111 | 5.4 -> 6.1 -> 5.1 |
| es -> ko | able | 66 -> 76 -> 82 | 238 -> 254 -> 349 | 226 -> 242 -> 318 | 4.8 -> 5.0 -> 7.6 |
| es -> ko | average | 56 -> 59 -> 64 | 185 -> 191 -> 246 | 163 -> 174 -> 216 | 4.7 -> 6.4 -> 7.5 |
| es -> ko | struggling | 35 -> 37 -> 35 | 120 -> 124 -> 124 | 69 -> 75 -> 83 | 4.4 -> 4.6 -> 5.1 |
| en -> ja | able | 60 -> 68 -> 75 | 157 -> 168 -> 209 | 126 -> 134 -> 190 | 2.4 -> 2.3 -> 6.5 |
| en -> ja | average | 52 -> 55 -> 56 | 153 -> 160 -> 183 | 102 -> 105 -> 145 | 3.6 -> 3.5 -> 6.7 |
| en -> ja | struggling | 35 -> 35 -> 35 | 117 -> 120 -> 118 | 59 -> 62 -> 73 | 4.3 -> 4.4 -> 4.3 |

**Twice is not reached.** The able learner of a near language meets about 1.7 times the words of 1.3.0 by session 10 and 1.55 to 1.85 times by session 30, and knows that much more too. By session 10 about 210 of 300 cards are already new words; the rest are the easy cards a round opens and closes with, what was missed, and letters like ñ. By session 30 the reviews of so many words need their place. Some decks end before: see the words in all.

**The trade**, over 60 sessions (4 runs):

| learner | rule | words by 10 / 30 / 60 | reviews 11-30 / 31-60 | known at 30 / 60 | due after 60 |
|---|---|---|---|---|---|
| es -> fr, struggling | two recalls for every word | 88 / 142 / 216 | 10 / 14 | 124 / 196 | 13 |
| es -> fr, struggling | one for near words only | 89 / 178 / 266 | 7 / 14 | 165 / 247 | 26 |
| es -> fr, struggling | back after 3 and 8 days | 87 / 159 / 244 | 9 / 15 | 149 / 230 | 30 |
| es -> fr, struggling | back after 5 and 15 days (chosen) | 86 / 171 / 239 | 8 / 15 | 156 / 221 | 37 |
| es -> fr, struggling | back after 8 and 20 days | 87 / 186 / 277 | 8 / 13 | 171 / 251 | 30 |
| es -> fr, struggling | reviews never more than a third | 86 / 171 / 300 | 8 / 11 | 156 / 270 | 79 |
| es -> fr, struggling | reviews always first | 87 / 172 / 245 | 8 / 16 | 158 / 225 | 19 |
| es -> fr, average | two recalls for every word | 128 / 259 / 422 | 11 / 16 | 241 / 377 | 18 |
| es -> fr, average | one for near words only | 142 / 393 / 509 | 4 / 21 | 352 / 445 | 40 |
| es -> fr, average | back after 3 and 8 days | 142 / 310 / 495 | 13 / 17 | 291 / 451 | 27 |
| es -> fr, average | back after 5 and 15 days (chosen) | 153 / 415 / 497 | 5 / 23 | 369 / 442 | 74 |
| es -> fr, average | back after 8 and 20 days | 141 / 405 / 558 | 5 / 20 | 359 / 470 | 138 |
| es -> fr, average | reviews never more than a third | 153 / 415 / 623 | 5 / 17 | 369 / 508 | 291 |
| es -> fr, average | reviews always first | 148 / 399 / 491 | 5 / 22 | 357 / 442 | 56 |
| es -> fr, able | two recalls for every word | 144 / 346 / 579 | 7 / 12 | 327 / 537 | 7 |
| es -> fr, able | one for near words only | 209 / 508 / 683 | 3 / 19 | 470 / 628 | 31 |
| es -> fr, able | back after 3 and 8 days | 208 / 457 / 706 | 12 / 18 | 429 / 651 | 34 |
| es -> fr, able | back after 5 and 15 days (chosen) | 211 / 553 / 684 | 6 / 24 | 508 / 625 | 48 |
| es -> fr, able | back after 8 and 20 days | 206 / 603 / 771 | 2 / 22 | 547 / 675 | 47 |
| es -> fr, able | reviews never more than a third | 211 / 564 / 887 | 5 / 15 | 518 / 751 | 370 |
| es -> fr, able | reviews always first | 211 / 549 / 682 | 6 / 23 | 505 / 622 | 44 |

Chosen: 5 and 15 days, and reviews a third until 15 are due. Shorter waits cost the able learner a fifth of the words. Longer ones give more still, but leave real people alone with a new word for three weeks on the word of a simulator. Keeping reviews at a third always gives most words, and a pile of 200 to 300 due ones. After session 30 reviews take two thirds to three quarters of the cards, against half before: that is the price of the words met by then.

**Judgement, not research:** the limits for quick and readable, 5 and 15 days, the steps by results, a third, 15 waiting.

Stored progress: the store of 1.2.1 (`test/app/stored_words_test.dart`) opens with every state and date as it was, and no more is due than it was. For ten sessions no more than a round is ever due; later, with the many new words, up to about one and a half rounds.
