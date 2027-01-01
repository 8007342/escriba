# Spec Delta: Practice session

## ADDED Requirements

### Requirement: The letter is repeated, not the word
For an adult in Mix, a letter that has been written from memory and is not being asked because it was missed SHALL be practised inside words while such words exist, a different word each time, and words SHALL stay at most about half of the cards while letters are left to meet. An answer SHALL count for the letter as one written alone does. A letter missed in a word SHALL be asked alone next.

#### Scenario: A letter met yesterday
- **WHEN** a letter has been met and is due another recall, and words of known letters hold it
- **THEN** one of those words is asked, and not one already written today while another is left

#### Scenario: Letters only
- **WHEN** the learner practises letters only
- **THEN** letters are asked alone as before

### Requirement: Words from the first session
Before many words can be written, a word MAY hold one letter that is not known yet, and never more. Such a word SHALL be shown with its model. It SHALL NOT be asked from memory before all its letters are known, and it SHALL NOT count as knowing that letter.

#### Scenario: Two letters begun
- **WHEN** a beginner knows a few letters and no word can be written with them alone
- **THEN** a short word with one further letter comes, to copy

### Requirement: What is due stays due
Variety SHALL only choose among words that serve the same letters. Spaced repetition SHALL decide when a letter or a word is due, and an item that was missed SHALL come back as before.

#### Scenario: A word is due
- **WHEN** the schedule of a word says it is due
- **THEN** it is asked, however often its letters came

### Requirement: Another example
The example word on a letter's card SHALL change from one meeting of the letter to the next when the letter has several.

#### Scenario: Second meeting
- **WHEN** a letter with four examples is shown again
- **THEN** its card shows another example, and the voice says the one shown
