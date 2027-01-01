# Scribbles: how they can be made

Research for the designer, 2026-12-31. The brief is "Scribbles" in `plan/notebook-flow.md`. Nothing here is app code.

**It works.** Eight pages in six languages were laid out from the data files in `sample/`, using the notebook's own fonts and the test drawings: [sample/pages.png](sample/pages.png). The same template mirrors for Arabic and Hebrew without extra data.

| Part | Where |
|---|---|
| Templates and drawings list | `sample/templates.json` |
| Sentences, 6 per language | `sample/{en,es,fr,ar,ja,he}.json` |
| Drawings | `drawings/*.svg` |
| Model output, comparison, workflow | `art/` |
| Small drawings, stick figures, scenes | [doodles.md](doodles.md), `accents/`, `sheets/` |

## 1. Template catalogue

**Reach.** *Any* = the scene works in every language, and only its sentence is written per language. *Own* = the joke, rhyme or sound exists in one language, so each language needs its own text; the scene is still shared.
**Answer.** W = word, L = letter. Any W template can also ask for a letter of the word, which is how beginners get in (section 3).
**Ink** names are the notebook palette's: ink (blue-black), red, blue, green, pencil, plus highlighters.

### Highly detailed (22)

| # | Category | Scene | Drawn | Ink | Blank | Answer | Reach |
|---|---|---|---|---|---|---|---|
| D1 | reminders | Exam date, shouted | Calendar with a ringed day, three underlines | red sharpie title, ink, yellow highlighter | middle of the note, −3° | W | Any |
| D2 | reminders | Return the book to a friend | Stack of books, arrow to a name | ink, red arrow | after "the physics ...", −5° | W | Any |
| D3 | reminders | Sticky note stuck over older notes | Sticky with a curled corner, crossed-out lines under it | ink on yellow, pencil below | on the sticky, +4° | W | Any |
| D4 | recipes | Chocolate cookies | Steaming plate, ingredient list, grease spots | blue title, ink | in the last step, +2° | W | Any |
| D5 | recipes | Tea or coffee | Glass, leaves, sugar cubes | green title, ink | "a spoon of ..." | W | Any |
| D6 | recipes | Soup with numbered steps | Pot, vegetables, arrows between steps | ink, red numbers | step 3 | W | Any |
| D7 | dates | Month page | Full calendar, stickers, countdown crosses | blue grid, red crosses, lime | under the grid, −3° | W | Any |
| D8 | dates | School timetable | 5-column table, tiny doodle per lesson | ink, two highlighters | one cell, 0° | W | Any |
| D9 | dates | Birthday plan | Cake, balloons, guest list | pink highlighter, blue | "bring the ..." | W | Any |
| D10 | doodles | Cat asleep on the homework | Cat on books | ink drawing, blue text | first line, −4° | W | Any |
| D11 | doodles | Dog ate the homework | Puppy with a chewed sheet | ink, red stamp "0/10" | in the excuse | W | Any |
| D12 | doodles | Car of the future | Car with labelled parts | blue drawing, pencil labels | one label, any angle to 10° | W | Any |
| D13 | doodles | Solar system | Planets, orbits, rocket | purple, orange | one planet's label | W | Any |
| D14 | science | Volcano or plant diagram | Cross-section with leader lines | green, red | one label | W | Any |
| D15 | maps | Way to my house | Streets, trees, X | ink, red route | a landmark | W | Any |
| D16 | maps | Treasure map | Island, palm, compass | ink, red X | "10 steps to the ..." | W | Any |
| D17 | comics | Two-panel joke | Stick figures, speech bubbles | ink, red punchline | first bubble | W | Own |
| D18 | comics | Original meme-style page | One big silly face, text above and below | sharpie | lower line | W | Own |
| D19 | riddles | Riddle with an upside-down answer | Large "?" and clues around it | purple sharpie, red | the answer line, +5° | W | Any for riddles about things; Own for wordplay |
| D20 | games | Noughts and crosses, hangman | Grid, gallows with a smiley instead of a hanged man | pencil | the missing letter | L | Any |
| D21 | lists | Packing for a trip | Suitcase, ticked boxes | ink, green ticks | an unticked line | W | Any |
| D22 | music | Practice sheet | Stave, notes, guitar | ink, blue | "play the ..." | W | Any |

### Simpler (34)

