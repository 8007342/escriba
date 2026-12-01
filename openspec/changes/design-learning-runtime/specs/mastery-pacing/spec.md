# Spec Delta

## Purpose

Decides what the learner practises next and when they advance. It tracks mastery of each item, schedules reviews with spaced repetition, limits new material, steps back after failures, and unlocks harder content as the learner's writing speed and accuracy grow.

## ADDED Requirements

### Requirement: Mastery states
Each item (glyph, form or word) SHALL have a mastery state per learner: new, learning, acquired, mastered or fluent. Seen items SHALL be distinguished from mastered items in all progress views.

#### Scenario: Progress view
- **WHEN** the learner opens Progress
- **THEN** each script shows counts of items in each state

### Requirement: Personal expected time
The expected writing time for an item SHALL be: its stroke count × the learner's baseline time per stroke × a novelty factor. The novelty factor SHALL start at 1.5 for a new script and decrease toward 1.0 as the learner masters items in that script.

#### Scenario: Faster writer, tighter target
- **WHEN** two learners with baseline times per stroke of 0.4 s and 0.8 s practise the same 3-stroke glyph
- **THEN** their expected times are 1.8 s and 3.6 s respectively, with a novelty factor of 1.5

### Requirement: Acquisition
An item SHALL become acquired after, within one session: 2 legible traces, 2 legible copies, 2 legible cover-write-compare attempts, and 3 legible recalls, at least 2 of which come after other items were practised in between. Acquired items SHALL enter spaced-repetition scheduling.

#### Scenario: Acquiring a glyph
- **WHEN** the learner completes the ladder for ب with 3 legible recalls interleaved with other glyphs
- **THEN** ب becomes acquired and receives a review due date

### Requirement: Mastery and fluency
An item SHALL become mastered after legible recalls on 3 different days, the last at least 3 days after acquisition. Each SHALL have a shape score of at least 0.85 and a median time of at most 1.5× expected. Items with stroke data SHALL also require correct stroke order. An item SHALL become fluent when its median time is at most 1.2× expected and its review interval is at least 21 days.

#### Scenario: Mastery across days
- **WHEN** an acquired glyph is recalled correctly within time on day 1, day 3 and day 5
- **THEN** it becomes mastered

### Requirement: Spaced-repetition scheduling
Review timing SHALL use a spaced-repetition algorithm (FSRS) with a target retention of 0.90. The result of each graded recall SHALL update the item's schedule.

#### Scenario: Failed review
- **WHEN** a mastered item's review recall is illegible
- **THEN** its next review is scheduled sooner than if it had passed

### Requirement: New-item limits
New items SHALL come in batches: 4 for adult profiles (configurable 3–5), 2 for child profiles. Batches SHALL chain within a session: when a batch is acquired and the gates hold, the next batch opens, up to 12 new items per session for adults and 4 for children. The slots SHALL be spread over the target scripts one at a time, fewest items introduced first, so that the scripts left out get the next batch's new items.

#### Scenario: Backlog blocks new items
- **WHEN** the learner has overdue reviews
- **THEN** the session presents reviews and no new items

#### Scenario: More targets than new-item slots
- **WHEN** an adult with eight targets acquires a first batch that introduced one item in four scripts
- **THEN** the next batch introduces its first new items in the four scripts left out

#### Scenario: Batches chain within a session
- **WHEN** an adult acquires the four letters of the first batch
- **THEN** the next batch opens in the same session, and practice does not stop

### Requirement: Adaptive batch size
A batch SHALL grow by one (adults at most 6, children at most 3) after a batch whose first tries were all legible (at least 95%), and shrink by one (adults at least 3) after a batch with a drop-back.

#### Scenario: Fast learner
- **WHEN** an adult's first tries in a batch of 4 are all legible
- **THEN** the next batch has 5 new items

### Requirement: New-item gates
A new batch SHALL open only when the previous batch is acquired, every item still learning at the start of the session is acquired, no reviews are due, and recent recall accuracy is at least 85%. Recent recall accuracy SHALL be computed over the last 20 review and probe recalls (recalls of items already acquired, placement probes and probe-first introductions); acquisition-ladder recalls SHALL NOT count. The gate SHALL block only once at least 8 such recalls exist.

#### Scenario: Shaky first recalls do not lock new letters
- **WHEN** a learner's first recall of each of four new letters was illegible but each letter was then acquired
- **THEN** those ladder recalls do not count toward the 85% gate, and new letters are offered when Practice is opened again

#### Scenario: Too few recalls to judge
- **WHEN** a learner has five review recalls, two of them legible
- **THEN** the accuracy gate does not block new items

### Requirement: Proficiency estimate
Each learner SHALL have a proficiency estimate per target script, next to the per-item spaced-repetition state: an Elo-style ability θ on the script's letters and an offset δ for its word tier. FSRS SHALL keep deciding when an item is reviewed; the estimate SHALL decide placement, which new items are introduced probe-first, and how many word cards are offered. The chance of an unaided legible attempt SHALL be `P = σ(θ (+ δ for words) − b)`.

