# Spec Delta

## Purpose

Runs the learner's writing practice: it calibrates their personal writing speed, presents prompt cards that pair a known glyph with one target script, guides them through progressively less assisted writing, and gives immediate feedback.

## ADDED Requirements

### Requirement: Baseline calibration
Before the first target-script practice, the session SHALL measure the learner's writing speed in a known script. It SHALL use a timed alphabet-writing task of up to 60 seconds and up to 10 timed familiar letters, and SHALL store letters per minute and mean time per stroke. The learner SHALL be able to recalibrate from Settings. A letter taking over 8 s SHALL be discarded and the speed clamped to 10–120 letters per minute (adults), with a Settings note to measure again.

#### Scenario: First practice
- **WHEN** a new learner opens Practice for the first time
- **THEN** they are asked to write familiar letters before any foreign glyph appears, and a baseline is stored

#### Scenario: Unusually slow calibration
- **WHEN** every calibration letter takes about 12 seconds
- **THEN** the stored speed is 10 letters per minute and Settings notes that the pace looked unusual and suggests measuring again later

### Requirement: Prompt card
Each prompt card SHALL show, at the top of the notepad page:
- the known glyph, with its name in the learner's known languages and an example word;
- the target glyph in exactly one target script, with its name, transliteration and an example word with its meaning.

The learner SHALL write the known glyph and then the target glyph on the ruled lines below.

#### Scenario: Latin B with Russian target
- **WHEN** the card for B with a Cyrillic target appears
- **THEN** it shows "B / bé / be" with example words, and Б with its name "бэ (be)" and an example such as банан
- **AND** it shows two writing slots, labelled for Latin and for Cyrillic

### Requirement: Interleaved target scripts
Consecutive cards SHALL rotate among the selected target scripts, so that a session interleaves scripts and does not block on one, unless the learner pins a single script. The rotation SHALL be over every script that has a card available (a learning item or a new item it may introduce), not only over the scripts whose items were introduced first.

#### Scenario: Eight targets selected
- **WHEN** a session presents eight cards with eight targets selected
- **THEN** no target script appears on more than two consecutive cards

#### Scenario: Fresh learner with eight targets
- **WHEN** a new adult learner with eight targets starts the first session
- **THEN** the first four cards introduce one item in each of four different scripts, and the session keeps rotating among those four

### Requirement: Assistance ladder
A new glyph SHALL progress through the assistance levels demo → trace → copy → cover-write-compare → recall:
- **demo**: animated stroke order where data exists;
- **trace**: over a faint model;
- **copy**: with the model visible beside the slot;
- **cover-write-compare**: the model is hidden while writing and revealed for comparison;
- **recall**: from the name or sound only.

The current level SHALL be visible on the card.

#### Scenario: Fading support
- **WHEN** a learner completes two legible traces of a new glyph
- **THEN** the next card for that glyph is at the copy level

### Requirement: Immediate feedback
After each committed attempt (completion detected automatically, the pen moving to another slot, or the check tick tapped) the card SHALL show the legibility verdict, at most two improvement hints, the model overlaid on the attempt, and the attempt's time compared with the learner's expected time. Slow but correct attempts SHALL be presented as correct.

The verdict and pace line SHALL be shown whole (shrunk to fit if needed), never clipped under the rating thumbs.

#### Scenario: Correct but slow
- **WHEN** a legible attempt takes 3× the expected time
- **THEN** it is shown as correct, with a note that speed will come with practice

#### Scenario: Feedback on a laptop screen
- **WHEN** feedback with a pace note is shown at 1280×720
- **THEN** the whole verdict and pace line is visible and does not run under the thumbs

### Requirement: Feedback tones
Every feedback item (verdict, mark on the attempt, notes, pace) SHALL be drawn in the pen of its tone: red for a problem (illegible, or wrong stroke count, order or direction), amber on a yellow highlighter for a maybe (legible but could improve, or slow), green for good (legible), blue for excellent (clean, legible and high quality, or quick). Speed SHALL NOT be praised on an illegible attempt.

#### Scenario: Legible, could be better
- **WHEN** a legible attempt gets the hints "sit it on the line" and "keep it upright"
- **THEN** the ✓ and "good!" are green and both hints are amber on a yellow highlighter

