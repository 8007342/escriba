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
- **Open to everybody from the first day** (changed by the owner, 2026-12-31): nothing has to be unlocked or met first, so an advanced learner can go straight to Scribbles and skip the rest, and a beginner may try real sentences. A right answer counts toward progress; a wrong or abandoned one costs nothing.
- **No skip button.** Only correct writing turns to the next scribble. A learner who finds one too hard goes back to Mix, Letters or Words; tapping Scribbles again always shows another random one, never the same, answered or not. Curiosity about the harder ones is wanted.
- **Quick settings, Scribbles section: Hints Off / Few / Lots.** Every sentence carries metadata shown by level: context words, related sentences, full translations into English or the other languages ticked under "I understand".
- **Highly composable.** The same exercise can appear in different templates, and the same exercise in the same template with different adornments: little stars, cars, a shining sun with sunglasses in the corner, dancing stick figures, a small landscape in a corner beside a deep text or a haiku. Drawings are recoloured with ink masks, resized and overlapped, as a kid would do in a notebook. Every drawing carries rich metadata so that templates can choose well.
- **Share a woah.** An excellent scribble shows a share icon for a moment before the page turns; it opens a ready picture in the learner's ink with "Grab a stylus!", the address and a funny line. Made on the device, shared only by the learner's tap. Spec: `openspec/changes/nf-share-scribble/`, built after the Scribbles page. The same change adds the GitHub icon beside the version in Settings (wave 1).
- **Topics.** Scribbles follow the topics ticked in the app, with new ones such as Chemistry, Countries (with colour flags in ballpoint) and Business, and plenty of sentences in every one; mixed by metadata in an endless roll. Topics, sentence format, rules and amounts: `plan/scribbles-content.md`.
- Everything cute, nothing scary: monsters are few, round, fluffy and friendly, and resemble no known character.
- Lots of ballpoint drawings: the owner loves the FLUX.2 klein samples and the sample templates.
- Languages: English, Spanish, French, Arabic, Japanese, Hebrew first, written fresh in each. The owner checks English, Spanish and French (native); every other language is beta, and the Settings page says so.
- Drawings: SVG by hand, or local models (Qwen-Image, FLUX.2 klein; both Apache-2.0 and on this computer) traced to one-colour SVG.

### Opening the app
- No brown page and no "loading your data" square. The first thing seen is a closed leather notebook, aged by gentle, careful use, on the desk.
- Pressed into the leather: the silhouette of an axolotl being carefully drawn by a fountain pen or another calligraphy pen.
- When the content is ready the cover opens, in one seamless movement, onto the last open exercise: Mix, Letters, Words or Scribbles.

### Paper lines
- Some scripts are aligned on a baseline, others by the space of each character, and the paper's light blue lines confuse both. The blue lines become a hint lighter everywhere, and disappear inside the writing box and about 10% around it, so that only the box's own subtle guidelines are seen there. This must be in the next release.

### Bottom stickers
- The palm also presses the stickers on the bottom edge. They move to the lower end of the right edge, as smaller tags (mirrored for a left hand).

### Ink
- The owner uses the wide pen all the time and loves how the ink flows and mixes: leave the strokes themselves alone.
- Ink colours sit closer together, each a **squiggly line**, and below them every "a drop of" drop shows the chosen ink with that accent (corrected by the owner; the inks themselves are not drops). The calligraphy tag is a small ballpoint fountain pen. More inks: a few more contrasting dark ones and light ones at the two ends. The chosen ink stays highlighted as now.

### Bling
- The moment after the grey model and the red strokes are wiped, when only the learner's calligraphy is left, is the thing to celebrate. Skilled, careful writing gets shines, glows and sparkles here and there.
- Every such effect follows exponential backoff, without exception.

### Sign in with Google
- Optional. Progress is stored in the learner's own Google account storage; the project keeps no data and runs no server. First a draft button in Settings, "coming soon", and steps for the owner in `plan/`.

## Order of work

(a) controls, hint timing, ink wiping, Chinese and Hebrew strokes, pace and variety; (b) card themes, Roman letters and cursive; (c) flow and rewards; (d) Scribbles; (e) sign-in.

Research, then one design pass (Fable) written as OpenSpec changes, then building by agents, each in its own worktree. Changed by the owner on 2026-12-31: no approval of mockups and no release per stage. When everything is built and the checks pass, merge to `main` and push, which deploys; the owner then tests live on the iPad.

## Known defect: six letters forever

`SessionPlanner._extraCandidates` offers the 6 letters per script with the lowest retrievability. An early review does not change retrievability, so the same 6 stay lowest. Simulated on 2026-12-31 in letters mode, one script, all 32 Arabic letters acquired, nothing due: 80 cards held 6 different letters.

## Measured

- Every Chinese character taught today has strokes; so does every Chinese word. 38 Japanese words lack only the small kana ゃゅょャュョ. (An earlier count here, 89 of 167 missing, included radicals and examples that are never asked.) See `docs/research/cjk-hebrew-strokes/README.md`.
- `_loadDemo` (`lib/app/practice_controller.dart`) passes no text for a word unless its script is `demoOnly`, so Chinese and kana words never show strokes.
- First 13 Chinese cards: 一 二 三 十 人 大 口 日 月 木 水 火 山.

## State (update this when work moves; a new session starts here)

2026-12-31, afternoon. Branch `work/notebook-flow`, shared on the remote for the native iPad session; `main` is still at `0d1eed3`.

