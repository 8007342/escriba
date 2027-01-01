# Design

## D1. What cards ask today

Counted over the 19 tracks, for a learner who understands English (`tool/card_kinds/sweep_test.dart`, no voice; other languages change the words, not the kinds): 1101 letters and 4531 words.

| asked today | shown today | what a learner can take it for |
|---|---|---|
| copy a letter or word | write р | the Latin p |
| a letter by its name | write er; for kana, Greek, Telugu, Devanagari, Macedonian: write o | For most of these cards the "name" is only the sound. The sound o, the letter o, the shape o |
| a letter by its sound | write “ē” | fine, but the script is not named |
| a letter by a meaning | write candle | wanted is ろ, the first sign of the word for candle; 823 cards |
| a word by its meaning | write son, write net, write pan | the meaning, or how it sounds: сон is "son" and means sleep, パン is "pan" and means bread |
| a word by an emoji | write 🌙 | moon, night, month |
| a word or letter by ear | write, a note | fine |
| a word with a gap | write _asa | casa, masa, pasa: what it means stands elsewhere |
| read one hand, write the other | read | in which hand to write |

Wrong clues found: "retroflex" for ट ठ ड ढ ण ष (the note in brackets was taken for the name), "none" for क्, "modifier" for क़. Clues with two answers: Greek ι/η, ο/ω, σ/ς; kana お/を, じ/ぢ, ず/づ; kanji 木/気, 日/火; Telugu ఆ/కా; Hangul ㅏ/아; Nahuatl _acatl (n, y, z).

Look-alikes with another sound: Cyrillic в н р с у х и п г ѕ ь; Greek ρ ν η υ χ ω γ σ; Hebrew ס ם ו ן ח ט ש ע; Arabic ه ا ل و; Hangul ㅇ ㅣ ㄴ ㄷ ㅌ ㅋ; kana し レ エ ノ ん. The digit ٥ is not taught yet.

## D2. What others do

Read as abstracts and summaries in a web search on 2026-12-31, unless marked (page). The full papers were not read: nngroup.com, pmc.ncbi.nlm.nih.gov, journals.uc.edu and community.wanikani.com refused the connection.

- The same confusion, in an app: WaniKani asks "reading" and "meaning" in the same place and font and differs by a black or grey bar. Its users answer the wrong one and ask for colour and icon, for years. [Differentiate Reading & Meaning](https://community.wanikani.com/t/differentiate-reading-meaning/49147), [Better differentiate](https://community.wanikani.com/t/better-differentiate-between-reading-and-meaning/33730). A faint difference of colour is not enough: form, place and words must differ too.
- An icon needs its words beside it, always visible: [NN/g, Icon Usability](https://www.nngroup.com/articles/icon-usability/).
- Colour is never the only sign: [WCAG 2.2, 1.4.1](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html) (page).
- Across cultures: of 54 medical icons, those that failed for cultural reasons used metaphors and learned signs; pictures of things and body parts did better. [Zender and Cassedy 2014](https://journals.uc.edu/index.php/vl/article/view/5880). In another study Swedish and American readers missed the 66.7 % mark on 16 of 21 small symbols: [Understanding small graphical symbols](https://www.academia.edu/22237653/Understanding_small_graphical_symbols_a_cross_cultural_study). So: ear, mouth, pencil, book, and no light bulb, no lone question mark, no letter A.
- Symbols for people who cannot speak ([ARASAAC norms](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11533329/)): pictures of things and of plain actions are guessed best, abstract notions worst. "Means" and "is called" are abstract, so they lean on their words most.
- How icons for the four skills look in courses: an ear or headphones for listening, a mouth or speech bubble for speaking, a book for reading, a pencil for writing; keys of activity books print the verb beside them.
- A sound is written apart from a letter's name: /o/ between strokes in [phonics](https://www.naeyc.org/resources/pubs/yc/mar2015/letter-sound-relationships), where names and sounds are known to be confused. Few learners read slashes; quotation marks in a speech bubble say the same.
- "Look, copy, cover, write, check" and "trace, copy, write from memory" are the words of school worksheets.
- Look-alikes are taught as a group of their own, "false friends": [Wikibooks Russian](https://en.wikibooks.org/wiki/Russian/False_Friends).
- A question on a memory card gives the context it needs: [SuperMemo, twenty rules](https://www.supermemo.com/en/blog/twenty-rules-of-formulating-knowledge) ("context cues", "combat interference").

No source was found that tested an ear or a mouth for these very meanings, and nobody has tested ours. The sentence carries the meaning; the icon makes it quick the second time.

## D3. The kinds

| kind | icon | marker | form of the clue | sentence |
|---|---|---|---|---|
| copy | a line and a pencil drawing the same line | sky blue | the letter itself, large; beside it "≠ p" for a look-alike | Copy this Cyrillic letter. It is not a Latin p. |
| sound | an open mouth, speaking | lavender | in a speech bubble, in quotation marks | Write the Cyrillic letter that sounds like this, as in “ruka”: |
| hear | an ear | turquoise | a sound wave, no letters | Listen, then write the Arabic word you hear. |
| name | a tag on a string | pink | on the tag | Write the Hebrew letter called: |
| meaning | a thought cloud with "=" | orange | the word, plain, and its drawing | Write the Greek word for: |
| missing | three boxes, the middle one empty | sand | the word with its gap | Write the missing Spanish letter. The word means “house”. |
| reading | an open book | cool grey | the word in the other hand | Read this, then write it in cursive. |

- Yellow, green and red stay with the feedback. The markers differ from its yellows and greens in ordinary sight. Seven light colours cannot all stay apart for a colour-blind eye (simulated: turquoise, pink and grey run together), so icon, form of the clue and words differ for every pair.
- A vowel sign is asked on its base: "Write క with the Telugu sign that sounds like this".
- Where two letters share a sound, the sentence tells them apart, by the example word or by what is special ("at the end of a word").
- A letter asked by a meaning becomes a word with a gap, or, when the letter is not to be seen in its example, the question of its sound.
- The look-alike note stands only on copy cards: from memory it would help too much.
- An English-only learner without a voice got an empty question for English words: now the first letters.

## D4. Where it stands

In the spot of `CardLayout`: icon and clue on one swash; the verb goes. The sentence stands on the two lines above, until the check. With an Arabic movement hint each gets one line. A drawing takes `CardLayout.drawing`, or what is left of the spot. On the left page of a memory card the icon stands larger in the place of the letter. The spot is at least 5.5 rules wide (was 4), so that a name like "samekh" keeps its size.

## D5. Drawings

`word_art.dart` lists which drawing of `assets/scribbles/` stands for which English meaning; the learner's own language is shown in words beside it, always. A drawing appears only where the meaning is already in the question or the word in sight: copy, meaning, missing. The icons are drawn in code with the pens of the rail.

Pen strips are the copy kind ("Write this … in one easy go."): they have nothing to hear.
