# Design: The app reads your hand

## D1. A small model of our own, not WebNN

WebNN was the learner's suggestion and was looked into on 2026-12-28. It runs finished models quickly; it has no training step, so it cannot itself learn from a learner. Chrome's origin trial leaves out Android, Firefox is experimental and nothing was found on Safari. What has to be learned here is ten numbers, which takes microseconds in Dart on any device.

WebNN stays useful for the letter recogniser, whose worker already picks WebGPU, WebNN or WebAssembly.

Sources: https://www.w3.org/news/2026/updated-candidate-recommendation-web-neural-network-webnn-api , https://phoronix.com/news/chrome-146-beta

## D2. HandReader

An online logistic regression. Inputs: times shown, ease (log time ratio against the learner's usual one), promptness (log start time against their usual one), how the letter's family went, likeness to a known letter, strokes, recalls, misses, success so far in the script. It starts from hand-set weights that a small pull keeps it near, so the first cards are sensible and one odd answer does little. The step shrinks as answers add up.

It also keeps the learner's usual tempo, start time and pace, each a slow average in log time that starts as if several letters had been seen.

## D3. Waiting instead of asking

`patience` is about three times the learner's usual start, 2.2 to 7 seconds. When the model has faded in, the answer is recorded at the level "trace": a probe counts it as skipped, the ladder teaches the letter, no gate or accuracy counts it.

A fast learner who only thinks slowly on one letter is shown it once too often. That costs one card.

## D4. Ease moves a learner on

After a guided letter the reader gives its chance p. At p >= 0.5 the letter is asked from memory next. One letter at p >= 0.8 or two at p >= 0.6 in a script without a level start the placement probe of `find-your-level` one group further on. Before a recall with p < 0.4 the learner gets up to two more looks at the model.

## D5. Stubborn letters

A letter missed or waited for twice while it is learned is stubborn. It takes no place among the letters being learned (beyond three stubborn ones, each does), waits min(16, 4 + 2 x misses) cards between tries, and a new letter easily taken for it waits.

## D6. Words the learner understands

`familiarityOf` compares rough sounds: marks off, letters for one sound made one, then edit distance, or equal consonants. It only compares words with the same meaning, so a likeness is a shared word and not a false friend. At 0.6 a word counts as understood. Among the next five letters in teaching order, one that opens such a word goes first. Chinese has none: its words do not sound like the learner's.

Chance likenesses remain ("hāth", hand). They do no harm: the word is right, only its place in the order changes.

## D7. Measured with simulated learners

`test/learning/level_and_pace_reader_test.dart`; nobody in it is a real person. Their times scatter widely and one letter in six is stubborn. Table: `docs/research/level-and-pace/reader.txt`. Against the fixed rules with a learner who answers "I don't know" honestly:

- beginners learn about as many letters in 300 cards (complete 21.6 and 21.6, quick 29.6 and 30.2, slow 11.2 and 11.2) and fail fewer cards (13% and 17%, 8% and 13%, 20% and 26%);
- a complete beginner of three scripts meets 9 words they understand in 150 cards instead of 1.6;
- the price of not asking: someone who writes the script is placed after 18 cards instead of 11, and someone who knows two letters of three across three scripts has 53 letters after 300 cards instead of 66.

## D8. Noisy checks

Three older limits had passed on five seeds by luck. Forty seeds showed that neither this change nor the new words moved them (a second hand: 25.3 and 25.4 letters, standard error 0.5). They now use 20 to 24 runs. The limit for a second hand went from 26 to 23.5, below the true value it never reached. The Hebrew words written unevenly are now half the list instead of an eighth; the limit is the same.

Open: five-letter Hebrew words written very unevenly are refused in 16% of tries (all lengths: 8%).
