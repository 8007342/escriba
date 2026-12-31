# Spec Delta: Stroke data

## Purpose

Shows stroke order wherever open data exists for it, in the order of the region the learner chose, and never grades an order that no checked source backs.

## ADDED Requirements

### Requirement: Words of square-cell scripts show stroke order
A Chinese or Japanese word card SHALL offer stroke order for the whole word, one character after another in reading order, each character in its own cell, with stroke numbers starting again in each character. If any character of the word has no stroke data the word SHALL show no stroke order.

#### Scenario: A two-character word
- **WHEN** the strokes of 學生 are shown
- **THEN** 21 strokes are drawn, the first 16 in the left cell

#### Scenario: A character without data
- **WHEN** a word contains a character with no stroke file
- **THEN** no stroke order is shown for that word

### Requirement: Word demos change no verdict
Showing the stroke order of a word SHALL NOT change how the word is graded.

#### Scenario: With and without the demo
- **WHEN** the same ink is graded for a word once with its demo loaded and once without
- **THEN** both verdicts are the same

### Requirement: Small kana have strokes
The small kana ゃ ゅ ょ ャ ュ ョ SHALL have stroke references, so that every taught Japanese word can show its strokes.

#### Scenario: A word with a small kana
- **WHEN** the strokes of きょう are asked
- **THEN** all three characters are drawn

### Requirement: Traditional Chinese follows the Taiwan order
On the Traditional track 我, 國 and 學 SHALL be shown in the Taiwan stroke order, and both that order and the mainland order SHALL be accepted, in single characters and in words.

#### Scenario: The mainland order of 我
- **WHEN** a learner on the Traditional track writes 我 with the dot last
- **THEN** no stroke-order note is given

### Requirement: Hebrew block letters show a beta order
Hebrew block letters SHALL show the one open stroke order with the beta mark. That order SHALL never be graded and SHALL never change a verdict or a note.

#### Scenario: Another order
- **WHEN** a learner writes ק head first while the demo shows the leg first
- **THEN** the attempt is judged on its shape only

### Requirement: A track offers only its own script
A Chinese track SHALL offer only words written in that track's script, and a Japanese character without a Japanese stroke file SHALL show no stroke order rather than a Chinese one.

#### Scenario: Simplified
- **WHEN** the Simplified track builds its words
- **THEN** 門口 is not among them and 门口 is

### Requirement: Changed open data says so
Every stroke file derived from data under the Arphic Public License SHALL carry a note of when and how it was changed, and every bundled set SHALL keep its source's notice.

#### Scenario: The Hebrew set
- **WHEN** the Hebrew stroke files are bundled
- **THEN** the MIT notice of their source is bundled beside them
