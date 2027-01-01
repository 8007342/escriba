# Spec Delta: Word strokes

## Purpose

Shows how a whole word is written, stroke by stroke, over the grey word.

## ADDED Requirements

### Requirement: Whole words show their stroke order
A word card in print SHALL offer the strokes of the whole word, letter after letter in writing order, each letter where the model font draws it in that word.

#### Scenario: A Latin word
- **WHEN** the strokes of "vitamin" are shown
- **THEN** its seven letters are drawn from left to right on the grey word

#### Scenario: A Hebrew word
- **WHEN** the strokes of a Hebrew word are shown
- **THEN** its rightmost letter is drawn first

### Requirement: No partial words
A word with any letter, sign or joined form without strokes SHALL show no stroke order.

#### Scenario: A pointed Hebrew word
- **WHEN** a word carries vowel points, for which there are no strokes
- **THEN** the card offers no stroke order

### Requirement: Joined scripts are written as joined
Arabic words SHALL be drawn piece by piece in one line each, then the late strokes, the dots and the hamza. Devanagari words SHALL be drawn letter by letter without the headline, and the headline at the end of the word.

#### Scenario: A headline once
- **WHEN** the strokes of घर are shown
- **THEN** one headline is drawn, as the last stroke

### Requirement: Word strokes are shown, never judged
The strokes shown for a word SHALL NOT reach the grader or the automatic check.

#### Scenario: A Hangul word
- **WHEN** a word holds a syllable that has strokes for words only
- **THEN** its order is not judged

### Requirement: Long words stay readable
The strokes of a word SHALL take at most 12 seconds, and a finished letter SHALL step back behind the one being written.

#### Scenario: Reading the next letter
- **WHEN** the second letter of a word is being drawn
- **THEN** the first is lighter and has no numbers

### Requirement: Strokes on a Scribble
On a Scribble the strokes of the answer SHALL come by themselves in the writing box, later than on a practice card, SHALL go when the pen comes down, and SHALL count as help. A page left alone SHALL draw no frames once they are done.

#### Scenario: Waiting
- **WHEN** the learner writes nothing on a Scribble
- **THEN** the model appears, and after a longer wait than on a card its strokes are drawn

#### Scenario: Writing
- **WHEN** the pen comes down while the strokes are drawn
- **THEN** they go and the answer is recorded as written with their help
