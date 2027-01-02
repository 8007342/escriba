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
- **D13 New words by results.** No limit on new words while they come out right. After a missed word none comes until another was written right; misses in a row add up, to three. How a new word probably goes is taken from how the last new ones went, so they may also stand where the round wants an easy card. Words begun earlier are finished among the new ones.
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
| en -> es | able | 123 -> 150 -> 222 | 328 -> 335 -> 472 | 308 -> 316 -> 427 | 6.6 -> 7.1 -> 12.6 |
| en -> es | average | 106 -> 111 -> 149 | 241 -> 256 -> 310 | 223 -> 234 -> 278 | 11.2 -> 10.9 -> 12.1 |
| en -> es | struggling | 64 -> 65 -> 84 | 136 -> 132 -> 160 | 128 -> 120 -> 150 | 9.8 -> 10.9 -> 9.6 |
| es -> fr | able | 123 -> 149 -> 203 | 314 -> 347 -> 534 | 299 -> 328 -> 491 | 7.5 -> 6.7 -> 7.2 |
| es -> fr | average | 99 -> 128 -> 149 | 236 -> 258 -> 368 | 223 -> 238 -> 331 | 9.9 -> 11.4 -> 8.9 |
| es -> fr | struggling | 61 -> 88 -> 86 | 140 -> 146 -> 165 | 129 -> 129 -> 154 | 9.1 -> 9.7 -> 9.9 |
| fr -> it (209 words in all) | able | 125 -> 134 -> 209 | 209 -> 209 -> 209 | 200 -> 199 -> 198 | 7.2 -> 7.1 -> 5.9 |
| fr -> it (209 words in all) | average | 105 -> 108 -> 149 | 207 -> 209 -> 209 | 199 -> 201 -> 190 | 11.8 -> 12.2 -> 12.3 |
| fr -> it (209 words in all) | struggling | 67 -> 70 -> 73 | 141 -> 116 -> 144 | 135 -> 111 -> 135 | 10.3 -> 11.3 -> 10.5 |
| es -> ru (263 in all) | able | 89 -> 96 -> 121 | 263 -> 260 -> 263 | 248 -> 246 -> 246 | 6.7 -> 6.9 -> 9.9 |
| es -> ru (263 in all) | average | 67 -> 76 -> 83 | 193 -> 208 -> 234 | 183 -> 197 -> 215 | 9.0 -> 9.9 -> 10.6 |
| es -> ru (263 in all) | struggling | 42 -> 44 -> 38 | 114 -> 115 -> 121 | 106 -> 105 -> 113 | 7.3 -> 7.1 -> 6.2 |
| en -> el (203 in all) | able | 92 -> 96 -> 127 | 203 -> 203 -> 203 | 191 -> 192 -> 192 | 7.6 -> 6.5 -> 9.1 |
| en -> el (203 in all) | average | 70 -> 75 -> 82 | 199 -> 199 -> 202 | 189 -> 189 -> 188 | 9.2 -> 9.7 -> 11.8 |
| en -> el (203 in all) | struggling | 39 -> 40 -> 45 | 111 -> 112 -> 121 | 104 -> 105 -> 114 | 6.8 -> 7.1 -> 7.4 |
| en -> ar (352 in all) | able | 107 -> 109 -> 126 | 290 -> 296 -> 343 | 273 -> 278 -> 315 | 6.4 -> 6.3 -> 11.4 |
| en -> ar (352 in all) | average | 79 -> 72 -> 83 | 221 -> 214 -> 225 | 205 -> 200 -> 208 | 9.2 -> 8.9 -> 11.1 |
| en -> ar (352 in all) | struggling | 39 -> 40 -> 41 | 136 -> 136 -> 119 | 116 -> 117 -> 111 | 6.1 -> 5.3 -> 6.8 |
| en -> he | able | 81 -> 84 -> 108 | 292 -> 301 -> 352 | 273 -> 282 -> 324 | 5.4 -> 5.5 -> 9.5 |
| en -> he | average | 59 -> 64 -> 70 | 223 -> 224 -> 237 | 204 -> 206 -> 216 | 7.8 -> 8.0 -> 9.0 |
| en -> he | struggling | 37 -> 42 -> 37 | 120 -> 103 -> 104 | 106 -> 89 -> 98 | 6.4 -> 5.7 -> 6.0 |
| es -> ko | able | 67 -> 74 -> 77 | 246 -> 255 -> 321 | 233 -> 243 -> 295 | 4.7 -> 5.1 -> 7.9 |
| es -> ko | average | 51 -> 59 -> 56 | 188 -> 179 -> 207 | 169 -> 163 -> 187 | 4.8 -> 6.3 -> 7.3 |
| es -> ko | struggling | 31 -> 38 -> 33 | 115 -> 127 -> 115 | 68 -> 86 -> 86 | 4.0 -> 4.1 -> 4.6 |
| en -> ja | able | 58 -> 69 -> 72 | 153 -> 165 -> 201 | 124 -> 131 -> 183 | 2.5 -> 2.5 -> 6.3 |
| en -> ja | average | 50 -> 51 -> 51 | 149 -> 156 -> 160 | 100 -> 103 -> 126 | 3.6 -> 3.6 -> 5.8 |
| en -> ja | struggling | 34 -> 34 -> 36 | 117 -> 122 -> 99 | 60 -> 63 -> 65 | 4.1 -> 4.4 -> 5.2 |

