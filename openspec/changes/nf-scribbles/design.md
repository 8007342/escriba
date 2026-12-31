# Design: Scribbles

R = `docs/research/scribbles/README.md` (catalogue of 22 detailed and 34 simple scenes, the layout proof, tracing, riffle and sound). The owner's changes of 2026-12-31 are in: open to everybody, no skip, hints by a setting, composition from separate parts, an artist's library. Mockup: `docs/ux/nf/scribble-page.svg`.

## D1. The sticker and the way in

- **Sticker.** A torn strip of masking tape with "scribbles" in black sharpie: uneven capitals and small letters, the e mirrored, the last s falling off the line, a star scratched after it. Lime highlighter behind, torn white edges, turned −7°. It lies at the top left of the notebook's first page, over the page corner, 6 px in from the paper's edge. While the cover opens it slides in from above, with the tabs. It is there from the first day for every profile that learns a language with scribbles (D9).

| Screen | Sticker (w×h) | Tap area |
|---|---|---|
| iPad landscape | 156×62 | 156×62 |
| iPad portrait | 132×54 | 132×54 |
| phone | 104×44 | 104×48 |

- Titles of the run's pages keep clear of it: they start right of the sticker, and the note in the margin (the assistance level) goes one rule down (`StickerRoom`).
- It is shown on the Practice section only (all leaves). On a scribble it reads the same and a tap gives another scribble.
- **Tap:** `unlockFromGesture()`, the riffle sound starts, `PageRiffle` runs, the app lands on a scribble. When no language being learned has scribbles the sticker is not shown (D9), so a tap always leads to a scribble. If the language files have not arrived yet (first minutes offline), the tap riffles onto one pencil line, "the scribbles are still arriving", and the next tap tries again.
- **Leaving:** the tags (start, so far, now, calligraphy), the mode stickers and the section tabs all work on a scribble, as on any page. There is no skip, no "next" and no close button.

## D2. The riffle

`lib/notebook/page_riffle.dart`, a sibling of `PageFlip` with the same rectangles (R §5).

| | Landscape | Portrait and phone |
|---|---|---|
| leaves | 12 | 10 |
| whole length | 1100 ms | 1000 ms |
| each leaf | 260 ms, `Curves.easeInOut`, starts staggered so that the share of leaves lifted follows `Curves.easeInOutCubic`: slow, a flurry in the middle, slow (`RiffleTiming`, shared by picture and sound) | the same |
| what a leaf is | the rastered image of blank ruled paper (one image, reused), its back the same; the last leaf is the scribble, rastered | the same |
| shadow | one gradient under the moving leaves, at most 18% | the same |

One `AnimationController`, `forward()` once; on `completed` the riffle is removed and its images disposed. A tap during it is ignored. The same riffle with 3 leaves and 450 ms turns to the next scribble (D7).

**Sound** (`lib/audio/riffle_sound.dart`): synthesised once into an `AudioBuffer` at first use: one burst of band-passed noise per leaf (55 to 75 ms, centre rising from 1.5–2.4 kHz to 3.8 kHz, fast attack, steep decay), on the leaves' own timing, peak −14 dBFS. No sound file. Played on the app's one `AudioContext`. If the context's state is anything but `running` after `resume()` (Safari's `interrupted` too), the riffle is silent; nothing waits for sound. It obeys the app's mute. An automatic next scribble (D7) plays it only if the context is still running.

**Reduced motion:** no riffle and no sound; the pages cross-fade in 150 ms.

## D3. What a scribble is made of

Five things, chosen separately, so one sentence has many looks:

| Part | From | Chosen by |
|---|---|---|
| sentence | `assets/scribbles/<lang>.json`, built from the writers' files (D9) | the shuffle (D8) |
| template | `assets/scribbles/templates.json` | fit to the sentence (D4) |
| drawings | `assets/scribbles/art.bin` + `art.json` | the template's drawing places and the sentence's `draw` tags |
| inks | the notebook palette | the template's ink roles, a set per page |
| adornments | small drawings and marks from the same library | the page's free places |

**Sentence.** The record of `plan/scribbles-content.md`, unchanged: `id`, `text` (with one `{}`), `answer`, `blank` (`letter` or `word`), `item`, `kind`, `topics`, `level`, `mood`, `title`, `reading`, `gloss`, `words`, `related`, `draw` (`tags`, `avoid`), `check`, `beta`. This design adds no field. (One wish is in D10: a `{}` in `reading`.)

