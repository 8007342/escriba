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

#### Scenario: Seven targets selected
- **WHEN** a session presents eight cards with seven targets selected
- **THEN** no target script appears on more than two consecutive cards

#### Scenario: Fresh learner with seven targets
- **WHEN** a new adult learner with seven targets starts the first session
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
After each submitted attempt the card SHALL show the legibility verdict, at most two improvement hints, the model overlaid on the attempt, and the attempt's time compared with the learner's expected time. Slow but correct attempts SHALL be presented as correct.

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
- Chinese and kanji: basic strokes and starter characters.

#### Scenario: Practice available per script
- **WHEN** the learner pins any one default target script
- **THEN** a session can be started that presents glyphs from that script's starter set
