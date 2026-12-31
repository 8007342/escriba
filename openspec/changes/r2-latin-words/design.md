# Design

## D1 Where

`lib/grading/latin_word.dart` (pure Dart), called by `word_grader.dart` for words of a Latin track whose letters are not joined (the existing test). It decides first. When it does not say "right", the word may still pass as a copy of the model.

## D2 How

1. Strokes are cut where letters touch, and sorted along the line.
2. Every run of pieces that can be a letter is compared with every letter of the track (elastic matching, a coarse look first so that it stays fast), and with the height that letter has over and under the line.
3. The best way to share the pieces out over the asked word is found; the same table gives, for almost nothing, the score of every word one letter away (another letter, one missing, one too many).
4. The word is right when it scores well by itself and no neighbour scores clearly better; wrong when a neighbour does or the ink is no such word; else unsure.

## D3 Measuring

UJI Pen Characters v2. Everything is chosen on the 40 writers of the templates, each judged without their own letters, on English, German-like, Italian, Portuguese, Romanian and Croatian words. It is measured once on the 20 writers held out, on Spanish, French and other English words. Words are put together from one writer's letters with varied spacing, size, line, late dots and bars, and touching letters. Nobody wrote them as words.

## D4 Bars

90% of right words accepted, at most 5% refused, at most 5% of words with one wrong letter accepted, under 60 ms a word.