| Category | Templates (answer, reach) |
|---|---|
| Reminders | S1 "Do not forget!!" on one line (W, Any) · S2 phone message (W, Any) · S3 weather and umbrella (W, Any) · S4 feed the pet (W, Any) · S5 note on the hand outline (W, Any) · S6 homework for tomorrow (W, Any) |
| Lists | S7 shopping (W, Any) · S8 to-do with crossed-out items (W, Any) · S9 top three of something (W, Any) · S10 opposites, hot / cold (W, Any) · S11 colours with ink swatches (W, Any) |
| Dates | S12 seven days = a week (W, Any) · S13 countdown (W, Any) · S14 season doodle (W, Any) |
| Recipes | S15 sandwich in three lines (W, Any) · S16 lemonade (W, Any) |
| Riddles | S17 "What am I?" (W, Any) · S18 sum in pictures (W, Any) · S19 odd one out (W, Any) |
| Tongue twisters | S20 one big slanted line (L, Own) · S21 spiral text, blank kept straight (L, Own) |
| Jokes, puns | S22 question and punchline (W, Own) · S23 pun under an animal (W, Own) · S24 knock-knock, English only (W, Own) |
| Sentences | S25 proverb (W, Own) · S26 quotation in a frame (W, Own) · S27 note passed in class (W, Any) · S28 thank-you note (W, Any) |
| Doodles | S29 animal and its sound (W, Own: sounds differ) · S30 fruit with faces (W, Any) · S31 star or moon at night (W, Any) · S32 bubble letters, one missing (L, Any) · S33 name-the-parts face (W, Any) · S34 margin monsters counting (W, Any) |

Riddles about things usually carry over. Puns, tongue twisters, proverbs and animal sounds never do.

## 2. Data format

**Two kinds of file.** A template holds the look and no words. A language file holds sentences and no look. One template serves many sentences in many languages.

```json
{"id": "pet", "category": "doodles", "detail": "high", "aspect": [0.6, 0.85],
 "layers": [
  {"type": "drawing", "art": "main", "default": "cat-books", "box": [0.12,0.08,0.76,0.38], "angle": -2, "ink": "ink"},
  {"type": "text", "slot": "body", "box": [0.10,0.55,0.80,0.34], "size": 0.075, "angle": -4,
   "ink": "blue", "pen": "ballpoint", "blank": true},
  {"type": "highlight", "on": "body", "ink": "yellow"}]}
```
```json
{"id": "fr.pet.chat", "template": "pet",
 "slots": {"body": "Mon {} ronronne et dort encore sur mes livres !"},
 "blank": {"slot": "body", "kind": "word", "answer": "chat", "item": "word.latn-fr.chat"},
 "gloss": "My cat is purring ...", "why": "Purring.", "source": "original"}
```

| Field | Rule |
|---|---|
| `box` | x, y, width, height as fractions of the page |
| `size` | Fraction of page width. Text that does not fit shrinks; a hard minimum makes the sentence unusable at that size rather than unreadable |
| `angle` | Degrees, negative = rising to the right |
| `pen` | `ballpoint`, `sharpie`, `pencil`. It picks weight and, for Latin, Caveat instead of Kalam |
| `ink` | A palette name, never a hex value |
| `highlight`, `mark` | Follow the measured text of the slot named in `on` |
| `aspect` | Page shapes (width / height) the layout is good for. A shape outside it needs an `alt` layout or another template |
| `art` in a sentence | Swaps the drawing, so one template makes many scenes |
| `{}` | Where the answer goes. Exactly one per sentence, inside a word for a letter |
| `blank.item` | The learning item: `word.<track>.<text>` as `wordEntriesFor` builds it, or a letter id (`latn-en.s`, `arab.reh`, `hira.ma`). Progress is recorded there |
| `review` (file, or one sentence) | `owner-check`, `beta` or `checked`. `beta` shows the small red mark |
| `say` (optional) | What to read aloud when the written text would be misread (vowelled Arabic, pointed Hebrew) |

**Right to left.** For `direction: rtl`: x becomes 1 − x − width, the angle changes sign, lines start at the right. Drawings move but are not flipped, unless a drawing says `mirror: true`.

**Layout.** Put the blank in the sentence as a placeholder in one `TextPainter`, so word order, wrapping and right-to-left come out by themselves. The drawing box is then read back from the painter. The proof laid out word by word instead, which is why "!!" and "." sit on the wrong side in its Arabic and Hebrew.

