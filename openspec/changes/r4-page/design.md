# Design

The page has three times: **before** (read, listen, write), **help** (words get their meaning) and **after** (the whole text, what it means, why it is funny). Each time shows only what belongs to it, and every thing has its place from the start: nothing that lies on the page moves when something comes.

## D1 The head: two rules at the top

Before the verdict: the kind of text as a ballpoint icon with its name ("pun", "fact"), then the coloured tag of the practice cards: "one word", "3 words", "a sentence". The verdict takes the same two rules afterwards, as it did, and with it "that fits too! the sentence had: meal". The name stands beside the icon because a drawing alone does not tell a saying from a proverb.

## D2 The writing: cells

The answer is a list of **cells**. A cell has its text, its place, its own guide lines and its own ink (`InkController`). One cell is today's box, unchanged.

| Asked | Cells |
|---|---|
| one word | one box |
| several words, early | one box for each word, standing in the sentence like words; they wrap with it |
| several words, later | one box |
| more than fits one line at a good size | one box with two or three lines, a guide line each |

Ink belongs to the line the pen came down in. Before reading, a mark that lies nearer to the ink of a neighbouring line (an accent, a dot, a long tail) is counted there. Each line is read with its own words, so the marks of the teacher stay where the ink is. If the lines do not pass one by one, all of it is laid end to end, top to bottom, and read as one line: whoever breaks the lines elsewhere is right too. A right-to-left script runs its boxes from the right; its lines go from top to bottom like all others.

The eraser empties all cells. Only the first cell that is not written yet shows the order of strokes.

"Early" is fewer than eight answers of a word or more read in that language; after that one box in three pages of four, so that both stay known.

## D3 Meanings over the words

`help.before(sentence)` holds the key words. Low marks up to three with a light highlighter and writes their meaning over them in ballpoint; Full marks all. They come one after another, first after 0.2 s when tapped. Room over every line is kept by the composer. A meaning that finds no room over its word is written beside the page as before (`word = meaning`), so none is lost. Beside them stay the misspelling to avoid, and with Full the related sentence. The translation and the reading are no hints any more (60).

Before the answer a sentence with a note may say, with Full, only what kind of trick it is: "a word here says two things", "a joke: it is not true", "one word is spelled wrong on purpose", "the words do not mean what they say".

## D4 The tools under the sentence

One row of 44 pt: the **mouth** reads aloud, **A over a letter of the script** shows the transliteration, and after the answer a **folded paper** unrolls what it means. An icon without its data is not there.

Transliteration stands in pencil directly over each word, the meaning above it. Over the gap it stands only after the answer. The choice is remembered.

## D5 Sound

A tap on a word says the word. The mouth reads from the beginning; at the gap it is silent for 0.7 s and reads on. After the answer it reads everything, and the marker goes along in every case. Nothing said before the answer contains it.

## D6 After the answer

- Over the box: the right form, how it sounds, and its meaning. This is also the place where someone who wrote another word that fits sees the sentence's own.
- The meaning of the whole text on a slip of paper under the sentence, folded until asked for.
- The explanation, where there is one, by itself on a taped note: why, then each word with its spelling and meaning. It lies in the largest free place, or on the left page; never over the text or the box. It scrolls when long. The page waits long enough to read it.
- The share icon, whatever the quality. The page does not turn while the sheet is open and goes on afterwards.

## D7 What is left out

Practice icons for each word, a dictionary, a second translation setting. One row of three icons is what a child can learn in a day.

## Pictures

In `pictures/`. What they showed, and what was changed, is at the end of `tasks.md`.