#### Scenario: Two models
- **WHEN** a learner's θ rises after many legible recalls
- **THEN** new letters are introduced probe-first, while each acquired letter's review date still comes from FSRS

### Requirement: Item difficulty priors
Item difficulty b SHALL come from the content: `b = −2 + 6·pos`, with letters at positions 0–0.6 in teaching order and words at 0.6–0.85 by length; +0.3 per stroke above the script's median, −1.0 for letters that look and sound like Latin, +0.5 for false friends.

#### Scenario: Look-alike letters are easy
- **WHEN** the Cyrillic а and ж are compared
- **THEN** а has the lower difficulty

### Requirement: Attempt score
Each graded attempt SHALL score s for the proficiency estimate: 0 when illegible; when legible, 1.0 up to 1.2× the expected time, falling linearly to 0.7 at 2.5×, and never below 0.6. Speed SHALL only ever raise the score of a legible attempt. This score is separate from the fluency proficiency P stored with each attempt.

#### Scenario: Slow but right still counts
- **WHEN** a learner writes a letter legibly at 3× the expected time
- **THEN** the attempt scores 0.6

#### Scenario: Speed cannot buy a pass
- **WHEN** an attempt is illegible but fast
- **THEN** it scores 0

### Requirement: Proficiency update
After each attempt `θ ← θ + w·K·(s − P)`, with `K = max(0.15, 1/(1 + 0.05·n))` for n graded attempts in the script and K = 1.2 during a placement probe. The evidence weight w SHALL be 1.0 for recall and probes, 0.5 for cover-write-compare, 0.25 for copy, 0.1 for trace and 0 for the demo. A word attempt SHALL move δ with K = 0.3 and θ at half weight. Two lapses of placed items in one teaching group SHALL lower θ by 0.7.

#### Scenario: A demo says nothing
- **WHEN** the learner watches a demo card
- **THEN** θ does not change

### Requirement: Placement
A learner with no proficiency record and no practice in a target script (a new, wiped or anonymous profile) SHALL be placed in that script, so that a proficient writer reaches their level within about 10 cards per script. A learner who already practised a script without a record SHALL get a record from their item states, with no placement.

#### Scenario: Wiped progress
- **WHEN** a learner erases all their data and opens Practice again
- **THEN** after the calibration they are asked where they start in each target script and placed again

### Requirement: Placement self-report
Practice SHALL first ask, on one notebook page and with no cards, how well the learner writes each unplaced script: "never written it", "a little" or "I can write it", circled by hand, then a ticked "start writing". Leaving a script blank SHALL be allowed. Priors: θ = −2.5, −0.5, +2.0; blank −1.5. "never written it" SHALL start the ladder at the first group with no probe. Children SHALL skip the page.

#### Scenario: Beginner
- **WHEN** a learner circles "never written it" for Arabic
- **THEN** no probe card is shown and the first Arabic card is a demo of the first letter

### Requirement: Placement probe
For "a little" and "I can write it" the session SHALL start with a probe of 3–8 recall cards (children at most 5) over the script's teaching groups in order, then two word bands (2–3 and 4–7 letters). It SHALL gallop upward from the second group ("a little") or the first word band ("I can write it") while the learner passes (s ≥ 0.7), then bisect between the last pass and the first failure.

#### Scenario: Proficient learner says "I can write it"
- **WHEN** a learner who writes Russian circles "I can write it" for Cyrillic
- **THEN** after at most 8 probe cards every passed group is placed, and word cards follow within 10 cards

#### Scenario: "I don't know"
- **WHEN** a learner who circled "a little" answers "I don't know this one" to every probe card
- **THEN** the probe ends after at most 4 cards, nothing is placed, and the next card teaches the first letter from its demo

### Requirement: Probe re-test
A slow but legible probe pass (0.6 ≤ s < 0.7) and the probe's first failure SHALL be re-tested with a second item of the same position; the re-test decides, and a legible re-test passes.

#### Scenario: One slip
- **WHEN** a learner fails the first probe card of a group they know and writes its second item legibly
- **THEN** the group counts as passed

### Requirement: Placement credit
When a probe ends, every letter in the groups at or below the level found SHALL become acquired (placed), with a spaced-repetition card rated Good when the probe score was at least 0.85 (Hard otherwise) and its first review due within 2 days. A placed item that lapses on that first review SHALL drop to cover-write-compare.

#### Scenario: Trust but verify
- **WHEN** a probe places the first two Russian groups
- **THEN** every letter in them is due for review within 2 days

### Requirement: Silent placement
With no self-report, a script's first new letters SHALL be introduced probe-first. Two legible probe-first recalls in a row SHALL start the probe inline (from the next group); one failure SHALL leave the learner on the ordinary ladder.

