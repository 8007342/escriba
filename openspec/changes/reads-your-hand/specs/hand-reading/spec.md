# Spec Delta: Hand reading

## Purpose

Fits letters, pace and words to one learner from the way they write, without asking them anything.

## ADDED Requirements

### Requirement: Nothing is asked or measured first
The app SHALL NOT ask what a learner knows, SHALL NOT time them on letters before practice, and SHALL NOT offer import or export. The first page of Practice SHALL be a card to write.

#### Scenario: First visit
- **WHEN** a new learner opens Practice
- **THEN** a letter to write is shown, with no measuring, no choice of level and no "I don't know this one"

### Requirement: A new script opens with a letter shown
For an adult, a script with no progress SHALL open with a letter over its model. A Latin track SHALL open with the silent probe when the learner understands a language written in Latin letters. This replaces "A new script asks first" of `level-and-pace`.

#### Scenario: Someone who writes the script
- **WHEN** a learner writes the first letters of a new script at ease and promptly
- **THEN** within six cards letters further on are asked from memory

#### Scenario: Someone who does not
- **WHEN** a learner writes the first letters slowly and waits for each model
- **THEN** no probe starts and the letters are taught in turn

### Requirement: The model fades in for who waits
A letter or word asked from memory SHALL show its model when the learner has not begun after about three times their usual start, at least 2.2 and at most 7 seconds. An answer written after that SHALL NOT count as a recall or as a miss in any gate, and the item SHALL be taught.

#### Scenario: A learner who takes their time
- **WHEN** a learner who usually begins after 1.8 seconds is asked a letter
- **THEN** the model waits more than 4 seconds

#### Scenario: Begun in time
- **WHEN** the pen touches the page before the model fades in
- **THEN** the model stays away

### Requirement: The model of the learner stays on the device
The app SHALL learn from each letter how likely letters come from memory for this learner, SHALL store it on the device only, and SHALL start afresh when it is unreadable or erased.

#### Scenario: Next visit
- **WHEN** the learner comes back the next day
- **THEN** what was learned about their writing is used from the first card

### Requirement: Stubborn letters return little by little
A letter missed or waited for twice while it is learned SHALL come back after 4 to 16 cards and SHALL NOT hold a place of new letters, unless more than three are stubborn. A new letter easily taken for it SHALL wait.

#### Scenario: One hard letter
- **WHEN** a learner waits for the same letter again and again
- **THEN** new letters keep coming, and the letter returns at least four cards apart

### Requirement: Words already understood come early
The app SHALL find by itself which words sound like the word for the same thing in a language the learner understands, SHALL prefer such words, and SHALL choose among the next five letters one that opens such a word.

#### Scenario: Music
- **WHEN** a learner who understands Spanish learns Russian
- **THEN** музыка counts as understood

#### Scenario: Between two new alphabets
- **WHEN** a learner who understands Arabic learns Hebrew
- **THEN** סוכר counts as understood

### Requirement: The pace is found out by writing
Expected times SHALL follow the letters the learner knows well, and one odd letter SHALL move them by less than 35%. Settings SHALL tell the pace and offer no measuring.

#### Scenario: Settings
- **WHEN** the learner opens Settings
- **THEN** their pace is told in letters per minute

### Requirement: Children keep their path
For a child, letters SHALL follow the guided path as before; only the pace and the wait before the model SHALL adapt.

#### Scenario: A child
- **WHEN** a child opens a new script
- **THEN** the first card is a trace and no probe starts
