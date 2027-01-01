# Spec delta: audio-phonology-tts

## ADDED Requirements

### Requirement: The voice is dependable
Speech SHALL either be heard or end within a few seconds, whatever the browser's synthesizer does, and SHALL never leave the next word unspoken.

#### Scenario: A stuck synthesizer
- **WHEN** a word does not start
- **THEN** it is tried again, then with another voice of the language, and speaking ends

### Requirement: The right voice
A text SHALL only be read by a voice of its language, the region asked for first, then by quality. Joke voices SHALL never be used. A voice that speaks on a server SHALL only be used when neither the device nor a downloaded voice can read the text, and SHALL only be sent the app's own lesson text, never what the learner wrote or named. Settings SHALL say so.

#### Scenario: Only a server's voice
- **WHEN** the only voice of the language works on a server and there is a network
- **THEN** it reads the lesson text, and a voice for the device is still offered where one exists

### Requirement: Credits
The app SHALL name every downloadable voice, and the software that runs it, with author, licence and source under "Thanks to" in Settings, and the site SHALL carry their licence texts.

#### Scenario: A CC BY voice
- **WHEN** a voice is listed for download
- **THEN** its credit is in Settings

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
