## ADDED Requirements

### Requirement: What was shown outlasts changes
The deck SHALL remember which gaps and sentences were shown, and when, across restarts, changes of topics and languages, and app updates that add sentences.

#### Scenario: Another topic and back
- **WHEN** a learner writes some scribbles of one topic, picks another, and comes back
- **THEN** none of the sentences shown comes again while others are left

### Requirement: The same sentence rests
A sentence with another of its words missing SHALL count as shown, and come back only after other sentences and some days, while there are others.

#### Scenario: Two gaps in one sentence
- **WHEN** ten sentences with two gaps each are there
- **THEN** ten different sentences come first, and days later the same ten with the other gap

### Requirement: Neighbours before repeats
When a picked topic has run out, the deck SHALL show sentences of its neighbours, then of any topic, before one shown in the last days.

#### Scenario: A small topic
- **WHEN** all sentences of the picked topic were shown today
- **THEN** sentences of neighbouring topics follow
