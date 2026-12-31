# Scribbles in the other languages

Measured on 31 December 2026, after Korean was added. English, Spanish, French, Arabic, Hebrew, Japanese and Korean have Scribbles. Eleven other languages the app teaches do not.

## What Korean needed

| Step | Measured |
|---|---|
| Sentences written | 401 (320 asked for), 120 words |
| Drafting them | 15 minutes of an agent's time, about 100,000 to 110,000 tokens written (counted roughly, not metered) |
| Corrected while drafting | about 85 lines |
| Second reading of all 401 | 50 changed, 0 dropped. Most had a second possible answer |
| Changed after that | 10 more: 2 small faults, 8 that read or fitted badly on the drawn pages |
| Second reading, words, and the checker's rules | 6 minutes |
| Font, build and first app changes | 4 minutes, once the sentences were there |
| Pictures, grader, tests and notes | the larger half of the whole job |
| Native speaker | none. **Nobody who speaks Korean has checked it** |
| Added to the app | 303 KB of sentences (131 KB compressed), 241 KB of font (721 to 1,228 characters) |

About one sentence in seven was changed after the draft was thought finished. Expect the same elsewhere, and more where the writer knows the language less well.

## What each language still needs

All of them need about 400 sentences and 120 words: as much as Korean, so about 100,000 tokens for the draft and a second reading of every sentence. The last column is what comes **on top** of that. It is a judgement from Korean, not a measurement.

*Topic words*: how many of the 246 shared words the app already has, not counting the 120 new ones for Scribbles. *Grader*: words of the app's own list written by simulated hands; "right" is right words accepted, "one off" is words with one wrong or missing letter accepted by mistake (lower is better). About 65 right and 85 wrong words each (Chinese: 75 and 100).

| Language | Topic words | Reading aid | Page font | Right | One off | Lines and gap | On top of the text |
|---|---|---|---|---|---|---|---|
| Portuguese | 215 | not needed | ready (Kalam, Caveat) | 98% | 22% | as Spanish | nothing |
| Italian | 203 | not needed | ready | 100% | 20% | as Spanish; `l'` before a word | word rules |
| Romanian | 217 | not needed | ready | 100% | 11% | as Spanish; the article is an ending | word rules |
| Croatian | 221 | not needed | ready | 98% | 18% | as Spanish; case endings | word rules |
| Nahuatl | 69 | not needed | ready | 100% | 34% | as Spanish; long words | see below |
| Russian | 246 | needed; words have one | body font: Kalam has no Cyrillic. Noto Sans or Marck Script have it | 100% | 18% | as Spanish; case endings | a face, a romanizer, word rules |
| Macedonian | 215 | needed; words have one | as Russian; Noto Sans lacks ѐ ѝ „ | 100% | 15% | as Spanish | as Russian, and 3 characters in the font |
| Greek | 199 | needed; words have one | neither Kalam nor Caveat has Greek; Noto Sans lacks ϊ ϋ ΐ ΰ | 100% | 17% | as Spanish | a face, a title font, 4 characters, a romanizer |
| Hindi | 246 | needed; words have one | Noto Sans Devanagari, body and title | 100% | 42% | breaks at spaces; a gap inside a word must not cut a cluster or a vowel sign | a face, a romanizer, a rule for the gap |
| Telugu | 170 | needed; words have one | Noto Sans Telugu, body and title | 100% | 30% | as Hindi | as Hindi |
| Chinese, simplified | 246 | needed: pinyin; words have it | LXGW WenKai has 705 Chinese characters. It must be cut again for the sentences | 100% | 2% | breaks anywhere, as Japanese | a face, font, checked pinyin |
| Chinese, traditional | 246 | needed: pinyin; words have it | LXGW WenKai TC, the same | 100% | 3% | as simplified | as simplified, and a second reading for Taiwan's own words |

Korean itself: 97% and 5% on this test. A test of the Scribbles answers with one jamo changed (물 for 말) is much harder: 98% of right answers accepted, but also **36% of the wrong ones** (166 of each).

### Download

Each language adds about 300 KB of sentences, 105 to 130 KB compressed. All seven together are 2.93 MB on disk, and `test/scribbles/pack_test.dart` allows 3.0 MB, so the next language needs a higher limit. Alphabets add nothing or a few KB of font. Chinese adds more: Korean's font grew by 475 bytes a character. The Japanese sentences use 646 kanji and mix them with kana; Chinese has no kana, so expect several hundred new characters, and a few hundred KB, for each of the two fonts.

### What a native speaker should check

- **Every language:** is there exactly one natural answer; are jokes, puns and proverbs right and funny; is the politeness right for work and for friends.
- **Portuguese:** Brazil or Portugal. Choose one before writing.
- **Italian, Romanian, Croatian:** articles, clitics and case endings beside the gap. They can give the answer away or contradict it.
- **Russian, Macedonian:** case and aspect around the gap; stress in the reading aid; ё or е.
- **Greek:** accents, and capitals without them.
- **Hindi, Telugu:** gender or verb agreement with the answer, spelling variants, everyday words against Sanskrit ones.
- **Chinese:** measure words (a second one often fits), pinyin of characters with two sounds, and for traditional the words used in Taiwan.
- **Nahuatl:** which variety and which spelling. The app has 69 topic words and few written sources to check against. An agent should not write 400 sentences without a speaker.

### Order

Portuguese, Italian, Romanian and Croatian first: only text and word rules. Then Russian and Chinese: many learners and good words, some code. Greek, Macedonian, Hindi and Telugu after that. Nahuatl only with a speaker.

## To add a language

1. Write `content/<lang>.jsonl` and `content/words-<lang>.jsonl`. `lua docs/research/scribbles/content/check.lua <lang>` must say 0 errors.
2. Add one row to `M.languages` in `tool/scribbles/vocab.lua`: track, packs, fonts, how its words behave. Add its country names in the same file.
3. If it is not in Latin letters, add a row to `ScribbleFace.of` in `lib/scribbles/face.dart`.
4. If the build names characters missing from the font, cut the font again (`assets/fonts/script/SOURCES.txt`).
5. Run `lua tool/scribbles/build.lua`, add the language to `test/scribbles/scribble_helpers.dart`, and look at the pages: `flutter test tool/scribbles/sheet_test.dart --update-goldens --dart-define=SCRIBBLE_LANG=<lang>`.

The Settings note, the topics and the offline list take the language from the build.

### What in the code still knows a language

- `tool/scribbles/vocab.lua` and `ScribbleFace.of`: meant to, one row each.
- `lib/scribbles/hints.dart`: hints are in English, Spanish and French.
- `lib/scribbles/items.dart` and `tool/scribbles/build.lua`: Japanese kana behind a kanji answer.
- `arabicJoins` in `lib/scribbles/face.dart`: the only rule for a gap inside a joined word. Hindi and Telugu need their own.
- A romanizer for each language that needs a reading (`tool/scribbles/romanize_ko.lua` is Korean's).

## Open for Korean

- A native speaker's reading.
- Stroke order. Only 108 syllables have it. 302 of the 401 answers hold a syllable without it, so there the page shows no strokes and the grader compares shapes only. A trial that made strokes for 341 more syllables from their jamo was mostly good, but many compound vowels lay beside the letter, so none were added.
- One jamo off passes too often (above). Tried on an earlier sample: giving the grader every syllable one jamo away as a rival cut it from 40% to 17%, but refused 8% of right answers instead of 1%, so it was left out. Good strokes are the better way.