#### Scenario: Wrong stroke order
- **WHEN** an attempt is illegible with the hints "stroke order: watch the demo" and "look at the model again"
- **THEN** the ✗, "not yet" and both circled hints are red

#### Scenario: Excellent attempt
- **WHEN** a legible attempt has no hints and a high quality score
- **THEN** the ✓ has a star and, like "excellent!" and the note "lovely shape", is drawn in blue

#### Scenario: Automatically checked, unfinished
- **WHEN** an attempt is graded automatically after the incomplete wait ran out, legible with the hint "sit it on the line"
- **THEN** the verdict is toned as any other (green ✓ and "good!"), and "unfinished?" leads the notes in amber on a yellow highlighter, followed by the one grader hint left room for

### Requirement: Automatic check
With "check automatically" on (the default), the card SHALL analyse the target slot after every pen-up with the completion estimate (handwriting-assessment spec) and SHALL commit the attempt for grading only after a wait chosen from the estimate's class. A pen-down in the slot SHALL cancel the wait. The wait SHALL never count as writing time: the attempt time stays first pen-down to last pen-up. Calibration keeps its explicit "done".

#### Scenario: A complete letter is checked without a tap
- **WHEN** the learner writes a recognisable Ж and lifts the pen, with a gap estimate of 600 ms
- **THEN** the verdict appears about 480 ms later without the learner tapping check

#### Scenario: Pausing mid-letter
- **WHEN** the learner writes the body of ب, lifts the pen and pauses for two seconds before adding the dot
- **THEN** nothing is graded during the pause, and the attempt is graded after the dot

#### Scenario: Automatic check turned off
- **WHEN** the learner turns "check automatically" off in Settings
- **THEN** attempts are graded only when the check tick is tapped

### Requirement: Check waits
The wait before an automatic commit SHALL be, from the learner's inter-stroke gap ĝ:
- complete: `clamp(0.8·ĝ, 300, 900)` ms;
- plausible or overfull: `clamp(2·ĝ, 900, 2500)` ms;
- incomplete: `clamp(5·ĝ, 3000, 8000)` ms, after which the attempt is graded anyway with the hint "unfinished?".

Every wait SHALL be multiplied by the Settings pace (quick 0.7, normal 1.0, patient 1.5) and by 1.25 for word cards.

#### Scenario: Unfinished letter
- **WHEN** the learner writes two of the three strokes of a three-stroke kanji and stops writing
- **THEN** after the incomplete wait (at least 3 s) the attempt is graded and the feedback includes "unfinished?"

### Requirement: Inter-stroke gap estimate
ĝ SHALL be the 90th percentile of the last 40 in-attempt gaps (pen-up to the next pen-down in the same slot, each clamped to 50 ms–8 s, excluding the gap before the first stroke and gaps after an undo), clamped to 250–2500 ms, kept per script and per assistance group (demo/trace/copy, cover/recall). Before any gap is measured ĝ SHALL be 600 ms for cover/recall and 900 ms for demo/trace/copy, × 1.5 for children.

#### Scenario: A slow, careful learner
- **WHEN** the learner's last 40 gaps in recall are mostly around 1.5 s
- **THEN** ĝ is about 1.5 s and a plausible attempt waits about 2.5 s before it is checked

### Requirement: Moving on checks at once
A pen-down in another slot of the card SHALL commit the slot just written at once, without waiting.

#### Scenario: Moving to the other slot
- **WHEN** the learner has written the target glyph and puts the pen down in the known-script slot
- **THEN** the target slot is checked at once

### Requirement: Undo and erase before the check
Undo or a partial erase before the commit SHALL cancel the wait, re-estimate the remaining ink and wait at least 1200 ms; the attempt clock keeps running and undos are counted in the attempt record. Erasing everything before the commit SHALL return the slot to empty.

#### Scenario: Undo restarts the wait
- **WHEN** the learner writes a complete letter, undoes its last stroke and stops
- **THEN** no grade appears for at least 1.2 s after the undo

### Requirement: Undo and erase after the check
Undo or erase during the grace window SHALL reopen the attempt. Undo or erase after the attempt is recorded SHALL start a retry on the same card; more ink alone SHALL leave the recorded verdict standing until "next".

#### Scenario: More ink after the verdict
- **WHEN** the verdict is recorded and the learner writes another stroke in the slot
- **THEN** the verdict stays and nothing is graded again until "next" or an undo

