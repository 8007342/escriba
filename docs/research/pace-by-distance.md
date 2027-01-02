# Pace by the distance of language and script

For requests 37 and 38 (`plan/notebook-round-four.md`): who writes the alphabet already starts at words, and the pace goes by distance. What is known, and how the numbers in `lib/learning/nearness.dart` follow from it or are judgement.

## What was read, and how

Many publishers' pages could not be reached from here (the connection was reset). The abstracts marked **A** were read as OpenAlex gives them, not the papers; **W** is a Wikipedia page that was opened. What turned up only as a search result is listed apart and carries no number.

| | Source | What it says |
|---|---|---|
| 1 A | Asselborn and others 2021, [npj Science of Learning](https://doi.org/10.1038/s41539-021-00084-w) | 190 children in Kazakhstan who had never been taught Latin letters wrote them better with each year of Cyrillic. The authors read this as transfer of fine motor control; some differences between the scripts stayed the same in every grade. |
| 2 A | Salameh-Matar, Basal, Weintraub 2022, [BJOT](https://doi.org/10.1177/03080226221103141) | 95 pupils writing Hebrew and Arabic: transfer between the two was not uniform, and stronger from Arabic. Reading speed and automatic writing in the second language and speed in the first explain 70% of writing speed in the second. |
| 3 A | Melby-Lervåg and Lervåg 2011, [meta-analysis](https://doi.org/10.1111/j.1467-9817.2010.01477.x) | Decoding carries over from one language to another with a moderate to large correlation, and the writing system moderates it. Vocabulary carries over little. |
| 4 A | Schepens, van der Slik, van Hout 2015, [L1 and L2 distance, L3 Dutch](https://doi.org/10.1111/lang.12150) | Distance in words and word forms explains 47.7% of the differences in scores between first languages, and the distance of a second language 32.4%. |
| 5 A | Chiswick and Miller 2005, [Linguistic distance](https://doi.org/10.1080/14790710508668395) | How hard Americans find a language serves as a measure of distance, and predicts how well immigrants speak English. |
| 6 A | de Groot and Keijzer 2000, [Hard to learn, easy to forget](https://doi.org/10.1111/0023-8333.00110) | Cognates are easier to learn and are forgotten less. |
| 7 A | Brennan and Heneman 2025, [Hangul](https://doi.org/10.1186/s40862-025-00348-7) | 34 English-speaking adults: teaching by syllables gave better reading of trained and of new words than teaching by letters; teaching by letters was better for the letters. |
| 8 A | Heneman and Brennan 2019, three grain sizes for Hangul | Word and syllable teaching helped new words, letter teaching the letters; every group gained from day 1 to day 2. |
| 9 W | [Lexical similarity](https://en.wikipedia.org/wiki/Lexical_similarity), after Ethnologue | French-Italian 0.89, Spanish-Portuguese 0.89, Spanish-Italian 0.82, Portuguese-Italian 0.80, Italian-Romanian 0.77, Spanish-French, Portuguese-French and Romanian-French 0.75, Portuguese-Romanian 0.72, Spanish-Romanian 0.71, English-French 0.27 (0.56 when words from French and Latin count), English-Romanian 0.25, English-Russian 0.24, English-Portuguese 0.20. |
| 10 W | [Hangul](https://en.wikipedia.org/wiki/Hangul) | 24 basic letters, built from a few shapes by adding lines; syllables stand in blocks. |

Seen only as search results: 50 Russian-English readers named new words slowest when these held letters both alphabets share with different sounds, and still caught up after some meetings (Bermúdez-Margaretto and others 2021); English speakers hearing Russian did nearly everything right but for the familiar letters with another sound (Showalter 2018, as told by Shepperd 2024); adults without Cyrillic could not read Cyrillic words, partly familiar letters or not (PMC5378796); the US State Department plans 30 weeks for Spanish and French, about 44 for Russian and Greek, 88 for Arabic and Korean.

**Not found:** any study that gives a pace, in letters or words a day, by script distance, or one that compares adults learning to write several scripts. Every pace below is therefore judgement, checked with simulated learners only.

## What follows

1. **Two distances, not one.** Script skill carries over strongly, vocabulary hardly (3). The distance of the script sets the pace of letters; that of the language sets where words begin, and how long a word already known in part may wait for its first review (6: cognates are easier to learn and are forgotten less). How often a word is repeated goes by how the learner wrote it, not by the language. The days chosen are judgement.
2. **The same alphabet: no letters.** There is nothing to transfer, the learner has the skill. Single letters come only when one was missed. A letter the own languages lack is an accent or a small change and gets one card.
3. **Greek and Cyrillic lie in between.** The hand carries over (1). Letters with the same shape and sound (а о к м т е; α ο ι κ τ) need to be seen once. The others are new.
4. **False friends take care, not speed** (the two studies on shared letters). At most two are begun at once, none is skipped ahead, and none counts as known after one look.
5. **Korean** is an alphabet with few shapes, but none the learner has written. Its blocks are made of letters: teach them in syllables and words early (7, 8), and do not teach a block as if it were a new character.
6. **Related words come first**, as they already do (6): the app compares the word with the same word in every language the learner knows.
7. **Who knows several languages**: each counts (4). The nearest one decides, as it holds what there is to transfer, and every further script adds a little. How much is judgement.

## Script: how much of writing it carries over

From 0 (nothing) to 1 (the same alphabet). Anchors: the share of letters a writer of Latin has already in shape. In the app's Russian 14 of 33 letters have a familiar shape (7 the same letter, 7 false friends); in the Greek file 5 of the 25 letters without accent are marked as the same and 6 or 7 as false friends. Half a point for these, with the hand's skill in an alphabet of separate letters, and the rest placed around them.

| learning | known: Latin | Cyrillic | Greek | other |
|---|---|---|---|---|
| Latin | 1 | 0.6 | 0.5 | 0 |
| Cyrillic | 0.5 | 1 | 0.6 | 0 |
| Greek | 0.5 | 0.6 | 1 | 0 |
| Hangul | 0.25 | 0.25 | 0.25 | Chinese, Japanese 0.15 |
| Hebrew | 0.1 | 0.1 | 0.15 | Arabic 0.3 |
| Arabic | 0.1 | 0.1 | 0.1 | Hebrew 0.25 |
| Devanagari | 0.1 | 0.1 | 0.1 | Telugu 0.3 |
| Telugu | 0.1 | 0.1 | 0.1 | Devanagari 0.3 |
| Chinese (both) | 0 | 0 | 0 | the other Chinese: 1, with the characters that differ as new ones; Japanese 0.5 |
| Japanese | 0 | 0 | 0 | Chinese 0.4, with the shared kanji as known shapes |

Arabic and Hebrew both run from right to left and leave out most vowels, but share no shapes (2: transfer, but not uniform). Devanagari and Telugu order and combine their signs in the same way, with other shapes. Each further writing system known adds 0.05, up to 0.1, below the same alphabet.

Someone who *understands* Russian or Arabic need not write it (many heard it at home). For Latin letters the app takes it for granted, as its own text is in them; for the others it asks with words first and goes back to letters when they do not come.

## Language: where words begin

The values of source 9 where there is one. English to French, Spanish, Italian and Portuguese is set to 0.5 and 0.45, nearer to the count that includes words from French and Latin, as the owner asked for one group; Romanian 0.4. By judgement: Croatian-Macedonian 0.6, Russian-Macedonian 0.55, Croatian-Russian 0.45, Arabic-Hebrew 0.3, Japanese-Chinese 0.3, Japanese-Korean and Chinese-Korean 0.2, Spanish-Nahuatl 0.15, Hindi-Telugu 0.2; the Chinese scripts write one language: 1. Everything else 0.1.

It decides how long the first words are (two or three letters for a far language, about five for a near one), and nothing about how often a word comes back.
