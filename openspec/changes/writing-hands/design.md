# Design: Writing hands

Sources and how each was read: `docs/research/writing-hands/evidence.md`. Every number below is a starting value in `PacingConfig` or `GradingConfig`; group 0 of `tasks.md` measures the ones that can be measured.

## What is there today

Read from the code on 2026-12-28. The Local Experts' index could not be reached (embedding endpoint down), so this comes from the files.

- `ScriptInfo.styles` (`lib/app/script_info.dart`): `cyrl` has `cyrl-print` (Noto Sans) and `cyrl-hand` (Caveat); `hebr` has `hebr-block` only; `latn` has three; `deva` two. `Services.modelStyle` returns the thumbed-up style.
- `PracticeController` passes that one style to the model, the trace guide, the completion estimate and the grader, for letters and words.
- `ItemState` is stored under `LearningItem.stateKey` (`sharedId ?? id`). It holds one mastery ladder, one main FSRS card, a map of FSRS cards per facet, and the last 20 attempts.
- Facets are `form`, `dictation`, `meaningToWrite`, `reading` (`CardFacet`). A facet is an FSRS card only: it has no ladder. `reading` is never issued.
- A stored attempt already records its `styleId`.
- `LearningItem.variantOf` makes an item wait until another is acquired (Traditional 學 after Simplified 学).
- `WordGrader` shares strokes out over letters for `apartScripts = {hebr, cyrl, latn}` and falls back to the whole-word shape path. The choice is by script.
- The planner has contrast cards for look-alike pairs (`confusablesByItem`), soft credit for the letters of a word, set-aside, and `ItemState.placed`.

## D1. Words: hand, model, form

| Word | Meaning | Examples |
|---|---|---|
| **Hand** | A way of writing a script that is learned and tracked as a skill. | Hebrew block, Hebrew cursive; Russian print, Russian cursive |
| **Model** | A font that draws one hand. A hand may have several. | Noto Sans Hebrew for block; Kalam, Noto Sans and Caveat for Latin print |
| **Form** | One letter's shape in one hand (the word `personal-hand` uses). | cursive т |

Rules:

- A script lists its hands in order. The first is the **first hand**: the one a beginner starts in and the one existing progress belongs to.
- Thumbs choose the model inside a hand. They never choose the hand and never change progress.
- Scripts with one hand behave exactly as today. `latn` keeps its three styles as three models of one hand. `deva` keeps two models of one hand: Hindi has no separate cursive (`evidence.md` §6).
- `cyrl-hand` (Caveat) is retired as a Cyrillic model: it mixes the two hands (`evidence.md` §7). Its thumbs are ignored. D3 says what happens to progress made with it.

| Script | First hand | Second hand (first release) | Joins |
|---|---|---|---|
| `hebr` | `hebr-block`, Noto Sans Hebrew | `hebr-cursive`, Gveret Levin | none in either |
| `cyrl` | `cyrl-print`, Noto Sans | `cyrl-cursive`, Marck Script | print none; cursive joined |