### Requirement: Grace window to reopen
After an automatic commit the verdict SHALL be shown at once but recorded (planner, scheduling, stored attempt) only when a grace window of `clamp(1.5·ĝ, 1000, 2000)` ms ends or the learner moves to the next card. A pen-down in the same slot within the grace window SHALL hide the verdict, record nothing and continue the attempt; the reopen SHALL be counted in the attempt record. A commit from the check tick SHALL be recorded at once.

#### Scenario: A late dot reopens the attempt
- **WHEN** the verdict for ب appears and the learner adds a dot 0.5 s later
- **THEN** the verdict disappears, nothing is recorded, and the attempt is graded again after the dot

### Requirement: Only the first attempt counts
Only the first recorded attempt on a card SHALL feed the planner, scheduling and mastery. A retry on the same card SHALL be graded and shown, and stored as a separate attempt marked as a retry, which counts only as practice.

#### Scenario: Retry after a wrong verdict
- **WHEN** an attempt is recorded as not legible and the learner undoes its last stroke and writes it again
- **THEN** the retry is graded and shown, stored with `retry: true`, and the item's mastery and schedule reflect only the first attempt

### Requirement: Check tick as "check now"
The hand-drawn check tick SHALL stay on the card in automatic mode and SHALL commit the attempt immediately from any state with ink. While a check is pending the tick SHALL draw a thin pencil arc that fills over the wait; nothing SHALL animate once the attempt is committed. The tick SHALL keep the semantics identifier `practice-check`.

#### Scenario: Learner wants feedback now
- **WHEN** the arc is filling after a pen-up and the learner taps the tick
- **THEN** the attempt is graded at once and recorded without a grace window

### Requirement: Silent while writing
While the learner writes, the card SHALL show no verdict, hint or mark, with one exception: at the demo and trace levels, for glyphs with reference strokes, after two consecutive strokes that match no expected stroke the expected next stroke SHALL be gently highlighted. All other feedback SHALL appear only after the commit.

#### Scenario: Wrong strokes while tracing 十
- **WHEN** the learner traces 十 and two strokes in a row match no reference stroke
- **THEN** the expected next stroke is highlighted in pencil over the amber "maybe" highlighter, with its starting point dotted in the amber pen, and no verdict is shown until the commit

### Requirement: Speed score
Each committed attempt SHALL store a speed score `S = clamp(1 − ln(T/T_exp)/ln 3, 0, 1)`, where T is the writing time and T_exp the expected time. S SHALL be null, and the attempt left out of speed statistics, when T > 6·T_exp or a pause inside the attempt exceeds 10 s. Speed SHALL never fail an attempt.

#### Scenario: Speed score values
- **WHEN** attempts take 1×, 1.5×, 2× and 3× the expected time
- **THEN** their speed scores are 1, about 0.63, about 0.37 and 0

#### Scenario: Distracted learner
- **WHEN** the learner pauses 12 s in the middle of an attempt
- **THEN** the attempt has no speed score, and its accuracy still counts

### Requirement: Proficiency display
Each committed attempt SHALL store an accuracy score A (0 when illegible) and a proficiency `P = A·(1−w) + A·S·w`, with speed weight w = 0.25 for letters, 0.35 for words and 0.5 for sentences. The verdict SHALL stay the legibility verdict; P is never a verdict. Progress SHALL show accuracy and speed separately, with P as the fluency headline.

#### Scenario: Speed weighs more for sentences
- **WHEN** a letter and a sentence are both written with A = 1 at twice the expected time
- **THEN** the letter's P is about 0.84 and the sentence's about 0.68, and both are shown as correct

#### Scenario: Speed cannot buy accuracy
- **WHEN** an illegible attempt is written faster than expected
- **THEN** its P is 0

### Requirement: Never-empty practice queue
Practice SHALL always offer a card at the learner's level while the target scripts have content, choosing each card by priority: placement probes; due reviews, most overdue first; learning items; new items when a batch may open; words from acquired letters; early reviews of the weakest acquired items; as a last resort, the next new item even with the accuracy gate closed. Interleaving and the 70% review share SHALL still apply. Practice SHALL NOT show "nothing due".