**The blank must be a real writing box.** In the proof it is about 1.5 × the text size, too small for a hand. Plan at least a fifth of the page width in height, and give its line that height. Keep it within about 8° and turn the ink back upright before grading, or slant is graded as an error.

**Letters inside joined words.** An Arabic word with a gap must keep its joined shapes: add a zero-width joiner on each side of the gap that joins. The proof does this (`حري‍▢`).

**Choosing.** Index sentences by `blank.item` once. A sentence is eligible when its language is active and its item's state exists and is past `newItem`. Among those, prefer due items, avoid the last 10 sentences and the last 5 templates. Nothing eligible for words: use letters. The sticker stays hidden until at least about 8 sentences are eligible, or the "random" scribble repeats.

**Checks a builder should refuse on** (a throwaway checker ran these on the sample; it found no wrong items or slots, three drawings still to make, `bicycle`, `fish` and `tea-glass`, and the missing punctuation in section 3): exactly one `{}`; the slot exists; the item exists in the packs; every character is in the font; every drawing exists; a word answer is not written elsewhere on the page.

**Cost of adding.** A sentence is one line. A template is 3 to 6 layers. Neither needs code.

## 3. Sample sentences

36 sentences, six each in English, Spanish, French, Arabic, Japanese and Hebrew. All answers were checked against the packs with the rules of `wordEntriesFor`. 23 are original, the rest are traditional or reworded from tradition; "traditional" is from general knowledge and was not traced to a source.

| Language | Mark | Answers |
|---|---|---|
| English | for the owner to check | book, oven, piano, s, bicycle, cat |
| Spanish | for the owner to check | leche, huevo, nube, t, pez, semana |
| French | for the owner to check | stylo, four, lune, c, citron, chat |
| Arabic | **beta**, no native reader | قلم سكر بيضة ر قطة أسبوع |
| Japanese | **beta**, no native reader | ほん たまご パンダ ま ねこ あめ |
| Hebrew | **beta**, no native reader | עט תנור ענן ח חתול גשם |

`why` in each entry says what makes the answer the only sensible one. That is a judgement, not a proof. In `ja.joke.neko` the pun itself contains the answer (ねころんだ), on purpose.

### What the present vocabulary allows

Words the app can ask for, counted by replaying `wordEntriesFor` on the packs, and how many can be written with only the first N letters in teaching order:

| | Words | 5 letters | 10 | 15 | 20 | 26 |
|---|---|---|---|---|---|---|
| English | 237 | 1 | 3 | 39 | 163 | 237 |
| Spanish | 222 | 0 | 2 | 37 | 128 | 184 |
| French | 233 | 0 | 1 | 24 | 106 | 184 |
| Arabic | 268 | 4 | 19 | 43 | 85 | 133 |
| Japanese | 322 | 3 | 8 | 19 | 37 | 52 |
| Hebrew | 267 | 3 | 10 | 44 | 128 | 206 |

- **The limit is what the learner has met, not the packs.** After ten letters a learner has 1 to 19 possible words. Letter blanks are needed from the start.
- **Nearly all words are singular nouns.** English has about 18 verbs, 13 adjectives and colours, and 10 numbers. Verbs come in one form (Spanish, French and Hebrew infinitives; Arabic past, "he"). There are no plurals, days, months, prepositions or adverbs.
- **In the owner's three examples,** the taught English words are "book" and "recipe". Exam, maths, June, physics and cookie are not. ("Chocolate" is in the topic list, but over the 7-letter limit in English, Spanish and French.)
- **Arabic and Hebrew** attach "the", "and" and "in" to the word, so the blank has to sit where the bare form is right.
- **If the whole sentence must be made of met words,** almost no sentence can be shown. The samples assume only the answer must be met.
- **Fonts.** The bundled Amiri lacks `،` and `؟`, and Klee One lacks full-width `？` and `！`. Scribble text must go into the font subsets. Amiri is a book face: a messy Arabic page needs a handwriting font under the OFL, still to be chosen. Hebrew handwriting is cursive (Gveret Levin); a learner on the block hand needs the block font.

## 4. Art

Twelve drawings were made, six per model, 1024 × 1024, 4 steps, one attempt each. No model was downloaded; the one offered was declined. Raw output: [art/raw-models.png](art/raw-models.png), top row FLUX.1, bottom row FLUX.2.