**Rejected:** keeping "style" for both ideas (the thumbs would keep moving the learner between alphabets); making each hand a separate track like `latn-en` (the letter's sound, name, order and words would be learned twice, and pausing one would not pause the other).

## D2. What is shared and what is per hand

| Belongs to the letter, learned once | Belongs to the letter in one hand |
|---|---|
| sound, name, transliteration, meaning of examples | **writing it**: ladder, FSRS card, recent attempts, mastery state |
| place in the teaching order, teaching group | **reading it**: one FSRS card |
| difficulty prior, the script's proficiency estimate θ | look-alikes, shape class against the first hand |
| for a word: spelling, meaning, sound, its acquisition | for a word: when it was last written in that hand |

Reasons: readers hold a letter identity apart from its shapes, and adult learners form it early even for shapes that look unlike (`evidence.md` §3). Writing a shape is a movement that has to be practised for itself.

Consequences:

- θ is moved by first-hand attempts only. It keeps deciding placement and probe-first for the first hand. The second hand needs no estimate: D5 paces it by shape class.
- A word has one state. Knowing the word is not a matter of hand.
- "Acquired", "mastered" and "fluent" keep their rules, applied per hand.

## D3. Stored data: new keys, nothing rewritten

**A letter in a second hand is a learning item of its own, derived from the letter.** `LearningItem` gains `hand` (null for the first hand) and `baseId`. Its state key is the letter's key plus `@<hand>`:

```
cyrl-ru.te                  first hand (as today)
cyrl-ru.te@cyrl-cursive     second hand
```

- `ItemState` and its JSON do not change. `storageSchemaVersion` stays 2. There is no migration step, so no step can lose data.
- **Existing progress** stays under the bare key and belongs to the first hand.
- **Reading** a letter in hand H is the facet `reading` of the state `<letter>@H`. Reading may exist before any writing: the state then has an initial ladder and one facet card.
- **Words** keep one state. Writing a word in hand H updates the facet `form@H` beside `form`; reading it in H updates `reading@H`. Facet keys are free strings today, so this needs no format change.
- **Attempts** add `hand` (asked) and `matchedHand` (seen) to their meta, beside `styleId`.
- **Latin** (later): a letter shared by the Latin tracks is shared per hand too (`latin.a@latn-joined`).

**Learners who practised Cyrillic with Caveat as the model.** Their progress stays in the first hand. Nothing is credited to cursive unseen. For each letter whose stored attempts were mostly in `cyrl-hand`, cursive starts with one recall probe instead of teaching: a legible one places it. Cost: one card per letter, no loss, no silent credit.

**Why this shape.** The planner already knows how to hold an item back until another is acquired, to place it, to set it aside and to run its ladder. A derived item gets all of that for nothing.

**Rejected:**
- *A `hands` map inside `ItemState`.* Needs a new version and a migration, and every reader of `progress` and `card` would have to choose a hand.
- *The hand as a facet of the letter.* A facet has no ladder, no drop-back and no attempt history. A new shape needs all three.
- *Leaving one state per letter and only switching the reference.* That is today's fault.

| Risk | Guard (each is a test in `tasks.md`) |
|---|---|
| An older cached app reads states with `@` keys | Old code looks states up by item key and never lists unknown keys. Test: a v2 fixture with `@` keys gives the same first-hand counts as without them |
| Code that asks "has this script any state?" (`needsPlacement`, silent placement) sees second-hand keys | Those checks read first-hand items only |
| A state with only a reading facet is taken for an introduced letter | "Introduced" is read from the ladder, never from the presence of a state |

## D4. Two skills

**Write a hand:** the cards of today, with the model, trace guide and reference of the hand asked.

**Read a hand:** the learner sees a letter or word drawn in hand B and writes it in the hand they write best (**read and rewrite**). No model of the answer is shown. The existing grader checks the answer against that hand. The card is the `reading` facet, which exists and is unused.

- Legible answer: the reading card of B is reviewed as Good. The letters written get soft credit in the hand they were written in (the existing `softCredit`: a due review is refreshed, the ladder is not moved).
- "I can't read it" is the existing "I don't know this one": the word is shown in the known hand, the reading card is reviewed as Again.
- An illegible answer says nothing sure about reading. The reading card is not reviewed, the word is shown in the known hand, and the card comes back later in the session. The writing state of the known hand is left alone.
- Reading cards are words wherever possible: readers of cursive lean on word knowledge, and a learner has little (`evidence.md` §4). Single-letter reading cards are used only for look-alike sets inside a hand (cursive т and ш).

**When.** A word is offered for reading in B once each of its letters is acquired in B or was shown in B's side-by-side card (D5). Reading words start when 5 letters qualify. They take 1 in 6 of the word cards.

**Later:** choosing among three words by circling (the circle gesture exists on the self-report page); print faces as prompts (a newspaper serif for Hebrew, an italic for Russian, whose small letters follow the cursive shapes); a tick per hand for "read only".

## D5. The path

### When the second hand opens

- **For the script:** when 8 letters are acquired in the first hand and the script's first teaching group is 80% acquired (the number that already opens words).
- **For a letter:** when that letter is acquired in the first hand, **and not in the session that acquired it**. A letter that was placed or tested out is exempt: it was known before today.

Why letter by letter and one sleep behind: two new shapes for one sound should not start together, and the first hand should not stop when the second starts (`evidence.md` §1). Why early: the project's own Hebrew research says to bring in cursive "as soon as the block letters are recognised" (`ductus.md` §3), and writing a hand is the quickest way to read it (`evidence.md` §2).

A learner who already writes the first hand is placed in it by the existing probe. Their letters are exempt, so the second hand opens in the same session.

Child profile: the second hand opens when every first-hand letter is acquired. This is the print-first order that read better in the one Hebrew study (`evidence.md` §1). The children's path may change it.

### How fast, by shape class

Each letter has a class in each second hand:

| Class | Rule | Cards to acquire | Examples (to be confirmed by task 0.1) |
|---|---|---|---|
| **same** | The cursive model glyph, given to the grader as an attempt, passes clearly against the first hand's reference, and the reverse | **1**: one recall probe. Legible: placed, first review within 2 days. Illegible: treated as *near* | Russian о с е х; Hebrew ו כ נ ס |
| **near** | It passes one way only, or narrowly | **2**: probe-first, two legible recalls of which one interleaved. A failure goes to copy with both shapes shown | Russian а к н р; Hebrew ה ד ח ק |
| **new** | It fails both ways | **5** on the ordinary ladder, **3** when cruising. Starts with a side-by-side card: the known shape next to the new one, "same letter, other hand" | Russian т д г и п; Hebrew א ל ש צ |

"Passes clearly": above the legibility threshold by 0.05 with a lead of 0.05 over the best look-alike (the margins of `personal-hand` D3).

The class is computed by a test with the app's own grader and committed in the content. The content may overrule the computed class with a stated reason. т д г и п and א ל ש צ are pinned as *new*.

A rough count from the fonts (`evidence.md` §7; blob likeness, which undercounts): Russian small letters 14 same, 11 near, 8 new, so about 76 cards, or 60 when cruising, against 165 if cursive were taught as a new alphabet. Hebrew: 7 same, 7 near, 13 new, about 86 cards, or 60 when cruising, against 135.

### The second hand never holds up the first

| Rule | Adult | Child |
|---|---|---|
| Second-hand letters still learning at once, per script | 3 | 1 |
| New *near* and *new* letters per session, per script | 8 | 2 |
| *Same* probes per session, per script | 12 | 4 |
| Share of a session's cards for the second hand while the first hand has letters not yet acquired | at most 30% | at most 20% |
| The same letter in two hands | at least 3 cards apart, except the side-by-side card | same |
| The second hand stops opening letters when | fewer than 70% of its last 10 recalls were legible (at least 5) | same |

- Second-hand items take no slot in the first hand's batch and do not count toward its new items per session.
- No gate of the first hand reads a second-hand item: not "batch acquired", not "carried learning acquired", not the 85% recall gate, not the stop-new rule, not the cruising window. The second hand has its own windows.
- Set-aside works per hand item, as for any item.
- When every first-hand letter is acquired, the 30% limit ends.

**The test.** A simulated learner fails every second-hand card and passes the first hand at 95%. They finish the first hand's letters in the same number of first-hand cards as a learner with no second hand, and in at most 1/0.7 times the total cards.

### Mixing and reviewing

- Each letter in each hand has its own review date. Due reviews of both hands are mixed in date order, never run as a block per hand (`evidence.md` §5).
- A *same* letter is one shape: a legible review in either hand gives soft credit to the other, so it is not reviewed twice.
- Look-alike sets inside a hand get the existing contrast cards once both letters are acquired in that hand.
- **Words.** A word may be asked in hand H when all its letters are acquired in H. Once that holds for the second hand, the word is asked in the second hand 3 times out of 4 and in the first 1 time out of 4 (open question 1). The learner's picker can turn this round.
- In a joined hand, a word's first card in that hand is a trace, the next a copy, then recall. In an unjoined hand it starts at recall, as today.

## D6. Switching mid-practice

"Can I switch without affecting my scores?" Yes: scores are kept per hand and nothing is averaged across hands. A switch only decides which hand's record the next attempt goes to.

**The learner switches the hand of the card in front of them:**

| When | The card | The grade | History | Schedule |
|---|---|---|---|---|
| Before the check | Asked again at once for the same letter or word in the chosen hand. Ink already in the box stays and is judged in the chosen hand | None for the hand left behind: no attempt, no failure, no count toward set-aside or any accuracy | Nothing stored for the hand left behind | Unchanged for the hand left behind. Its card stays due and returns after at least 3 cards |
| After the check | Stays as checked | Stays in the hand it was judged in | Stored with that hand | The switch applies from the next card |

- If the letter is not yet open in the chosen hand, this card becomes its first card there, at copy with both shapes shown. The learner's choice may exceed the second hand's budget for that one letter.
- A switch on one card does not change the picker's lasting choice. That is a separate control (D8).

**The learner writes the other hand without saying so** (D7 decides how it is recognised):

- The card says: "That is т in cursive: the right letter. This card asks for print." It shows the model of the hand asked and offers one retry.
- **For the hand asked: nothing is recorded.** No pass, no failure, no rung, no review, no count in any accuracy window or toward set-aside. The card returns after at least 3 cards, at most once more in the session; after that it waits for the next session with its date unchanged.
- **For the hand written:** soft credit if that letter is acquired there; otherwise nothing. The attempt is stored with `matchedHand` and is evidence for `personal-hand`.
- A retry written in the hand asked is graded as any retry: shown, not counted ("only the first attempt counts").
- A *same* letter cannot be in the wrong hand: either hand is the hand asked.

Why not a pass: the learner did not show the shape asked. Why not a failure: they knew the letter. Why no full credit to the hand written: accepting a shape nobody asked for is where wrong letters slip in (D7).

**In a word:** every letter legible, some in the other hand. The word counts as written for the word's own state (the spelling was right). Letters are credited in the hand asked only where they matched it. The card names the letters: "т and д are in print here." The facet `form@H` is not reviewed.

## D7. Grading per hand

**Reference.** The model, the trace guide, the completion estimate and the grader's reference all use the model of the hand asked. `StyleProfile.forStyle` already allows slant in cursive models, so a slanted cursive letter gets no "keep it upright".

**Stroke order** is never judged in a second hand. Hebrew cursive has 12 letters with a settled order (`ductus.md` §2); they get a demo. The rest get the model only.

**Look-alikes per hand.** Each form lists its own. Other letters of the same hand are the competitors. Starting lists, to be completed by measurement (task 0.2: every pair of one hand that the grader cross-matches is listed):

- Russian cursive: и ш щ ц л м т (one hook, repeated); source `cursive-plan.md` and `evidence.md` §4.
- Hebrew cursive: ו ן ז; ר כ ב; ד ר; ס ם; ג ז; ח ת ה; ע צ; source `ductus.md` §4, which asks for a reviewer.

**A correct letter in the other hand.** The order of the decision matters:

1. The attempt matches the target's form in the hand asked: **right**.
2. Else, if another letter's form in the hand asked fits at least as well as any other-hand form of the target: **not legible**, "looks like м", as today.
3. Else, if it matches the target's form in another hand clearly (the 0.05 margins): **other hand**.
4. Else: **not legible**.

The legibility verdict of `personal-hand` is unchanged: in cases 1 and 3 the letter is legible, and the verdict does not depend on the learner. `Assessment` gains `matchedHand`. What changes is what the planner does with it.

**False accepts.** Accepting two shapes per letter adds ways for a wrong letter to pass: a sloppy print м is close to cursive т. Three guards:

- A pass (case 1) uses only the forms of the hand asked, so the rate of wrong letters passed cannot rise by adding a hand.
- Case 2 comes before case 3.
- "Other hand" moves no mastery, so a wrong letter that reaches case 3 costs a kind sentence, never credit.

Shipping bar per script, on the variant harness: wrong letters passed does not rise; wrong letters called "other hand" stays at or under 2%. Above that, case 3 is switched off for the script and the answer is shown as not legible, with the model.

**Words follow the hand, not the script.**

| Hand | Letters | Word method |
|---|---|---|
| Hebrew block, Hebrew cursive, Russian print | stand apart | letter by letter (`word_letters.dart`), each letter against its form in the hand asked |
| Russian cursive | join | the whole-word path (`word_shape.dart`) against the word drawn in the model; a pen lift anywhere is never a fault; the mark of й and the dots of ё may come at any time. The letter-by-letter path is tried first, so cursive letters written apart also pass |
| Latin joined (later) | join | as Russian cursive, with the font's contextual joins |
| Arabic ruqʿa (later) | join | as naskh today |

Russian cursive words ship only if the word harness, with words drawn from the model's skeleton, rejects at most 15% of correct words and passes no more wrong words than print does. If not, the first release has Russian cursive letters and reading, and written cursive words wait for authored join data.

Expected time for a second-hand letter uses the stroke count of its form when the content gives one (Hebrew cursive is mostly one stroke), else the letter's.

## D8. What is shown

Checked at 360 × 640, 640 × 360 and 390 × 844.

**On the card.** A **hand tag** sits on the slot's label line, so it costs no extra row: the hand's name in an understood language and two letters drawn in that hand's model, never the target. Hebrew: "block דפ", "cursive כת". Russian: "print Бб", "cursive Бб". Text at least 14 px; the tag is a 44 px touch target. When the hand differs from the previous card of that script, the tag is underlined once, so a change is not missed. A script with one open hand shows no tag.

**Reading cards** say "read this, write it in print" (or the learner's hand).

**The other-hand note** is one sentence in the feedback area, in the "could be better" tone, never in the error tone.

**The hand picker.** Tapping the tag opens one row per hand: name, sample, and one of "learning", "not started", "paused". Two actions: "ask this card in …" and "write words in …". It reuses the style-sample strip.

**Alphabets page.** "In other hands" becomes "Hands": per hand a switch (learn or pause), its models with the thumbs, and the alphabet drawn in it. Pausing a hand keeps its progress.

**Progress page.** A script with two open hands shows one line per hand: "block: write 22 of 27, read 27" and "cursive: write 9 of 27, read 14". The script's own total stays the first hand's, so existing figures do not move.

## D9. First release, and later ones

**First release:** hands and models in code; `hebr-cursive` with Gveret Levin and `cyrl-cursive` with Marck Script; `hands` in the two packs with shape classes and look-alikes; progress per hand; the path of D5; switching and the other-hand note of D6; grading per hand of D7; read-and-rewrite words; the tag, the picker and progress per hand. Small letters only. Fonts are in the font manifest (143 KB together; Marck Script ships whole because its name is reserved).

**Fonts.** Gveret Levin draws the Israeli school cursive. Marck Script is the closest open font to Russian school cursive: every letter that differs is in its cursive shape and most letters join; its brush contrast and uneven joins are not school. It is named "cursive", not "school cursive" (`evidence.md` §7).

**Later:**

1. Russian: join data and letter demos authored from a copybook with a Russian writer; cursive capitals; an italic print face for reading.
2. Hebrew: stroke demos for the 15 letters not yet settled; a newspaper face for reading; "read only" for block writing (open question 3).
3. Reading by choosing; several *same* probes on one strip card.
4. Latin joined hands with Playwrite models (replaces stages 4 and 5 of `language-pairs-and-latin` D5).
5. Arabic ruqʿa (Aref Ruqaa is OFL; read at the source).
6. Chinese and Japanese semi-cursive, Korean handwriting: hands to read only.
7. Fonts of a hand loaded only when that hand is open.
8. The children's path.

## Open questions for the owner

1. **Words once cursive is known.** Ask words in cursive 3 times out of 4 and in print or block 1 time out of 4? *Recommended: yes, for Hebrew and Russian.* Adults write cursive in both; the 1 in 4 keeps the first hand alive.
2. **The Russian model.** Ship Marck Script now, called "cursive", and replace it when copybook templates are authored? *Recommended: yes.* Waiting for a school font means no Russian cursive at all; the shapes that matter are right in it.
3. **Hebrew block by hand.** Keep writing block as the on-ramp and in reviews, or let block become read-only once a letter is known? One adult course says not to practise writing block at all. *Recommended: keep writing both in the first release,* then decide with a few weeks of use.

## Risks

- **No study of adults learning two hands of a second script was found.** The path rests on studies of children and of single hands, each known from a summary only.
- **The class of a letter depends on the model font.** A new model means the classes are measured again.
- **Reviews grow.** Up to twice the letters to review. Limited by the *same* rule and by FSRS intervals; to be watched in use.
- **Marck Script may teach a shape a Russian teacher would correct.** A Russian writer should check the sheet before release.
- **The word grader has never seen joined Cyrillic.** Hence the bar in D7 and the fallback.