#### Scenario: All exercises of the first letters passed
- **WHEN** a learner has acquired the first four letters of every target and none is due for days
- **THEN** Practice offers new letters, words from the acquired letters or early reviews, and never stops

### Requirement: Early reviews
When nothing above them is left, the queue SHALL offer recall cards of the weakest acquired items (lowest retrievability, recent failures first). They SHALL feed spaced repetition and the recall-accuracy gate, so a closed gate reopens by practising. A session SHALL end only at its 80-card cap, after a struggling session's closing run, or when the scripts have no content.

#### Scenario: Gate closed
- **WHEN** recent review accuracy is below 85% and nothing is due
- **THEN** the next cards are early reviews of the weakest known items, not an empty page

### Requirement: Word share
Once a script has at least 3 acquired letters, words spelled only with acquired letters SHALL take up to a quarter of the cards, and up to half for a learner whose word-tier proficiency is above the first words, ahead of ladder cards, shortest first.

#### Scenario: Proficient learner
- **WHEN** a placed learner's word tier is likely to pass short words
- **THEN** about half of their cards are words

### Requirement: Rounds
Practice SHALL run in rounds of 30 cards for adults (12 for children). At the end of a round, or when a session ends, the page SHALL show what was done (cards written, letters learned, words written) and a hand-drawn "another round" box; ticking it SHALL start the next round at once, continuing the session (or a new session when it ended). No conventional button SHALL be used. The card tally SHALL count the round.

#### Scenario: Another round
- **WHEN** a learner finishes a round of 30 cards
- **THEN** the page shows the round's summary and an "another round" box, and ticking it shows the next card

### Requirement: Practice run
A practice run SHALL last from its first card until the learner starts it over, the targets change or the app restarts, its rounds included. It SHALL keep a tally of its cards: script, kind, verdict and pace.

#### Scenario: Rounds in one run
- **WHEN** the learner ticks "another round"
- **THEN** the run goes on with round 2 and its tally keeps the first round's cards

### Requirement: Run start page
The run's first page SHALL list its settings: the scripts it practises (in turn, or the pinned one), where the learner started in each (the "Where do you start?" choice and what placement found), the round length with the round in progress and the cards so far, and how attempts are checked (automatically with its pace, or by the tick).

#### Scenario: Settings shown
- **WHEN** a learner practising Cyrillic and Arabic opens "start"
- **THEN** the page lists both scripts, their starting points, "rounds of 30 cards" and the checking pace

### Requirement: Starting a run over
The run's first page SHALL offer "start this run over", a destructive action under the notepad-shell rule: cross it out, then tick "yes, really". It SHALL begin a new session at round 1 with an empty tally and turn to its first card, keeping learned items, reviews, proficiency and preferences.

#### Scenario: Starting over
- **WHEN** the learner crosses out "start this run over" and ticks "yes, really: start over"
- **THEN** a new run starts at round 1 with 0 cards and the notebook turns to its first card

#### Scenario: Cross-out alone
- **WHEN** the learner only crosses out "start this run over"
- **THEN** the run goes on and the "yes, really" box is shown

### Requirement: Run overview
The run overview SHALL show the run's cards in total, per script and per kind (letters, words, reviews, new letters; a card may count as a letter and a review), each with its accuracy (legible share of checked cards) and pace (median time ÷ expected time).

#### Scenario: Three cards
- **WHEN** three legible cards were written at 0.8× the expected time
- **THEN** the overview reads "round 1 · 3 cards · 100% right · 0.8× the time"

### Requirement: More of a script or kind
Each script and kind row of the overview SHALL have a "more" to circle (or tap) to ask for more of it, and circle again to stop. The choices SHALL take effect from the next card and SHALL be stored per profile (prefs key `practicePreferences`; no record means no preference, so older databases load unchanged).

#### Scenario: More Arabic
- **WHEN** the learner circles "more" beside Arabic
- **THEN** the choice is stored, and the next cards include Arabic more often while due reviews still come first

### Requirement: The card waits
While the run's start page or overview is open (or another section), the active card SHALL keep its ink and an automatic check SHALL wait until the card is shown again.

#### Scenario: Card waits
- **WHEN** the learner writes a letter and turns to "so far" before it is checked
- **THEN** nothing is checked while they are away, and "now" shows the card with the letter still written