| Model | Licence | How | Time each | Result |
|---|---|---|---|---|
| FLUX.1-schnell Q4 | Apache-2.0 | `image.generate`, tier I2 | about 7.5 s warm | Marker, not ballpoint. 5 of 6 came with clutter: pens, a spiral, ruled paper, colour, false lettering |
| **FLUX.2 klein 4B** | Apache-2.0 | `studio.run_workflow` with `art/klein-workflow.json` | 5 to 8 s | Real ballpoint line and hatching. 6 of 6 clean backgrounds |

Qwen-Image is on disk and was not tried: klein already gave the look.

### Prompts and seeds

Shared ending **E**: "drawn with one thin blue ballpoint pen by a bored student. ... Isolated on pure white, nothing else, no letters".

| Seed | Model | Prompt | Kept as |
|---|---|---|---|
| 1 | klein | A fat cat sleeping on a pile of books, E, with "Wobbly lines, a few hatching strokes." | `cat-books.svg` |
| 2 | klein | A happy floppy-eared puppy holding a homework sheet in its mouth, E, same | `puppy-homework.svg` |
| 3 | both | A tiny funny car, side view, E, with "Wobbly lines that overshoot at the corners, scribbled hatching on the wheels." | klein: `car.svg` |
| 4 | both | A plate of three chocolate chip cookies with steam lines, E, with "Wobbly lines, a few hatching strokes." | klein: `cookies.svg` |
| 5 | both | A blank wall calendar page with an empty grid and two binder rings, one day circled, drawn with one thin blue ballpoint pen by a bored student. Wobbly freehand lines. Isolated on pure white, no letters, no numbers | klein: `calendar.svg` |
| 6 | both | A banana, a lemon and an apple with small silly faces, E, with "Wobbly lines, a little hatching." | klein: `fruit-line.svg` |
| 1 | schnell | ballpoint pen doodle of a sitting cat in the margin of a school notebook, loose blue ink lines, simple outline, a little hatching, plain white background, no text | `cat-sitting-line.svg` |
| 2 | schnell | ballpoint pen doodle of a floppy-eared puppy sitting, drawn by a teenager in a notebook margin, single dark ink, loose uneven outline, no shading, plain white background, no text | not kept |

Lesson: do not write "notebook" or "margin" in the prompt; the model draws one.

### Tracing and comparison

Two traces were tried. **Outline**: threshold at 74%, trim, 700 px, potrace, whole-number coordinates. **Centre line**: thin the ink to one pixel, follow it as pen strokes, draw with a set width.

[art/compare.png](art/compare.png) shows hand-written, centre-line and outline versions in three inks.

| Drawing | Way | Bytes | Gzipped |
|---|---|---|---|
| `cat-books` | outline | 14,526 | 6,611 |
| `puppy-homework` | outline | 20,158 | 9,074 |
| `car` | outline | 9,056 | 4,212 |
| `cookies` | outline | 10,437 | 4,910 |
| `calendar` | outline | 3,953 | 2,036 |
| `fruit-line` | centre line | 4,191 | 2,175 |
| `cat-sitting-line` | centre line | 2,472 | 1,346 |
| `hand-cat` | by hand | 732 | 440 |
| `hand-calendar` | by hand | 604 | 377 |
| `hand-cookies` | by hand | 749 | 453 |

- **Look.** The outline traces look like pen on paper. The hand-written ones are neat and friendly but read as icons.
- **Recolouring.** All use `currentColor` and take any ink. Heavily hatched drawings stay clear in red and pencil grey.
- **Centre line** suits sparse drawings. It is about half the size, its pen width can be set, and it could be drawn stroke by stroke. It loses solid blacks: eyes and chocolate chips become rings.
- **Every generated drawing needs a look.** The puppy has two tails and holds the sheet in its paws, not its mouth; the calendar's columns are uneven and not seven; the fruit came coloured and unhappy.
- Sixty outline drawings at this size are roughly 0.6 MB, 0.3 MB gzipped.

### Recommendation

| Drawing | Way |
|---|---|
| Animals, people, food, vehicles, places: the main picture of a detailed template | klein, outline trace, checked by eye |
| Small margin doodles, fruit, single objects | klein, centre line |
| Calendars, tables, grids, maps, staves, arrows, stars, frames, bubbles: anything that must be counted or line up with text | by hand, or drawn in code with `Hand` in `lib/notebook_ui/sketch.dart` |
| Any lettering in a picture, the sticker's mirrored "e" included | by hand; the models write false letters |