**Twice is not reached.** The able learner of a near language meets about 1.7 times the words of 1.3.0 by session 10 and 1.5 to 1.7 times by session 30, and knows that much more too. By session 10 about 210 of 300 cards are already new words; the rest are the easy cards a round opens and closes with, what was missed, and letters like ñ. By session 30 the reviews of so many words need their place. Some decks end before: see the words in all.

**The trade**, over 60 sessions (4 runs):

| learner | rule | words by 10 / 30 / 60 | reviews 11-30 / 31-60 | known at 30 / 60 | due after 60 |
|---|---|---|---|---|---|
| es -> fr, struggling | two recalls for every word | 85 / 145 / 220 | 9 / 14 | 129 / 198 | 16 |
| es -> fr, struggling | one for near words only | 80 / 159 / 227 | 9 / 16 | 149 / 213 | 30 |
| es -> fr, struggling | back after 3 and 8 days | 82 / 153 / 222 | 11 / 16 | 143 / 209 | 30 |
| es -> fr, struggling | back after 5 and 15 days (chosen) | 81 / 157 / 222 | 10 / 16 | 147 / 209 | 33 |
| es -> fr, struggling | back after 8 and 20 days | 80 / 166 / 231 | 10 / 16 | 155 / 216 | 33 |
| es -> fr, struggling | reviews never more than a third | 81 / 164 / 281 | 10 / 12 | 152 / 256 | 85 |
| es -> fr, struggling | reviews always first | 79 / 147 / 194 | 11 / 17 | 137 / 182 | 15 |
| es -> fr, average | two recalls for every word | 130 / 262 / 426 | 12 / 15 | 240 / 373 | 14 |
| es -> fr, average | one for near words only | 135 / 347 / 454 | 8 / 20 | 316 / 411 | 26 |
| es -> fr, average | back after 3 and 8 days | 138 / 287 / 475 | 15 / 18 | 272 / 433 | 42 |
| es -> fr, average | back after 5 and 15 days (chosen) | 148 / 362 / 477 | 9 / 22 | 327 / 434 | 28 |
| es -> fr, average | back after 8 and 20 days | 146 / 371 / 491 | 9 / 21 | 333 / 430 | 81 |
| es -> fr, average | reviews never more than a third | 148 / 368 / 565 | 9 / 17 | 332 / 478 | 210 |
| es -> fr, average | reviews always first | 145 / 362 / 461 | 9 / 22 | 326 / 420 | 21 |
| es -> fr, able | two recalls for every word | 147 / 339 / 555 | 7 / 13 | 320 / 516 | 6 |
| es -> fr, able | one for near words only | 196 / 471 / 648 | 4 / 19 | 435 / 593 | 30 |
| es -> fr, able | back after 3 and 8 days | 196 / 440 / 717 | 13 / 17 | 414 / 655 | 32 |
| es -> fr, able | back after 5 and 15 days (chosen) | 197 / 536 / 703 | 6 / 22 | 494 / 630 | 91 |
| es -> fr, able | back after 8 and 20 days | 196 / 550 / 729 | 4 / 21 | 501 / 642 | 35 |
| es -> fr, able | reviews never more than a third | 197 / 545 / 785 | 6 / 17 | 501 / 663 | 317 |
| es -> fr, able | reviews always first | 197 / 520 / 684 | 7 / 22 | 480 / 623 | 46 |

Chosen: 5 and 15 days, and reviews a third until 15 are due. Shorter waits cost the able learner a fifth of the words. Longer ones give more still, but leave real people alone with a new word for three weeks on the word of a simulator. Keeping reviews at a third always gives most words, and a pile of 200 to 300 due ones. After session 30 reviews take about two thirds of the cards, whatever the rule: that is the price of the words met before.

**Judgement, not research:** the limits for quick and readable, 5 and 15 days, the steps by results, a third, 15 waiting.

Stored progress: the store of 1.2.1 (`test/app/stored_words_test.dart`) opens with every state and date as it was, and no more is due than it was. For ten sessions no more than a round is ever due; later, with the many new words, up to about one and a half rounds.
