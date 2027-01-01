# Design

## D1 Where

`lib/grading/latin_word.dart` (pure Dart), called by `word_grader.dart` for words of a Latin track whose letters are not joined (the existing test). It decides first. When it does not say "right", the word may still pass as a copy of the model.

## D2 How

1. Strokes are cut where letters touch, and sorted along the line.
2. Every run of pieces that can be a letter is compared with every letter of the track (elastic matching, a coarse look first so that it stays fast), and with the height that letter has over and under the line.
3. The best way to share the pieces out over the asked word is found; the same table gives, for almost nothing, the score of every word one letter away (another letter, one missing, one too many).
4. The word is right when it scores well by itself and no neighbour scores clearly better; wrong when a neighbour does or the ink is no such word; else unsure.

## D3 Measuring

UJI Pen Characters v2. Everything is chosen on the 40 writers of the templates, each judged without their own letters, on Italian, Portuguese, Romanian, Croatian and half of the English words of the app, a few long ones and two German ones added. It is measured once on the 20 writers held out, on Spanish, French and other English words. Words are put together from one writer's letters with varied spacing, size, line, late dots and bars, and touching letters. Nobody wrote them as words.

## D4 Bars

90% of right words accepted, at most 5% refused, at most 5% of words with one wrong letter accepted, under 60 ms a word.

## D5 As built, and measured

A letter's cost is its elastic distance to the two nearest people's inks, how sure a small net (28 KB, trained on the same 40 writers) is of it, and how well its height suits the line. The margin is that cost for the asked word less that for its nearest neighbour: right up to 2.5, wrong beyond 5. A word may also pass as a copy of the model, now in every stretch and not on average. Print with at most a few letters run together (at least 0.6 strokes of a letter's size per letter) is read as print; truly joined words go where they went before.

Held-out writers, measured once with the limits fixed: 900 words, equal shares of every length, in the app's grader (`print_words_test.dart`, `EACH=15`), in per cent. Before this change, on 180 of the same kind: 4.4 accepted, 95.6 refused.

| letters | n | right: accepted | unsure | refused | look-alike wrong, accepted | random wrong | dropped | doubled | another word |
|---|---|---|---|---|---|---|---|---|---|
| 2 | 75 | 88.0 | 5.3 | 6.7 | 0.0 | 1.5 | 0.0 | 1.3 | 0.0 |
| 3 | 95 | 92.6 | 2.1 | 5.3 | 2.1 | 1.1 | 0.0 | 4.2 | 0.0 |
| 4 | 99 | 92.9 | 5.1 | 2.0 | 3.0 | 1.0 | 0.0 | 6.1 | 0.0 |
| 5 | 116 | 88.8 | 7.8 | 3.4 | 3.4 | 0.9 | 0.0 | 0.9 | 0.0 |
| 6 | 92 | 88.0 | 6.5 | 5.4 | 2.2 | 0.0 | 0.0 | 3.3 | 0.0 |
| 7 | 119 | 84.0 | 10.1 | 5.9 | 3.4 | 0.0 | 0.0 | 2.5 | 0.0 |
| 8 | 108 | 87.0 | 8.3 | 4.6 | 2.8 | 0.0 | 0.0 | 2.8 | 0.0 |
| 9 | 99 | 72.7 | 17.2 | 10.1 | 1.0 | 1.0 | 0.0 | 4.0 | 0.0 |
| 10 | 97 | 83.5 | 14.4 | 2.1 | 4.1 | 0.0 | 0.0 | 3.1 | 0.0 |
| **all** | 900 | **86.3** | 8.7 | 5.0 | 2.6 | 0.6 | 0.0 | 3.1 | 0.0 |
| every letter apart | 760 | 91.1 | 7.0 | 2.0 | 2.1 | 0.5 | 0.0 | 1.4 | 0.0 |
| pen ran on somewhere | 140 | 60.7 | 17.9 | 21.4 | 5.0 | 0.8 | 0.0 | 11.0 | 0.0 |

English 87.0, Spanish 86.3, French 85.7. An accent left out is accepted in 1.7.

**The 90% bar is missed by 3.7 points**; the other two are met. It is met for words whose letters all stand apart. What limits it:
- letters the pen ran on into (one word in six here, our guess of how common that is);
- long words, where every letter is a chance to look like another;
- 40 writers. On the writers the limits were chosen on, the same limits accept 92.1, refuse 3.4 and let 3.6 look-alikes pass. A larger net, a longer training, two nets together and training with more tails between letters gave nothing more. A margin of 3 would accept one word in a hundred more there, and let more than 5% of doubled letters pass; it was not taken.

These are single letters set side by side. A real person's word may be better (one flow, one size) or worse (letters change next to each other). ç, ß, đ, œ, æ and all marks but the acute, ñ and ü are put together from the writers' other ink, for templates and tests alike.

Time: 2 ms a word at the median and 31 ms at most, compiled to JavaScript in Node (n = 400), with the same results as the native code to three decimals; in the app's grader with the outline 26 ms, 95% under 76 ms (the outline alone took 21 and 52). Not timed on an iPad.

## D6 For the feedback notes

`Assessment.reading` holds a `LetterReading` for each letter of the asked word: its ink (cut where letters touch), whether it was read, what it looks like instead (empty: it should not be there, or it is missing), and how near it is to somebody's letter. `Assessment.letters` is filled from it.