The app has no SVG package. A build step should turn each path into plain numbers for a `Path`; that avoids a new dependency. Whether model output carries copyright is unsettled; the drawings are offered under the project's GPL-3.0.

## 5. Page riffle

Not built or timed on the iPad. This is a design from reading `page_flip.dart`, `notebook.dart` and `raster_paint.dart`.

### Drawing

`PageFlip` turns one leaf made of live widgets in 700 ms. Ten live pages would be too heavy: on the web every frame replays each layer's picture, as `raster_paint.dart` records.

1. Add a sibling, `PageRiffle`, with the same rectangles and one `Animation`.
2. **Real widgets only at the ends:** the page being left (first leaf) and the scribble (already lying underneath).
3. **The leaves between are one painter.** Before starting, raster two or three paper backs once with `toImageSync`, one or two with faint scribble marks. Draw 10 to 14 leaves from them, back to front, each with the existing perspective matrix and a dark overlay for shading.
4. Leaf *i* turns during its own part of the animation: start `0.8 · i / N`, length 0.2, with starts eased slow, fast, slow. Three or four leaves are in the air at once. Skip any leaf that lies flat.
5. Total 1.0 to 1.2 s. Give each leaf a slightly different angle and a 1 to 2 px edge offset, seeded, so it does not look mechanical.
6. Portrait uses the single-page rotation and fades each leaf past the spiral, as `_single` does.

**Idle rule.** Use one `AnimationController` run with `forward()`, never `repeat()`. On `completed`, remove the riffle and dispose the images, as `_flip` does with `_from = null`. A new tap during the riffle stops it first. The lifted corner that invites the next scribble is a short one-off animation that ends still; Slow and Fast use a `Timer`, not a ticker. Extend `test/perf/idle_frames_test.dart`: settled after a riffle, no frame scheduled, no repaint.

**Reduce motion.** Go straight to the page, as `goTo` does. Keep the sound off too.

### Sound

**Synthesised (recommended).** A prototype was made: one burst of band-passed noise per leaf (14 leaves, 55 to 75 ms, centre rising from about 1.5–2.4 kHz to 3.8 kHz, quick attack, steep decay), started on the same easing as the leaves, over quiet noise, then one lower burst as the last page lands. It is 1.15 s, 51 KB as 22 kHz mono, or nothing to download if made in Dart at first use. It has no licence question and follows the picture exactly. A glitch check found only the silence at its end. **Nobody has listened to it**; the owner's ear decides.

**Recorded.** [Flipping through a book.wav by The_Runner_01](https://freesound.org/people/The_Runner_01/sounds/554835/) is CC0 on its page: 73.7 s, 48 kHz stereo, slow then fast. Cut about 1 s from the fast part. [Turning Pages by El_Wilk](https://freesound.org/people/El_Wilk/sounds/220828/) was reported as CC0 by a search and not opened. Freesound mixes licences, so check each page.

### iPad Safari

- Audio starts only inside a tap. The app already handles this: `unlockFromGesture()` in `lib/audio/speech_web.dart` makes and resumes one `AudioContext`. Call it in the sticker's tap handler, then start the riffle's buffer on that context. Automatic next pages work afterwards on the same running context.
- **Likely gap:** that function resumes a context that is `suspended`. Safari also has [`interrupted`](https://developer.mozilla.org/en-US/docs/Web/API/BaseAudioContext/state), after leaving the page or locking the screen. Treat any state but `running` as needing `resume()`, and make a new context if it stays stuck.
- If the context is not running, turn the pages silently. Never wait for sound.
- The ring/silent switch may mute this sound while speech still plays. Not confirmed; try it on the iPad.

## 6. Questions for the owner

1. Must every word of a sentence be one the learner has met, or only the answer? The samples assume only the answer.
2. May exam words, days, months and food be added to the packs? Without them many of the wanted scenes cannot hold the blank.
3. Is a missing letter fine for beginners until enough words are known?
4. Is the generated pen look right, or should it be cruder and more "kool kid"? It is better drawn than a bored student's.
5. Should beta languages show scribbles by default, given that jokes and puns are the riskiest text?
6. Hebrew: handwritten cursive on the page, or the hand the learner practises?
7. In landscape, does a scribble fill both pages or one? The templates here are one page.
