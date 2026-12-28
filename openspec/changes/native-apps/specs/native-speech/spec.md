# Spec Delta

## Purpose

Gives the native apps sound from the first launch, offline, by speaking with the voices the device already has.

## ADDED Requirements

### Requirement: System voices behind the existing speech interface
On iOS and Android the app SHALL implement `SpeechService` with the platform's own speech synthesis, and the scheduler, the quick settings and the practice flow SHALL use it without platform-specific code.

#### Scenario: A word card on the iPad
- **WHEN** a learner completes an Arabic word card with auto-pronounce on
- **THEN** the word is spoken by a system Arabic voice and the card advances after the speech ends

#### Scenario: Interrupting speech
- **WHEN** the learner starts writing while a word is being spoken
- **THEN** the speech stops at once and no queued speech plays later

### Requirement: Offline voices only, and silence when there is none
The native speech service SHALL use only voices that work without a network, SHALL NOT download voices, and SHALL report a locale without such a voice as having no voice.

#### Scenario: Language without a system voice
- **WHEN** the device has no offline voice for Hebrew
- **THEN** Hebrew cards show the existing "no voice" state, nothing is spoken in another language's voice, and practice continues

#### Scenario: Android voice that needs the network
- **WHEN** the only Hindi voice on an Android device is marked as needing the network
- **THEN** it is not used

### Requirement: The web speech service is unchanged
Adding the native service SHALL NOT change how the PWA speaks.

#### Scenario: PWA after the change
- **WHEN** the PWA runs in Safari on an iPad
- **THEN** it speaks through the browser as before, with the same gesture unlock and the same fade on cancel