### Requirement: Word cards
A word card SHALL ask the learner to write a short word in the target script: the known slot takes its sound in Latin letters and the target slot the word, in a box as wide as the word needs. A new word SHALL be written from its sound and meaning first; a failure SHALL fall back to copying it, then the ordinary ladder. Two legible recalls, at least one interleaved, SHALL acquire a word, which then gets its own reviews.

#### Scenario: Words from known letters
- **WHEN** a Russian learner has acquired м and а
- **THEN** a word card may ask for "mama" = mother, written мама

### Requirement: Word grading
A word SHALL be graded against the font rendering of the whole word, and again in square windows sliding along it at half a window's step after stretching the ink onto the word's extent, so each letter is checked at about the resolution of a single-letter card. It is legible only when the whole and every window are. Its completion SHALL be estimated with the automatic check's word estimator.

#### Scenario: A wrong letter in a word
- **WHEN** the learner writes мина for мама
- **THEN** the word is graded as not legible

### Requirement: Recall from memory
At the recall level (and on probe and word cards at recall) the card SHALL hide the target model, its example word and the style samples until the attempt is checked, showing its name, sound and meaning only. The hidden model SHALL read as a question, not as a missing glyph: a pencilled "?" in the handwriting font, a "write this letter (word) from memory" note and a slot labelled "write it from memory". Cards below recall SHALL always show the target.

#### Scenario: Probe card
- **WHEN** a placement probe card for Ж appears
- **THEN** the card shows a pencilled "?" in place of Ж with its sound and "from memory", and "I don't know this one"

#### Scenario: Demo, trace and copy show the model
- **WHEN** a card is at the demo, trace or copy level
- **THEN** its target glyph is shown on the first card, with no "?"

### Requirement: Giving up on a hidden card
Every card that hides its model (placement probes, probe-first letters, new words, reviews) SHALL offer a handwritten "I don't know this one". It SHALL count as an illegible attempt and move on, so the item comes back at its fallback level with its model shown.

#### Scenario: A new word on its first card
- **WHEN** the word мама is introduced (recall, from its sound "mama" and meaning "mother")
- **THEN** the card shows a pencilled "?", "write this word from memory", "mama" and "= mother", and "I don't know this one"
- **AND** after "I don't know this one" the word's next card is at the copy level, with мама shown

### Requirement: Glyphs drawn once their fonts are there
Native-script text SHALL be drawn in its bundled script font from the first card of a session, on a cold cache too: the script fonts are declared in the app's font manifest, which the web engine downloads before the first frame. Text painted outside the widget tree (the trace model in a writing slot, the grader's reference renderings) SHALL be painted again when the platform reports a font change, so a glyph first drawn with a fallback font is never kept.

#### Scenario: A font arrives late
- **WHEN** a writing slot paints its trace glyph before the glyph's font has loaded, and the font then loads
- **THEN** the trace glyph is painted again in that font, and cached reference renderings are dropped

### Requirement: Prompt stays in the text area
The prompt header (the known glyph or sound, the target glyph or word, their notes and the style samples) SHALL stay within the page's text area, right of the red margin and inside the page, at any size: long words, right-to-left words, wide glyphs and narrow pages shrink to fit on one line instead of wrapping or spilling into the margin. Only the copy-level model sits in the margin on purpose, shrunk to the margin's width.

#### Scenario: Long words in portrait and landscape
- **WHEN** a word card for الاستقلالية, אוניברסיטאות, विश्वविद्यालय or 图书馆管理员 is shown at 390×844, 800×1280 or 1280×720
- **THEN** every line of the prompt holding the word or its sound fits on one line right of the red margin

### Requirement: No item holds up the others

An item failed or skipped three times in a row SHALL be set aside until the next session. An item that is set aside, and any word, SHALL NOT keep new letters from opening, and a session SHALL count as a struggling one only when more than one letter was failed. A sign that cannot stand alone (a vowel point, a nukta) SHALL be asked for on a letter.

#### Scenario: A word that never passes
- **WHEN** every attempt at one word fails
- **THEN** it comes at most three times in the session, and new letters keep opening

### Requirement: Words of separate letters are judged letter by letter

