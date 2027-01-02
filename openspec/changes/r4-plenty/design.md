# Design

## D1 What is remembered

`profile.settings['scribble.deck'].seen`: for each language, six bytes for each gap shown (its number, the hour), the newest last. 1000 gaps are 8 KB. `scribble.done` stays as it was. The bits of a 1.3.0 deck are read once as "shown when that deck was last used"; an answered gap without a time counts as shown long ago.

A sentence is known by its full text, so two gaps of one sentence, and the same gap grown over its neighbour words (`steps.dart`), are one sentence without any new field.

## D2 The order

1. sentences never shown; 2. a sentence that rested 3 days, with another word missing; 3. a gap that rested, 21 days when it was not answered, 28 when it was. First of the topic, then of its neighbours (topics met in the same sentence), then of any topic. Then what was shown in the last days, the longest ago first, an answered one counted as shown later than it was; then what was shown in the last 4 hours. Within one rank the level, the task's share and "not like the one before" decide as before.

`ScribbleConfig.enough`, which mixed neighbours into a small topic from the start, is gone: D2 does it when needed.

With several languages each comes as often as the other, whatever the number of its sentences, as long as it has something rested.

## D3 How many sentences

A learner who picks one topic and writes three times a week, twenty scribbles each time, sees 60 a week. Nothing twice for three weeks means 180 cards. A topic cannot hold that many good ones, so it covers the first week and its neighbours the next two; then its own have rested.

One week of its own is 60 cards: at least 24 sentences that touch the topic (30 for food, travel_places, business, countries, chemistry and animals), with two or three gaps each where the text allows, 7 to 9 of them easy. A sentence counts for each of its topics, which is why most have two or three.

Checked with a simulated learner for each topic over six weeks (`repeat_sim_test.dart`): the same card never within two weeks, and two to three in a hundred on the 21st day or just before; the same sentence with another word never within three days; in the first week 40 to 74 in a hundred scribbles are of the topic itself.

## D4 The short form the sentences are written in

`docs/research/scribbles/plenty/<lang>.<n>.txt`, one block for each sentence: text with the word asked, the further gaps and the key words marked where they stand, each with its meanings; glosses; the related sentence; where a fact can be checked. `tool/scribbles/plenty.lua` makes `content/<lang>.plenty.jsonl` and `help/<lang>.plenty.txt` from it. The head of that file describes the marks. Jokes that are told everywhere stay out, also without a known author. Ids count up within a topic, so a block that goes becomes `@- topic`.

Arabic, Hebrew, Korean and Japanese give a transliteration in the line `Y`, a word for each word of the text. Japanese writes the kana beside every kanji, `海《うみ》`; the reading is made from it.

## D5 How big

One learner loads the sentences of a language and the help in one other. Each pair stays under 700 KB (280 KB sent); the largest, Japanese with French, has 672 KB (264 KB sent). The test checks each language, and the sum of all files only as a second guard.
