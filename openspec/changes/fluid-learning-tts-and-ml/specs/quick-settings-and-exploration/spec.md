# Spec Delta: Quick Settings Sticky Note & Exploratory Notebook Polish

## Purpose

Keeps learners in writing flow when adjusting audio, pace, or focus via a tactile Quick Settings sticky note that unrolls half the notepad, fixes portrait layout collisions, and makes the Alphabets grid interactive.

## ADDED Requirements

### Requirement: Top sticky-note Quick Settings with half-unrolled notepad transition
The Practice notebook SHALL include a **Quick Settings** sticky note on its top edge. Tapping it SHALL animate the top half of the notepad sheets lifting/unrolling upward to reveal a compact ruled Quick Settings sheet while preserving active ink and pausing automatic check and auto-advance. The transition SHALL settle to zero idle frames once open or closed.

#### Scenario: Opening Quick Settings preserves active ink and pauses auto-check
- **WHEN** a learner has drawn half a letter on Practice and taps the top Quick Settings sticky note
- **THEN** the top half of the notepad unrolls to show Quick Settings, auto-check pauses, and closing returns to the card with ink intact

### Requirement: Quick Settings instant controls and script pinning
The Quick Settings sheet SHALL expose instant controls for TTS mute, word auto-pronounce, single-letter audio mode (`rotating words` / `letter sound` / `off`), speech rate, auto-advance, auto-check, check pace (`quick` / `normal` / `patient`), touch writing, calligraphy tips, and **Pin script** (wired to `PracticeController.pin`).

#### Scenario: Pinning a script from Quick Settings
- **WHEN** a learner circles "Arabic" under Pin script in Quick Settings and closes the sheet
- **THEN** subsequent Practice cards focus exclusively on Arabic until unpinned

### Requirement: Interactive Alphabets reference grid
Every glyph cell on `AlphabetsPage` SHALL be tappable, expanding an inline ruled detail strip showing sound/IPA, rotating sample words with tap-to-speak audio, stroke-order animation (where available), unlocked forms/etymology, and a `"practice this"` jump.

#### Scenario: Tapping a letter on AlphabetsPage
- **WHEN** a learner taps Arabic ب on `AlphabetsPage`
- **THEN** the page plays ب's audio, displays its positional forms and sample words, and offers a one-tap `"practice this"` jump

### Requirement: Portrait prompt layout hygiene and multi-hand visual invariance
Portrait Practice layouts (`390×844` and `800×1280`) SHALL render known and target prompts without text wrapping collisions or overlap into writing boxes. On mastered and fluent cards, prompts MAY passively alternate among bundled readable script fonts to build visual invariance without altering the learner's chosen grading hand.

#### Scenario: Long word on phone portrait does not collide
- **WHEN** a word card such as Arabic بيت or a 7-letter Russian word renders at `390×844`
- **THEN** prompt text, gloss, and writing slot headers do not overlap or clip into the writing box
