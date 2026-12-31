# Spec delta: audio-phonology-tts

## ADDED Requirements

### Requirement: The voice is dependable
Speech SHALL either be heard or end within a few seconds, whatever the browser's synthesizer does, and SHALL never leave the next word unspoken.

#### Scenario: A stuck synthesizer
- **WHEN** a word does not start
- **THEN** it is tried again, then with another voice of the language, and speaking ends

### Requirement: The right voice
A text SHALL only be read by a voice of its language, the region asked for first, then by quality. Joke voices SHALL never be used. The text SHALL never leave the device.

#### Scenario: Only a server's voice
- **WHEN** the only voice of the language works on a server
- **THEN** nothing is sent and nothing is spoken

### Requirement: The word being spoken
While speech is heard, `spokenRange` SHALL name the word as offsets into the request's text, only moving forwards, marked uncertain when worked out from time, and SHALL be null when speech ends, is cancelled or fails.

#### Scenario: No word events
- **WHEN** the voice reports no usable boundaries
- **THEN** the word is estimated and marked uncertain

### Requirement: Better voices by themselves
Voices for the languages being learned SHALL be downloaded without asking only where the browser reports Wi-Fi or a cable and data saving is off. Where it does not report the connection they SHALL be offered with one tap. On a mobile connection nothing SHALL be fetched. Only voices whose licence allows the use SHALL be listed.

#### Scenario: Safari
- **WHEN** the browser does not tell the connection
- **THEN** nothing is fetched until the learner taps the offer