#### Scenario: Anonymous learner jumps in
- **WHEN** a proficient writer leaves every script blank and starts writing
- **THEN** they are placed and practising words within 10 cards per script

### Requirement: Accelerated acquisition
A new item the learner probably writes (P ≥ 0.6), or an item of the first group after a placement, SHALL be introduced probe-first at recall. Two legible recalls, at least one interleaved, SHALL acquire it; a failure or "I don't know" SHALL send it to the demo and the ordinary ladder. A learner who said "never written it" SHALL first give 5 graded attempts of evidence.

#### Scenario: Known letter
- **WHEN** a learner whose θ makes a new letter 70% likely writes it legibly from memory, and again after another card
- **THEN** the letter is acquired after those two cards

### Requirement: Rung skipping
A first-try trace or copy with a shape score of at least 0.9 within 1.2× the expected time SHALL move up two rungs (trace → cover-write-compare, copy → recall); for children one. An item still learning in a later session SHALL resume one rung below the rung it reached (trace when its last attempt at that rung failed), not at trace.

#### Scenario: Confident first trace
- **WHEN** an adult's first trace of a new letter is excellent and on time
- **THEN** the next card for that letter is at cover-write-compare

### Requirement: Drop back
Two consecutive illegible recalls of an item SHALL return it to the cover-write-compare level. Three failures within 7 days SHALL return it to the copy level.

#### Scenario: Repeated failure
- **WHEN** a learner fails recall of Ж twice in a row
- **THEN** the next Ж card is at the cover-write-compare level

### Requirement: Practice preferences
The learner's "more of" choices SHALL only weight what the session planner leaves open. Placement probes first, due reviews first and the 70% review share, the per-session new-item cap and batch gates, the stop-new rule and at most two consecutive cards per script SHALL hold whatever is preferred.

#### Scenario: Reviews still first
- **WHEN** reviews are due and the learner asked for more words and more Hebrew
- **THEN** the next cards are the due reviews

#### Scenario: Caps hold
- **WHEN** the learner asks for more new letters
- **THEN** no more than 12 new items (adult) are introduced in the session, and only when a batch's gates are open

### Requirement: Preferred scripts
A preferred script SHALL get two turns in each rotation of the active scripts and twice the share of new-item slots.

#### Scenario: Preferred script
- **WHEN** a learner practising Arabic, Cyrillic and Hebrew asks for more Cyrillic
- **THEN** Cyrillic gets about twice the cards of each other script, and never three in a row

### Requirement: Preferred kinds of card
"More words" SHALL raise the word share to 60% and "more letters" halve it (both together cancel). "More new letters" SHALL let a batch hold one more item, within the batch maximum, and put new letters ahead of words. "More reviews" SHALL mix early reviews of the weakest acquired items in ahead of new items and words while reviews are under 35% of the cards.

#### Scenario: More reviews
- **WHEN** nothing is due and the learner asks for more reviews
- **THEN** early reviews of the weakest known items come more often, up to about a third of the cards

### Requirement: Teaching order
New items SHALL be introduced in the order the script's content pack declares, which is designed for writing pedagogy:
- **Arabic**: shape families.
- **Russian**: letters that look like Latin, then false friends, then new shapes.
- **Han and kanji**: basic strokes, then frequent component characters.
- **Kana**: by row.
- **Hebrew**: separating confusable groups.
- **Devanagari**: simple shapes first.
- **Hangul**: vowels, then consonants in stages, each followed by its syllable blocks.

#### Scenario: Hangul order
- **WHEN** a new Korean learner receives their first new items
- **THEN** they come from the basic vowels ㅏ ㅓ ㅗ ㅜ ㅡ ㅣ, consonants follow in stages (ㄱ ㄴ ㄷ ㅁ ㅇ first), and no syllable block is introduced before all of its jamo

#### Scenario: Arabic order
- **WHEN** a new Arabic learner receives their first new items
- **THEN** they come from the ا ب ت ث ن ي family

### Requirement: Content unlocks
A content tier SHALL unlock in each target script only when its prerequisites are met:
- **Short words (2–3 glyphs)**: at least 3 acquired letters in the script, the words spelled only with acquired letters.
- **Words**: at least 80% of the glyphs in the script's first teaching group acquired (placed letters count).
- **Sentence-level tiers**: recent writing speed of at least 50% of the learner's baseline letters per minute.
- **Paragraph tiers**: at least 70%.

#### Scenario: Words unlock
- **WHEN** the learner acquires 5 of the 6 glyphs in Arabic's first family
- **THEN** Arabic words built only from acquired glyphs become available

#### Scenario: Short words early
- **WHEN** the learner has acquired м, а and т in Russian
- **THEN** 2–3 letter words spelled only with those letters may be offered
