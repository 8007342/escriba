# Notebook flow: the owner's brief and decisions

Written 2026-12-31. This is the source for the researchers and the designer. The owner tests on an iPad A16 with an Apple Pencil, in the web app.

## Decided by the owner

### Cards
- One highlighted "this is what you write in the box" spot, in the same place and style on every kind of card. Copy cards show the exact letter or word there; memory cards show the clue (sound, picture, meaning).
- Cards are grouped in themes by what they ask for (a letter, a word, an initial, a sound, a name, an emoji ...), with the sharpie styles for themes and titles. Same controls, fonts and styles everywhere.
- The controls leave the space under the box, where the palm presses them. They go to the right of the box (left for a left hand) as small quiet icons, "check" and "next" included.
- One hint toggle: closed eye, then open eye when the characters fade in, then pencil when strokes show. A tap reveals the next step; it also advances by itself.
- Nothing that must be read while writing goes under the palm. That space, below the box, holds a hint found by lifting the hand: a meaning, an emoji, a similar word, a romanization, or for words the first letters ("WO___").

### Hint timing
1. Blank box. 2. The grey outline fades in for a moment and out. 3. Blank again. 4. The word fades in along its writing direction, so the learner can race it. 5. The full word waits. 6. Stroke order shows.
- Waits adapt to the word's complexity, the learner's progress, and how often the word and each of its characters were written correctly. While a word keeps being shown, stroke order is pushed back with exponential backoff, up to a few seconds.
- A brand-new letter starts blank too, with much shorter waits.
- Finishing after a hint counts as correct; the less help shown, the more credit.
- While writing, the red stroke ink is wiped around the pen, with a mask stretched along the writing direction. When the writing is complete the grey sample goes too: at grading only the learner's ink and the correction are shown.
- The box is about 10% larger for several characters, and ink up to about 10% outside it is still read.

### Rewards
- **No badges.** Nothing announced beforehand, collected or lost.
- Excellent calligraphy is rewarded: the page slows down for a little shine and sparkle, in a few different glam styles, shown with exponential backoff. A passing word and a "woah!" must look clearly different.
- Praise is specific, short, handwritten, in the language being learned, about what a teacher of that script would notice.
- Flow: a learner going fast is kept in flow (GameFlow and Valve's pacing work, with references in the specs), with an extremely subtle fire around the box at very high speed.
- A thermometer on the Progress page for how nice each quality of the hand is. It only rises. Since there are no badges, it reads from the excellent attempts (our reading; the owner has not confirmed this detail).

### Pace and variety
- The first Chinese characters are too simple. More variety must come long before mastery: not mastering a character usually means proportions or beauty, not that it is unknown. Allow more new characters at once.
- A letter the learner knows must not keep coming back alone (see "Known defect").

### Languages
- Chinese, Simplified and Traditional, gets stroke order for letters and words.
- Hebrew block letters: show the one open, unsourced order, marked beta, never graded.
- Roman, Cyrillic and every other script with a cursive: accept print or cursive from the first card. Many learners know cursive already and want to start with it.
- Web version first; the native iPad app later.

### Scribbles
- A big, ugly, torn sticker at the top left, "scribbles", with a mirrored e and similar "kool kid" lettering. A tap flips many pages across the notebook with a page-riffle sound and lands on a random scribble in an active language.
- About 20 highly detailed templates and 30 or more simpler ones: messy notes at an angle, underlines, exclamation marks, highlighters, sharpie, coloured ink, pen drawings. For example "Math exam on June 16th at 2pm", "Don't forget to return the physics book to Matt", "Chocolate cookie recipe"; also riddles, common sentences, tongue twisters, dad jokes, puns, original meme-style drawings, cute cats and dogs.
- A letter or word is missing, at some angle, size and colour, with enough context to fill it in. Full page, no instructions: only the breathing input box, with the hint timing above.
- When it is right the sentence is read aloud and the bottom right corner lifts for the next one. Quick settings: NextScribble Off / Slow / Fast, Slow by default; Off waits for a tap on the corner.
- It counts toward progress and uses only letters and words already met. Languages: English, Spanish, French, Arabic, Japanese, Hebrew first, written fresh in each. The owner checks English, Spanish and French (native); every other language is beta, and the Settings page says so.
- Drawings: SVG by hand, or local models (Qwen-Image, FLUX.2 klein; both Apache-2.0 and on this computer) traced to one-colour SVG.

### Sign in with Google
- Optional. Progress is stored in the learner's own Google account storage; the project keeps no data and runs no server. First a draft button in Settings, "coming soon", and steps for the owner in `plan/`.

## Order of work

(a) controls, hint timing, ink wiping, Chinese and Hebrew strokes, pace and variety; (b) card themes, Roman letters and cursive; (c) flow and rewards; (d) Scribbles; (e) sign-in.

Research, then one design pass (Fable) with mockups, which the owner approves before building. Each stage is tried on the iPad before it goes to `main`, which deploys.

## Known defect: six letters forever

`SessionPlanner._extraCandidates` offers the 6 letters per script with the lowest retrievability. An early review does not change retrievability, so the same 6 stay lowest. Simulated on 2026-12-31 in letters mode, one script, all 32 Arabic letters acquired, nothing due: 80 cards held 6 different letters.

## Measured

- Every Chinese character taught today has strokes; so does every Chinese word. 38 Japanese words lack only the small kana ゃゅょャュョ. (An earlier count here, 89 of 167 missing, included radicals and examples that are never asked.) See `docs/research/cjk-hebrew-strokes/README.md`.
- `_loadDemo` (`lib/app/practice_controller.dart`) passes no text for a word unless its script is `demoOnly`, so Chinese and kana words never show strokes.
- First 13 Chinese cards: 一 二 三 十 人 大 口 日 月 木 水 火 山.
