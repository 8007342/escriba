# Hebrew and Devanagari: how words are formed by hand

Research for stroke-order demos, written on 2026-12-28. It belongs with `ductus.md` (letters, sources, licences) and `ductus.json` (the same as data). Source ids in backticks are those of `ductus.json`. Nobody who writes Hebrew or Hindi has reviewed this.

## 1. Hebrew: separate letters, two alphabets

### What a word is on paper

- **Letters do not join.** In block print and in the everyday cursive, each letter is its own pen-down (or two). `routledge-etzion`: "Unlike English, the letters of the Hebrew cursive alphabet are not connected to each other." There are no positional forms except the five finals (ך ם ן ף ץ), which are used only as the last letter of a word.
- **Direction.** Words run right to left. Inside a letter the pen mostly runs the other way along the top: in both sources with per-letter diagrams, a roofed letter (ב ד ה ח כ ר ת and others) starts at the **upper left**, runs right along the top and comes down the right side (`rosen-course` for cursive, `motizzle-hebrew` for block print). A base stroke, where there is one (block ב), runs right to left. So the pen jumps back to the left after every letter. This is a rule of the hand, not a fault.
- **Cursive is quick because it is one stroke per letter.** Hebrew Wikipedia (`wiki-he-cursive`): almost every cursive letter is written in a single pen movement. In `rosen-course` only א ה ח ק ת are drawn with two numbered strokes.
- **Vowel points (niqqud) are not written by adults.** `fsi-hebrew`: "most adult native Israelis do not use them and even have difficulty punctuating a text correctly." `rosen-course`: niqqud is "almost not used in cursive writing". If a demo shows a pointed word, the points come after the letters; no source opened says in which order.

### What this means for grading a handwritten Hebrew word

| Topic | Finding | Consequence for the grader |
|---|---|---|
| Segmentation | Letters are separate, so a gap between letters is normal and a touch between two letters is an accident of speed. | Segment by letter, right to left. Never require a join, never fault a touch. |
| Spacing | No source opened gives a measured letter gap or word gap for Hebrew handwriting. | Use the font's advance widths as the model and grade spacing loosely. Needs measured data or a reviewer. |
| Line | Letters sit on the baseline and fit between two lines. `routledge-etzion`: some cursive letters extend over the upper line or under the bottom line, without a list. `fsi-hebrew`: in print ך and ן extend below the line. That ל rises above the line and ף ץ ק also go below it is background knowledge, not from a source opened. | Height class (ascender, x-height, descender) is a feature to grade: it is what separates ו from ן and ד/ר from ך. |
| Stroke order across the word | Letter by letter, right to left. Nothing is postponed to the end of the word (no dots, no bars), unlike Arabic. | Order between letters can be checked safely. Order and count of strokes **inside** a letter should not be judged: the two sources disagree on counts for some letters, and writers vary. |
| Finals | A final form in the middle of a word, or a non-final form at the end, is a spelling error, not a shape error. | Report it as "wrong form for this position". |
| Block or cursive | See `ductus.md` §3. The same letter in block and cursive is one item with two allographs. | Pick the reference set from the hand the learner chose. Never grade cursive ink against the block model or the reverse. A mixed word (some letters block, some cursive) should be accepted with a note, not rejected. |

## 2. Devanagari: syllables hung from one line

### What a word is on paper

- **The unit is the syllable (akshara)**, not the letter: a consonant or conjunct with its vowel sign and marks (`snell-script`: "the basic unit of Devanagari is the syllable"). Syllables are written left to right.
- **The word hangs from the headline (shirorekha).** On lined paper the headline lies on the printed line and the letters hang below it, filling about two thirds of the space (`snell-hindi`, `snell-script`, `fsi-hindi`, `lambert`, `mcgregor`).
- **Order inside a syllable** (`mcgregor`): first the parts under the headline, from left to right; then subscripts and superscripts; last the headline. `lambert` says the same for conjuncts and adds that vowel signs are added before the headline is written.
- **When the headline is written** is the one real disagreement:

| Version | Who says so | Read how |
|---|---|---|
| **Per character or syllable**: finish each one with its top line before starting the next. | `snell-script`: "When writing a whole word, finish each character by adding its top line before moving on to the next." `mcgregor`: "finally, the headstroke to the entire syllabic" ("best written, at least at first, in the following order"). `lambert`, `goldman`, `coulson`, `perry` describe the headline as the last stroke of each letter. | Scan or full text, sentence read |
| **Once per word**: all letters first, then one line across. | `fsi-hindi`: "the letters are first written without the top line. After all the letters of a word have been written, the top line is drawn straight across, joining them all in one." `snell-script` allows it as the fluent form: "only when you feel completely at home in the script and need to write faster should you take the short-cut of writing all the top line across a whole word in a single stroke." | Full text, sentence read |
| Once per word (a university script course) | IU Pressbooks *Hindi script* course | **Search-result snippet only**, page not opened |
| Headline first, or last, or left out | A Google patent on Devanagari handwriting segmentation says the shirorekha may be the first or the last stroke. `shapiro`: "In rapid writing ... the rekha is often omitted." | Patent: snippet only. Shapiro: full text |