**Template:** a stack of `rows` from the top of the page down, and not boxes at fixed places: the sentences run from 6 to 150 characters in six scripts, and a fixed box fits few of them. A row is a `title`, the `body`, `art` (1 or 2 drawings), `land` (a landscape), a `side` (title beside a drawing) or a `prop` (calendar, question mark, stave, noughts and crosses, stars, clouds, divider: drawn by the app, `props.dart`, because they must be countable or line up). It has a size, a range of angles, an ink role, a pen, a side, and for text a `frame` (sticky note, index card, torn paper, receipt, squared paper, blackboard, sign, mail window, bubbles, clouds, brackets, tape, quotes) and a `mark` (underlines, ring, highlighter, rays, stars). With `kinds`, `moods`, `detail`, and on a drawing row `want` (used when the sentence's own tags find nothing). Rows are measured with the real text and scaled down together until they fit; spare paper goes between them by the seed, and into larger drawings. Rows never overlap, so text and drawings cannot. Adornments look for free paper themselves. 22 detailed and at least 30 simple templates, by R §1; every kind has at least 3 templates.

**Art** (the artist's `docs/research/scribbles/library/art.json`; this change's names win where both exist):

```json
{"id": "sun-shades", "file": "sun-shades.svg", "box": [700, 640], "role": "adornment",
 "tags": ["weather", "sun", "sunglasses", "funny"], "mood": ["funny", "calm"],
 "weight": 0.11, "anchor": "corner", "minSize": 0.08, "maxSize": 0.22,
 "colour": "ink", "mirror": true,
 "licence": "GPL-3.0-only", "source": "FLUX.2 klein 4B (Apache-2.0), seed 4, traced"}
```

- `tags` are topic ids and names from `concepts.json`, the same words the sentences use in `draw.tags` and `draw.avoid`. They name everything the drawing shows.
- `role` is `main` (fills a template's drawing place), `adornment` (stars, cars, stick figures, a small landscape) or `mark` (arrows, underlines, exclamation marks, rings). `weight` is the share of its box covered by ink. `anchor` is `corner`, `edge` or `any`.
- `colour` is `ink` (one colour, drawn in any ink of the page) or `full` (its own colours). `mirror` says it may be flipped left to right.
- **Flags** are `colour: full`, `mirror: false`: each fill keeps the colour of its SVG; they are never recoloured, never mirrored, never stretched (aspect kept), never covered, and turned at most ±5°. Any drawing with letters or numbers in it is `mirror: false` too.
- A field the artist's file lacks takes the default `role: main`, `mood` all, `anchor: any`, `minSize: 0.08`, `maxSize: 0.40`, `colour: ink`, `mirror: false`; missing `tags` is an error.

## D4. Composition

`lib/scribbles/compose.dart`: `ScribbleSpec compose(sentence, library, ScribblePage page, int seed, {face, recent, template})`, a pure function. `ScribblePage` holds the size, the margin line, the hand and what the page keeps for itself (`keepOut`: sticker, corner, a postcard's foot; `rail`: room for the controls beside the box), so it knows nothing of screens; `template` asks for the look of another page, as a postcard does. Its random numbers come from `Mulberry32(seed)`, written in the project (not `dart:math`), so a seed gives the same page in every build. `ScribbleSpec` lists the template id, each text line's rectangle, the box, each drawing with id, rectangle, angle, mirroring and ink, and the seed. `ScribblePainter` only draws a spec.

Order of choices:

1. **Template.** Eligible when: the sentence's `kind` is in its `kinds` and its `mood` in its `moods`; it has a title slot only if the sentence has a `title` (a template's title slot may stay empty only when it says `"optional": true`); every text fits at no less than 0.045 of the page width on this page (the fit function of R); the box (D5) fits; the sentence itself may go on beneath the box, under the palm: with a gap in its middle that cannot be avoided, and it has been read by then. Among the eligible, not one of the last 5 templates shown if avoidable; then by the seed. If none is eligible the plain template (`plain`: one text block and the box, no drawing place) is used; it fits every sentence by construction.
2. **Inks.** One writing ink (blue-black, black or ballpoint blue `2F4FA8`), one accent (red `C62828`, green `2E7D32` or purple `6A3FA0`), at most one highlighter. A template's ink roles map onto the set. The box's guidelines keep their own colour.
3. **Main drawings.** For each drawing place: candidates have `role: main`, carry one of the sentence's `draw.tags` (else one of its `topics`, else one of the place's `want`), suit the sentence's mood, and pass the answer rule. Pick by the seed; none found leaves the place empty.
4. **Adornments.** A budget by detail and mood: simple 0 to 2, detailed 2 to 5; a `poetic` or `serious` sentence, a haiku, poem or proverb at most 1, tagged `landscape` or `nature`, in a corner; an `email` or `sign` at most 1, of the office kind. Candidates share a topic or tag with the sentence, or are tagged `any` (stars, spirals, arrows). Each goes to the emptiest of 24 places tried, or into a page corner, at 0.07 to 0.2 of the page width (a main drawing used as a doodle at least 0.16: its lines grow faint below), turned up to ±14°, mirrored by the seed when it allows, in an ink of the set. If no place passes the rules it is left out.
5. **Marks** (underlines, rings, arrows, exclamation marks) belong to a text line as the template says; the seed picks which of the equal marks.

Rules every placement passes:

| Rule | Limit |
|---|---|
| **The answer is never drawn.** | No drawing with a tag in the sentence's `draw.avoid`. A template's fixed drawing is checked the same way and makes the template not eligible. The build step makes sure `avoid` is complete (D9) |
| the box | nothing but paper inside the box, its 10% cleared band and its reading margin |
| text | no drawing over a text line's rectangle grown by 4%. Highlighters and marks are the only things that touch text |
| drawing on drawing | an adornment may cover up to 25% of its own area with a main drawing, never with another adornment; two main drawings up to 15% of the smaller. The upper one hides what lies beneath: its outlines are filled with paper first. A flag is never covered |
| enough | all drawings together cover at most 18% of the paper that is not text or box, by `weight × area`; adornments are dropped, last first, until it holds |
| the page | everything inside the paper, 2% from its edges; nothing under the sticker, the corner (D7) or the hint notes (D10) |

A drawing of `colour: ink` is one colour: its path is filled with an ink of the set ("ink mask"); a highlighter is a flat stroke behind.

**Seed.** `seed = hash32(deck.seed, deck.epoch, deck.pos)` (D8). A test rebuilds a page from `(sentence id, page size, hand, seed)` and compares the whole `ScribbleSpec`.

## D5. The box

The blank is a real writing box, the same `PracticeSlotView` as on a card, with the hint sequence of `nf-hint-breathing` and the layers of wave 0.

- Height at least 1/5 of the page width and at least 96 px; width by the answer's length (`k = 1.10` per character as `nf-practice-page` D1) and at most 80% of the page width. Its text line is given that height.
- Turned with its line, at most 8°. The whole slot is turned (`Transform.rotate`), so the pen's points arrive in the box's own upright frame and need no turning back before grading; the model, the wipe and the marks are drawn in that frame too.
- A letter missing inside an Arabic word is asked for in its joined shape: the text judged has joiners on the sides that join, and the word grader reads it. The letter as it stands alone passes too. Either way the letter is credited.
- The sentence is written in the notebook's own handwriting (Kalam, Amiri, Klee, Noto Hebrew); only a second hand that is being practised changes it. The box always uses the hand's own model.
- The first rule of the page is kept for the verdict or the praise; the ✓ or ✗ stays inside the box, off the words beside it. The tick of the rail never turns into an arrow: it is faint once checked.
- The paper's rules are cleared around it with `RuleClearing(rect, angle:)` (`nf-practice-page` D8); inside are the script's own guidelines.
- The hand written is the one being practised (the second hand when the learner writes mostly in it and has met this letter in it); the model in the box uses that hand's font. The script's other open hand passes too, and is credited as itself.
- Controls: the rail's three icons of `nf-practice-page` D4 beside the box, on its right for a right hand and on its left for a left hand, turned upright. No other control on the page, except the share icon of `nf-share-scribble` after a woah.
- The page has no title, no instructions, no spot, no theme word, no tally.

## D6. Open to everybody; what an answer does

Nothing has to be met or unlocked. Any sentence of a language being learned can come up, at any level; the shuffle only leans toward the learner's level (D8). Whether a letter or a word is missing is fixed by the sentence (`blank`).

**A right answer** (first try or not; a scribble stays until it is right):

| The sentence's `item` is | Help used (credit of `nf-hint-breathing`) | What is recorded |
|---|---|---|
| known to the learner | any | exactly what a card of that credit would record: a recall, a hinted recall, or a copy. Its review date moves as on a card |
| never met | `blank` or `flash` | the item is created as **met**, with one recall at that credit and a first review interval as after a first recall on a card. It skips its introduction; its next card is a recall card, and the usual ladder brings the model back if that fails |
| never met | `fadeIn`, `full` or `strokes` | the item is created as **introduced**, as after its first copy card. It joins ordinary practice from there |
| `null` (the word is not taught) | any | no item. The attempt is kept in the history and its quality feeds the thermometer |

- An item that enters through a scribble takes no place in the round's or the day's new-item numbers, and is not held back by the cap of 12 met items; it counts in that cap afterwards.
- A word's letters get no credit from the word. A letter blank credits the letter only.
- Quality notes, levels and effects of `nf-ink-and-bling` apply as on a card. Scribble answers feed the thermometer and the shared backoff.

**A wrong answer** shows the usual correction and is recorded only in the attempt history, marked `meta.scribble`. It changes no item state, no review date, no gate, no strain and no heat, and creates no item. The learner may erase and write again as often as they like.

Once a wrong answer was corrected the model has been seen, so the right answer after it counts as written with the model (a copy at most).

A right answer moves the item and its review date but not the learner's estimated level (Elo), which belongs to the planner's own cards. The planner is told of the new state (`SessionPlanner.adopt`).

**An abandoned scribble** (left by any tag, tab, sticker or by closing the app) records nothing at all.

Scribble answers never feed `HandReader`'s start time and never raise the Director's strain.

## D7. When it is right

1. The verdict and praise as on a card; the grey model is wiped (`finish()`).
2. The sentence is read aloud with the answer in place (`sentenceSpoken`, by the language's voice). With no voice it is skipped.
3. The bottom outer corner of the page lifts: a curl of 56×56 px (44×44 on a phone) drawn still, with a soft shadow; it rises over 300 ms `easeOut`. Its tap area is 72×72. On the left page edge for a left hand in landscape. It is the only thing at the page's foot, and it appears only when the writing is done.
4. **NextScribble** (quick settings): `Off` waits for a tap on the corner. `Slow` (the default) turns 4.0 s after the speech ends (or after the verdict when nothing is spoken). `Fast` turns after 1.2 s. After a "woah!" the page stays at least 7 s (`ScribbleConfig.woahStays`: the share icon comes a little after the verdict and has its 6), so that `nf-share-scribble` has its time; `ScribbleController.answer` holds what that change needs (sentence, seed, template, upright strokes, frame, level) and `holdTurn()` stops the timer. One `Timer`, no ticker; the pen coming down, or a touch anywhere, cancels it, and then the corner waits for a tap. An effect of `nf-ink-and-bling` is waited for first.
5. The turn is the 3-leaf riffle of D2 onto the next scribble of the shuffle.

## D8. Topics and the shuffle

**Which sentences.** For each language being learned that has scribbles:

1. A topic picked just for Scribbles (below) → the sentences with that topic among their `topics`, and only those.
2. Else the topics ticked on the Languages page → the sentences with a ticked topic among their `topics`. If that gives fewer than 30 in this language, it is filled up to 30: first sentences whose main topic shares a sentence with a ticked topic (topics that occur together in the content), then any, nearest level first.
3. Nothing ticked, or none of the ticked topics has sentences in this language → all sentences of the language.
4. All 22 topics from before Scribbles ticked and none of the ten new → all. A learner who had ticked "all topics" before the new ones came meant all.

A topic that has run out is therefore never a dead end: the learner gets neighbours, and in the end everything.

**A topic just for Scribbles.** Quick settings, section "Scribbles", third row: `about: my topics · …`. A tap on `…` unfolds the topics as pencil words in rows (only topics that have at least 10 sentences in a language being learned), the chosen one highlighted in lime; a tap picks it and folds the list, a tap on "my topics" clears it. Stored as `scribble.topic`; the ticks on the Languages page are not touched. Someone preparing a meeting picks "Business" and gets only business sentences, in ever new looks, until they pick "my topics" again. Picking rebuilds the deck from the next showing on.

**The deck.** One per profile.

```
scribble.deck = {"seed": u32, "epoch": 0, "pos": 0, "key": "<hash of languages, ticks, picked topic>",
                 "recentTemplates": ["recipe", …5], "shownAt": ms, "last": "<id>", "notFirst": "<id>",
                 "from": {"es": "<done bits when the epoch began>"}, "levels": {"es": 2}}
scribble.done = {"es": "<bitset, base64>", …}       one bit per sentence, by its number in the pack
```

- **Order.** With `Mulberry32(seed + epoch)`: the sentences not yet answered right come before those answered. Within each part a weighted shuffle: the learner's level in a language is 1 with fewer than 10 acquired items, 2 under 40, 3 under 120, 4 under 300, else 5; a sentence at or under that level has weight 4, one level above 2, higher 1. So harder ones do come, less often. Then a pass that mixes by metadata: where it can be avoided, neighbours do not share language and main topic, nor `kind`, and at most two in a row have the same `blank`.
- **The order holds within an epoch.** What was answered and the levels are taken when the epoch begins (`from`, `levels`), so an answer or a restart does not reshuffle what is left.
- **Every showing takes the next one.** Tapping the sticker, the corner, or an automatic turn: `pos += 1`, then show. So leaving and coming back always gives another one, answered or not, and a scribble left unanswered comes back only in a later epoch.
- **When the deck runs out:** `epoch += 1`, a new order; its first sentence is never the one just shown. Because the look's seed includes the epoch, a sentence returns with another template, other drawings, inks and adornments. Nothing tells the learner that a round ended.
- **When languages, ticks or the picked topic change** (`key` differs), the deck is rebuilt from the next showing on; the done bits stay.
- The smallest deck that can ship is 10 sentences (one picked topic in one language), so a repeat is at least 10 showings away.
- **Remembered:** the deck, the done bits, the last five templates. Nothing else: no list of what was skipped, no count shown anywhere.

**Opening the app again.** With `open.last.leaf = scribble` the app opens on a scribble. If the app was last seen on that scribble less than 30 minutes ago (`shownAt`: a reload, or the tablet dropped the page in the background), it is the **same** scribble, rebuilt exactly from the stored seed, with an empty box. After longer it is the next one of the deck. Leaving by a tag and tapping the sticker is always the next one.

## D9. Content, languages, the build step

**Languages.** Scribbles exist at first in English, Spanish, French, Arabic, Japanese and Hebrew. A language shows Scribbles when its pack was built with at least 40 sentences that pass the checks; the list is `assets/scribbles/index.json`, so a seventh language needs no code. English, Spanish and French are for the owner to check; the others carry `beta: true`, and Settings, "What is beta" (`settings/scribble_beta.dart`) says "scribbles in Arabic, Japanese and Hebrew were not checked by a native reader yet", naming only those the learner learns.

**No language with scribbles.** A learner whose languages have none (Russian only, say) does not see the sticker: a sticker that leads to nothing is worse than none. Settings, under "What is beta", then has the pencil line "scribbles exist so far for English, Spanish, French, Arabic, Japanese and Hebrew". Adding such a language makes the sticker appear.

**New topics on the Languages page.** The ten new topics join `assets/content/domains.json`. A topic is listed for a learner when at least one language they learn has words or scribbles for it; so a learner of Russian alone sees the 23 as today, and a learner of Russian and Spanish sees all 33. A ticked topic acts in the languages that have it; in a language without it, it is passed over, and if that leaves the language with no ticked topic that has words, that language uses all its topics (as when nothing is ticked). Under the list, when some topics are hidden or act in only some of the learner's languages, one pencil line: "chemistry, business and 8 more: so far in English, Spanish, French, Arabic, Japanese, Hebrew". "Select all" ticks the listed ones.

**The build step.** `tool/scribbles/build.lua`, run by hand after the content or the drawings change; what it writes is committed, because the web build's machine has no Lua for certain. A test runs it with `--check` and fails when the committed files are stale. It is idempotent.

| Reads | Writes |
|---|---|
| `docs/research/scribbles/content/<lang>.jsonl` | `assets/scribbles/<lang>.json`: the sentences as arrays in a fixed field order, sorted by id (a sentence's number is its place; its number is kept in `tool/scribbles/ids/<lang>.txt`, which does not ship, so done bits keep their meaning; `check` is not shipped) |
| `docs/research/scribbles/content/words-<lang>.jsonl`, `concepts.json` | the new topics and their words in `assets/content/domains.json` |
| `docs/research/scribbles/library/art.json` and SVGs | `assets/scribbles/art.bin`, `art.json` (D11) |
| | `assets/scribbles/index.json`: languages, counts per topic, version |

It **leaves a sentence or a drawing out**, naming file, line and id in its report, so that one bad line cannot stop a release (`--strict` fails instead), when:

1. `text` does not contain exactly one `{}`, or `answer` is empty, or the answer appears elsewhere in `text` or `title`;
2. `id` is not `<lang>.<topic>.<number>`, is used twice, or its topic is not the first of `topics`;
3. a topic is not in `domains.json` plus the ten new ones; `kind`, `mood`, `blank` or `level` is outside its list;
4. `gloss` lacks one of `en`, `es`, `fr` other than the sentence's own language; `words` has fewer than 2 or more than 5 entries, one lacks a meaning, or one is the answer or contains it; `related` is missing, lacks a meaning or contains the answer;
5. `item` is neither null nor an item of that language's pack; for `blank: letter` the answer is not one letter (one character for Japanese);
6. **a drawing would give the answer away:** a tag is in both `draw.tags` and `draw.avoid`; or the library has a drawing tagged with the answer's concept (found through `item` and `concepts.json`, or the answer's own word in `concepts.json`) and that tag is not in `draw.avoid`. The build adds the tag to `avoid` itself;
7. (only reported) a tag no drawing has;
8. (this one fails) a kind has fewer than 3 templates, or there is no `plain`; that every sentence fits every page is for `compose_test.dart`;
9. a character of the text or of the notes is missing from the fonts that write it (the message lists the characters to add);
10. `beta` is not true for a language other than `en`, `es`, `fr`; a `fact` has no `check`;
11. a drawing lacks tags, licence or source; an SVG holds something the packer cannot read (D11).

It **reports** without failing: the amounts of the content plan (320 per language, 10 per topic, 20 for the six big topics, the thirds by level and by blank), `reading` missing for Arabic, Hebrew or Japanese. A language under 40 valid sentences is left out of `index.json`.

No handwriting fonts are added. Sharpie is Kalam bold; ballpoint is the practised hand's font or Kalam; pencil is Caveat.

## D10. Hints: Off, Few, Lots

Quick settings, section "Scribbles" (`quick/next_scribble.dart` holds its three rows): `next scribble: off · slow · fast`, `hints: off · few · lots`, `about: my topics · …` (D8). Hints default to **few**. Stored as `scribble.next`, `scribble.hints`, `scribble.topic` in `profile.settings`.

| Level | Notes written |
|---|---|
| off | none |
| few | up to 3 of the sentence's `words` with their meaning ("viernes = Friday") |
| lots | all the `words`, the `related` sentence with its meaning, the `reading`, and the whole `gloss` |

- `gloss` and `reading` contain the answer's meaning or sound, so they are shown only at lots. (Wish for the content record: `reading` with `{}` where the blank is; then it can be shown at few. Until then it is at lots only.)
- **Language of the notes:** the first language ticked under "I understand" among `en`, `es`, `fr` that is not the sentence's own; else English; and for an English sentence read by someone who understands neither Spanish nor French, no meanings: few is empty and lots shows the related sentence alone.
- **How they look.** Pencil notes in Caveat at 0.8 of the body size, turned −1.5°, each on its own rule; the gloss inside a pencil ring; a reading in small Kalam.

| Screen | Place |
|---|---|
| iPad landscape | the facing page, from its third rule down, at most to 55% of the page height. With hints off that page is blank ruled paper |
| iPad portrait | a band at the top of the page: 2 rules for few, 5 for lots; the scribble is composed in the rest |
| phone | the same band: 2 rules for few, 6 for lots; a gloss longer than that is cut at a word with "…" |

- They are never inside the composed scribble, so they cannot cover the box or a drawing, and never below the box's top edge on the page the hand writes on, so they are not under the palm.
- They are there from the start of the scribble and do not move. They are separate from the box's timed hint: reading them costs no credit, and the box's own sequence (glimpse, fade in, model, strokes) runs as on any card.
- Notes are rastered with the page. In portrait the band takes only the rules it needs, and while there is ink in the box a new setting waits for the next scribble, so the box does not move. A gloss keeps at least two rules; longer notes before it are cut or left out.

## D11. Drawing cheaply, and the download

- **No SVG at run time.** The build step reads the artist's SVGs (paths with every command, simple shapes, groups; fills and pen strokes; transforms applied; anything else, such as text or an image, leaves the drawing out and names it), and writes `assets/scribbles/art.bin`: per drawing its box and one or more layers, each a colour (0 means "the page's ink") and its path commands as steps of 1 to 3 bytes on a grid of 1400 (half a pixel at 700 px). A drawing of `colour: ink` has one layer; a flag has its fills in the file's order, up to 40. `art.json` is copied without `file`. The app has no XML parser and no SVG package.
- **Run time.** `ArtLibrary` reads the bytes once when Scribbles is first opened; a drawing's `Path`s are built on first use and the 24 last used are kept. A composed page (paper notes, text, drawings; not the box) is painted once into a picture and kept as an image through `RasterizedPaint`; it is repainted only when the page size or the scribble changes. An idle scribble draws no frames (`expectIdle`).
- **Budget.** A composed page is built in at most 50 ms on the test machine for the largest template. A test fails when `assets/scribbles/` is over 3.0 MB on disk or 1.4 MB compressed. The estimate: about 100 drawings as packed numbers 0.7 MB (R measured 60 outline drawings as SVG at 0.6 MB, 0.3 MB compressed); six languages × 320 sentences × about 0.9 KB with glosses, words and related, 1.7 MB, about 0.5 MB compressed.
- **Offline.** The art and the index are in `precache.json`, fetched in the "rest" pass after the first screen. A language's sentence file is fetched in that pass only for languages the learner learns (the pass already knows the profile's tracks; `tool/pwa/precache.sh` lists `assets/scribbles/<lang>.json` under a `lang` key), and when a language is added. The service worker cannot read the profile: it leaves the files under `lang` alone until the app has asked for one, keeps it then, and renews it with every release. So the app asks for the files of all languages learned once it is up (`ScribbleLibrary.loadSentences`). So the offline download grows by about 0.5 MB for the art plus about 0.1 MB per language learned; the first screen's download does not grow. A language whose file has not arrived yet is left out of the deck until it has.
- Licences: each drawing's licence and source are listed on the attributions page from `art.json`.

## D12. Layout of the page

| | iPad landscape | iPad portrait | phone |
|---|---|---|---|
| scribble | the whole right page inside the margin and 2% edges | the page under the hints band | the same |
| hints | facing page | top band | top band |
| sticker | top left of the left page | top left of the page | top left |
| corner | bottom right of the right page | bottom right | bottom right |
| template aspect | each template states an aspect range; the composer scales the layout box to the page and re-fits text | the same | simple templates only when the detailed one's text would fall under 0.045 of the width |

The red margin line and the paper's rules stay; text lines are turned against them, as in a real notebook.

## D13. States and transitions

| State | Entered | Seen | Leaves |
|---|---|---|---|
| riffle in | sticker tap | D2 | lands → `writing` |
| `writing` | landed | the page; the box runs the hint sequence | right answer → `right`; any tag → gone, nothing recorded |
| `wrong` | a check that fails | correction as on a card | eraser or new ink → `writing` |
| `right` | a check that passes | verdict, wipe, speech, corner lifts (300 ms) | corner tap or timer → riffle (450 ms) → `writing` |

## D14. Data

| What | Where |
|---|---|
| sentences, templates, art | `assets/scribbles/` |
| deck, done bits | `profile.settings['scribble.deck']`, `['scribble.done']` |
| settings | `scribble.next` (`off`, `slow`, `fast`), `scribble.hints` (`off`, `few`, `lots`), `scribble.topic` (a topic id, or absent) |
| last open | `open.last = {"leaf": "scribble"}` (`nf-opening`), with `deck.shownAt` |
| attempts | attempt `meta.scribble = {"id", "seed", "template"}` beside `meta.help` |
| numbers | `ScribbleConfig` |

## D15. Files

**Owned:** `lib/scribbles/` (`sticker.dart`, `model.dart`, `library.dart`, `compose.dart`, `mulberry.dart`, `deck.dart`, `painter.dart`, `hints.dart`, `scribble_controller.dart`), `lib/notebook/pages/scribble_page.dart`, `lib/notebook/page_riffle.dart`, `lib/audio/riffle_sound.dart`, `lib/notebook/pages/quick/next_scribble.dart`, `lib/notebook/pages/settings/scribble_beta.dart`, `assets/scribbles/`, `tool/scribbles/`, `test/scribbles/`.

**Touched at a seam:** `lib/app/practice_controller.dart` (one getter, `scribbles`, in place of the stub `commitScribble`: the page has its own `ScribbleController`, with what an answer does in `scribble_progress.dart`); `lib/app/view_models.dart` and `card/*_layer.dart` (`WritingBoxView`: what a box's layers read, on a card and on a scribble); `card/rail.dart` (`goesOn`); `notebook.dart` (tells the controller what lies open, gives the old pages as pictures); `pages/common.dart` (`StickerRoom`); `lib/notebook/pages/languages_page.dart` and its view model (which topics are listed, the pencil line of D9); `tool/pwa/precache.sh` (the `lang` key of D11); `assets/content/domains.json` (the ten topics and their words, written by the build step); font subsets (characters named by the build step); `pubspec.yaml` under its comment line; the attributions list.

## D16. Replaces

| Change, capability | Requirement | What happens |
|---|---|---|
| `practice-modes`, practice-modes | "Stickers on the Practice page" | Stands; the scribbles sticker joins the top edge, at the left |
| `fluid-learning-tts-and-ml`, language-bridge-and-enrichment | "Notebook cloze sentences, illustrated scenes, and margin-circle reading" | Scribbles is its first shipped form: the cloze sentence and the drawn scene. Margin-circle reading stays unbuilt |
| `design-learning-runtime`, practice-session | "Session structure", "New-item introduction" | A scribble is outside a round. An item first written right in a scribble enters by D6 and not by an introduction |
| `nf-pace-and-hands`, intake-pace | "A met item frees its place", "Intake numbers for adults" | Items entering by a scribble are outside those numbers |
| `practice-modes`, practice-director | "No pressure devices" | Stands: no count of scribbles, no skip count, no timer shown; NextScribble's wait is not shown as a countdown |
| `design-learning-runtime`, notebook-ui | "No continuous animation while idle" | Stands; D11 |

## D17. Reduced motion

No riffle (150 ms cross-fade), no sound, the corner appears lifted at once, NextScribble still waits its time.

## D18. Tests (`test/scribbles/`)

1. `compose_test.dart`: the same `(sentence, size, hand, seed)` gives an identical `ScribbleSpec`, on three sizes; another seed gives another template or other drawings for at least 90% of sentences.
2. For every sentence on 4 pages, the hands in turn (1 seed; `--dart-define=SCRIBBLE_SEEDS=20` for more): no drawing depicts the answer; nothing lies in the box, its band or its margin; no drawing covers text; overlap and coverage limits hold; the box is at least 1/5 of the width high and turned at most 8°; everything is inside the paper.
3. `deck_test.dart`: a showing never repeats the one before; all sentences are shown once before any repeats; unanswered ones come first in a new epoch; the first of a new epoch is not the last of the old; leaving and coming back advances; a restart within 30 minutes rebuilds the same spec and after it the next.
4. Progress: a never-met word written right at `blank` is created as met with a recall and no introduction; at `full` it is created as introduced; a wrong answer changes no item state, review date, gate, strain or heat; leaving records nothing; new-item numbers of the round are unchanged.
5. Topics: one ticked topic with 12 sentences is filled to 30 with neighbours; a picked topic gives only its sentences and leaves the ticks alone; a ticked topic without sentences in a language falls back to all; level weights put more sentences at the learner's level in the first third of a deck; a sentence with `item: null` records no item. A learner of Russian alone sees no sticker, 23 topics and the pencil line; with Spanish added, the sticker and 33 topics.
6. Hints: off shows none; few shows at most 3 glosses; lots adds the related sentence and translation; the language follows "I understand" with English as fallback; gloss and reading only at lots; no note intersects the box or lies below it; on landscape the notes are on the facing page.
7. No skip: the scribble page has no tappable widget besides the rail's three icons, the sticker, the tags and tabs, (after a right answer) the corner, and (after a woah) the share icon.
8. NextScribble: off never turns; slow 4.0 s after speech; fast 1.2 s; pen down cancels; no ticker runs while waiting.
9. Riffle: one controller, removed on completion; `expectIdle` 100 ms after; silent when the audio context is not running; reduced motion cross-fades.
10. A turned box: ink written along a line turned 8° is graded like the same ink upright.
11. `pack_test`: the packed art draws within 1 px of the SVG's own path at 700 px; an SVG with an unsupported element fails the tool by name. Size budget of D11. A page composes within 50 ms.
12. `build.lua` passes on the shipped content, twice with identical output; each of its eleven failures has a fixture that trips it (among them: two blanks, an unknown topic, a missing gloss). A flag is drawn with its own colours on every seed, never mirrored, never turned more than 5°.
13. Settings names only the beta languages the learner learns.