In scripts whose letters do not join in print (Hebrew, printed Cyrillic, Latin) a word SHALL pass when each of its letters passes by itself, whatever their spacing, and small differences in size and height between them. When most letters read well and the word fails, the marks SHALL be on the failing letters only. Hebrew vowel points MAY be left out.

#### Scenario: Wide spacing
- **WHEN** the learner writes ירוק with well-formed letters and wide, uneven gaps
- **THEN** the word is legible

### Requirement: Word box measured in its font
A word's writing box SHALL be as wide as the word measured in its model font (shrunk to the slot), so its trace model and the grader's reference fit inside it.

#### Scenario: A wide word
- **WHEN** a trace card shows विश्वविद्यालय on a phone
- **THEN** the word's box lies inside the slot and the word, in its model font, fits inside the box

### Requirement: Session shape
A session SHALL consist mostly of review items (at least 70% when reviews are available). When accuracy within the session drops below 70%, the session SHALL stop introducing new items and SHALL end on an item the learner is likely to get right.

#### Scenario: Struggling learner
- **WHEN** session accuracy falls to 60% after ten cards
- **THEN** no new glyphs are introduced for the rest of the session and the last card is a well-known glyph

### Requirement: First exercises
This release SHALL provide letter-level practice for every default target script, using starter sets:
- Arabic: the first shape families;
- Russian: print letters;
- hiragana and katakana: the first rows;
- Hebrew: block letters;
- Devanagari: vowels and first consonants;
- Korean: the basic vowels, the first consonants, then the syllable blocks they make;
- Chinese and kanji: basic strokes and starter characters.

#### Scenario: Practice available per script
- **WHEN** the learner pins any one default target script
- **THEN** a session can be started that presents glyphs from that script's starter set

### Requirement: Fluency per tier
For each target script and tier (letters, words, sentences) the app SHALL compute the correct units per minute over the last 20 recall-level attempts, `CUPM = 60 × legible units / Σ T` (units: letters, or characters for Han and kanji), and the relative fluency `F = CUPM / baseline letters per minute`. The sentence-tier (50%) and paragraph-tier (70%) speed unlocks of the mastery-pacing spec SHALL use F, and SHALL count it only while the accuracy over the same window is at least 85%.

#### Scenario: Fast but sloppy
- **WHEN** the last 20 recalls run at 60% of baseline speed but only 80% of them are legible
- **THEN** the sentence tiers stay locked, and the Progress page shows the speed and the accuracy separately

#### Scenario: Fast and accurate
- **WHEN** the last 20 recalls are 90% legible at 55% of baseline speed
- **THEN** the sentence tiers unlock

### Requirement: Error highlight
After a check of a not-legible attempt, the writing slot SHALL mark where it went wrong on the learner's own ink, which stays as written: a translucent neon pink highlighter swash over ink that strays from the model, and dashed red-pen ghost lines where the model has no ink. The marks SHALL be a static layer: an idle page showing them SHALL schedule no frames.

#### Scenario: Wrong shape
- **WHEN** an attempt is graded not legible with stray ink and a missing part
- **THEN** the stray ink is under a pink highlighter and the missing part is a dashed red line where it belongs

#### Scenario: Legible attempt
- **WHEN** an attempt is graded legible
- **THEN** no pink highlighter or red ghost is drawn on it

#### Scenario: Idle with marks
- **WHEN** the marks are shown and nothing moves
- **THEN** no frame is scheduled and nothing repaints

### Requirement: Rejected strokes highlighted
After a check of any attempt of a glyph with reference strokes, the strokes the stroke matcher rejected (wrong direction, no matching stroke) SHALL be under a yellow highlighter swash.

#### Scenario: Reversed stroke
- **WHEN** a legible 十 has its horizontal stroke written right to left
- **THEN** that stroke is under a yellow highlighter

### Requirement: Model on the attempt
After a check, the model SHALL be drawable over the attempt in faint green pen, placed on the learner's ink, so the learner sees what the letter should look like where they wrote it. It SHALL show at once on a not-legible attempt and on request on a legible one; a "compare with model" / "hide model" tick toggles it.

#### Scenario: Not legible
- **WHEN** an attempt is graded not legible
- **THEN** the model is drawn on it in faint green and "hide model" hides it, leaving the error marks

#### Scenario: Legible
- **WHEN** an attempt is graded legible and the learner taps "compare with model"
- **THEN** the model is drawn on it