**Recommended default.** For a single letter: headline last (every source agrees). For a word shown to a beginner: headline **per syllable**, because the two books written for foreign adult beginners of Hindi that state a learner rule (Snell, McGregor) say so and one of them names the word-long line as the later short-cut. Show the one-stroke word line as the second, "fluent" variant. The grader must accept both, and must not expect the headline at any fixed place in the stroke sequence.

- **Breaks in the headline are part of the letter.** `snell-script`: "Some characters have a small break in the top line (ध dha, भ bha); this must be carefully maintained, to prevent the characters becoming confused with similar ones without such a break (घ gha, म ma)." `fsi-hindi`: for ध "being careful not to run the top line all the way across"; भ is "open at the top" and "the first stroke includes a bit of the top line"; थ "need not be closed at the top, but it may be". The same holds for झ and for the old forms of अ and ण. A word-long line therefore has to be **lifted** over ध भ (and usually थ), so even the "one stroke" variant is several strokes in such words.
- **Marks above the line** (े ै ो ौ, the hook of ी and ि, anusvara, candrabindu, reph) and **below** (ु ू ृ, nukta, virama). `fsi-hindi`: the consonant is written first and े is then added above it; for ो the vertical first, then the upper line, then the top line "when the word is finished". `lambert` and `mcgregor`: vowel signs before the headline. In the stage drawings of `snell-script` the hook of ई and the upper stroke of ऐ ओ औ appear **after** the letter's own top line. So "matra before or after the headline" is not settled between the books; see `ductus.md` §6.
- **ि stands left of its consonant.** The left-to-right rule of `mcgregor` puts it first. No source opened says in words "write ि before the consonant", and its hook has to reach over a consonant that is not yet there, so some writers add it afterwards. Not settled.
- **Conjuncts** follow the same rule (`lambert`): left member (usually a half form without its upright) first, then the right member, then signs, then the headline. The repha (र् above the line) and the subscript र are marks, written after the body. Visarga has no headline (`snell-script`).

### What this means for grading a handwritten Hindi word

| Topic | Finding | Consequence for the grader |
|---|---|---|
| Segmentation | Letters are tied together by the headline, so connected-component analysis sees one blob per word. | Segment by the model's syllable boxes along the headline, or remove the headline band first. Do not expect one component per letter. |
| Headline, count | One stroke per word, one per syllable, or pieces between breaks: all taught. | Accept any number of headline strokes. Grade the headline as an **area** (is there ink along the top of each letter that needs it?), not as a stroke. |
| Headline, order | Last per letter, last per word, and in the field sometimes first. | Never fault headline order. In a demo-only script profile (as for Arabic) the order stays out of the grader anyway. |
| Headline, direction | Left to right for a right-handed writer (`coulson`, the only source that states it in words; the stage drawings and animations do not show direction). A left-handed writer draws it right to left (`coulson`). | Do not fault direction. |
| Headline, gaps | Gaps over ध भ (थ, झ) carry meaning. Gaps between letters of one word are a slip of the hand; a gap between words is required. | Fault a **closed** top on ध भ (reads as घ म). Do not fault small gaps between syllables. A headline that runs on into the next word is a spacing error. |
| Headline, missing | Left out in rapid writing (`shapiro`). The Indian standard keeps it: "शिरोरेखा का प्रयोग प्रचलित रहेगा" (`is16500`). | For a learner, a missing headline is a fault worth a note, not a wrong word. |
| Hanging | Letters hang from the line; they do not stand on a baseline. | Align ink to the model by the headline, not by the bottom of the ink box. |
| Spacing | No measured letter or word gaps found. Inside a word the bodies nearly touch; the upright of one letter is the right edge of its box. | Use font advances; grade loosely. |
| Marks | Above and below the body, small, and late. | Assign a mark to the nearest syllable; grade presence and side (above, below, left, right), not order. |
| Stroke count | The books split the same letter differently: `fsi-hindi` counts क as 3 strokes, the stage drawings of `snell-script` and the Commons animations show 4 stages. | Never grade stroke count. |

## 3. Left to do before words can be demonstrated

- Hebrew: a second, independent per-letter source for both hands (see `ductus.md` §10), and measured spacing.
- Hindi: a decision by a writer of Hindi on the default for the headline and for matras above the line; the order of ि; pen data for real words (none found under any licence).
