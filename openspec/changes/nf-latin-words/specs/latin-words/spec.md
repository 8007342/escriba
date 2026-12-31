# Spec Delta: Latin words

## Purpose

Accepts a Latin word written in print or joined up when it is the word asked, on the device, without making anyone download what they do not need.

## ADDED Requirements

### Requirement: A Latin word is checked against its near misses
A word of a Latin track SHALL be right when a recogniser running on the device scores the asked word within a fixed margin of the best word that differs from it by one letter. The recogniser SHALL NOT be used to read freely what was written.

#### Scenario: A joined word
- **WHEN** a learner writes "casa" joined up and the recogniser is ready
- **THEN** the answer is right

#### Scenario: One letter off
- **WHEN** a learner writes "cosa" where "casa" was asked
- **THEN** the answer is not legible and the second letter is marked

### Requirement: Bars before it ships
The word check SHALL be switched on only while, on the project's test ink, it accepts at least 90% of right words written in separate real letters and 94% of simulated joined ones, accepts at most 5% of words with one look-alike letter wrong and 1% with one random letter wrong, and takes at most 40 ms a word at the median in the test browser. Otherwise it SHALL stay off and the fallback SHALL apply.

#### Scenario: A bar fails
- **WHEN** the measured acceptance of right words is below the bar
- **THEN** nothing is fetched and words are judged by the fallback

### Requirement: Fetched once by those who need it
The recogniser SHALL be fetched from the app's own site, in the background, only for a learner whose Latin track has words open, and SHALL be kept on the device for offline use. A learner of other scripts SHALL never fetch it. No handwriting SHALL be sent.

#### Scenario: A learner of Arabic
- **WHEN** a learner practises only Arabic
- **THEN** the recogniser is never requested

#### Scenario: Offline later
- **WHEN** a learner of French who fetched it once starts the app without a network
- **THEN** joined words are checked

### Requirement: Before the recogniser arrives
Until the recogniser is ready, a Latin word written in separate letters SHALL be judged letter by letter, and a word written joined up SHALL get a neutral answer: the model is shown over the ink for comparison and nothing is counted as right or wrong. The neutral answer SHALL NOT occur once the recogniser is ready.

#### Scenario: Joined, before arrival
- **WHEN** a learner writes a joined word while the recogniser is still being fetched
- **THEN** the card says joined writing is compared with the model, and no progress is gained or lost

### Requirement: If it never arrives
When fetching fails the app SHALL try again later without telling the learner more than one line on the Settings page, and practice SHALL go on with the fallback.

#### Scenario: No network for a week
- **WHEN** the fetch keeps failing
- **THEN** letters and separately written words are still judged and no error is shown on the card