- **Design:** done, `openspec/changes/nf-*` (eleven changes, the last is `nf-share-scribble`). Build plan in `nf-practice-page/design.md`, brief for builders in `notebook-flow-builders.md`.
- **Wave 0:** done, `0a9a26d`.
- **All merged, release 1.2.0+4:** strokes, small-things, hint-breathing, ink-and-bling (group 6, effects on words, still to do), practice-page, latin-letters, opening, scribbles, share-scribble, pace-and-hands. Checked on Flutter 3.47.7 and on the newest stable.
- **Left out of the release:** latin-words (`e66ae7a` on `work/nf-latin-words`, reader switched off by `LineModelConfig.enabled`): it accepts 67 to 83% of right joined words, and the bar is 94%. Joined Latin words are judged by the rule of pace-and-hands: 89% of right ones accepted on simulated ink (12% before), 3.1% of wrong ones; doubtful ones are "compare it with the model" and count for nothing.
- **Known limits:** cursive j on a print card (English, French), Spanish ú and ü, French ù and sometimes French q are still refused too often.
- **Next, 1.2.1+7, on main since 2026-12-31 (`4005056`):** Hebrew ink is fitted to the fine lines it is compared with (`Stage0Thresholds.fitToLines`, Hebrew only: it makes Latin words worse, whose limits were measured the old way), so ח and ם no longer lose to ת and ס where a system draws letters thinner; the iPad app keeps progress and speaks. The Mac checked it on iOS: no word is always refused, ם is still taken for ס at times.
- **Hebrew words accept swapped look-alikes (older weakness, on the site too, not fixed):** ם for ס and ס for ם pass nearly always, because `Stage0Verifier.indistinct` calls them the same shape; ח for ת passes about 60% of the time, ב for כ and כ for ב about half, because the whole-word check accepts what the letters refused. Measured on generated writing. Making it stricter must not bring back refusals of right words.
- **Hebrew cards accept some look-alikes (older weakness, in 1.2.0 too, not fixed):** on single cards ו/ן, ן/ו, ן/ז, ך/ר, ך/ד, ג/נ, נ/ג, ם/ס and ס/ם pass for each other in most tries (generated writing).
- **Moving web progress into the app:** the export was removed on the owner's earlier word ("no import or export"); native-apps still asks for it. Waits for the owner.
- **Disk:** the forge's search index keeps a 1.5 GB copy for every commit in `/home/forge/.cache/tillandsias-project/spec-index`. Commit in batches; ask the owner before deleting old copies.
- **Wave 2, after wave 1 is merged:** `nf-scribbles` groups 5 to 7; then `nf-share-scribble` groups 2 to 4; `nf-ink-and-bling` group 6; `nf-latin-words` only if there is time.
- **Content:** done. 2,428 sentences in six languages, 182 drawings, fonts rebuilt to cover them.
- **Release checks:** the live build takes the CURRENT stable Flutter (3.50.4 now) and the newest packages, while the forge has 3.47.7. Test the final code on both. The newer SDK is in `/home/forge/.cache/tillandsias-project/flutter-stable-check/flutter`, its worktree is `worktrees/stable-check`. On `05c47c5` the whole suite and the web build pass with it.
- **Then:** raise the version in `pubspec.yaml`, merge to `main` (work → integration → main), push, confirm the deploy and `/version.json`, tell the Mac session, and give the owner the iPad checklist.
- **Questions for the owner, not blocking:** "computadora" or "ordenador"; Apple membership, app name and identifier, public support email, licence for the App Store; about 50 cursive words written on the iPad as test data.

### Choices made for the owner, who can change them

- Defaults told to the owner and not objected to: button text "Keep my progress in Google Drive", draft only; Taiwan stroke order first in Traditional with the mainland one accepted; the MIT Hebrew data with its notice; in Scribbles easier blanks are missing letters; days, months and exam words join the packs; Scribbles use the hand being practised; pen drawings as in the samples.
- Latin, chosen from `docs/research/latin-recognition/README.md` (told to the owner, can be changed): letters matched against real people's letters; words read by a small on-device model fetched once, about 6 MB, only for learners of a language that needs it; cursive counts fully on any card; children may start with either hand too. If the word model is not solid in time it is left out of the release and the letters go alone.
- Rewards, chosen from `docs/research/flow-and-rewards/README.md` with one change: its backoff settles near one effect a day, too few for "here and there". Instead the gap starts at 3 cards each practice day and doubles after every effect: about three or four in a day's first 30 cards, then ever rarer. Arabic praise stays neutral (no "ما شاء الله"). The thermometer uses the best 10 attempts per quality. Children get effects but no fire.

## After the release: asked by the native iPad app

A second session (macbookair-macos) builds `ios/` on `work/native-ios`, from `main`, and rebases after this release. It leaves `lib/` to us and asks for:

1. A conditional export for `lib/storage/default_repository.dart` with a persistent native factory (`openspec/changes/native-apps/design.md` D2).
2. Then native speech (D4).
3. An answer to why 12 grading and layout tests fail on the Mac (Flutter 3.50.1), most just past a threshold, while the suite passes on Linux with 3.47.7. Either Flutter's version or macOS text rendering; if it is the rendering, an iPad app may judge differently. **Settled:** it is macOS and not Flutter; the values are on `work/native-ios`. The Mac session compares rendered masks of Hebrew ח and Latin v with the iPad simulator and asks for the same two masks from Linux.
4. Red demo strokes that lie on the grey letter: KanjiVG and Klee One draw kana differently (あ, お, ね, か), and `fitStrokes` only moves and scales. Bend the strokes onto the font's own centre lines. Seen on Linux and on the iPad simulator alike.

Also for later: the flag of Mexico with its eagle, Brazil, Portugal, Egypt; Scribbles in the other languages; stroke numbers that do not crowd in dense characters such as 學.
