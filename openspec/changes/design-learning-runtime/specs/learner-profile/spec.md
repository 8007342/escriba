# Spec Delta

## Purpose

Keeps everything about a learner on their own device: language and script choices, baseline, progress, attempts and preference models. It works with no account and no network, and data is exported only when the learner asks.

## ADDED Requirements

### Requirement: Local-only persistence
Profile settings, mastery state, schedules, attempts (with raw ink) and preference weights SHALL be stored locally in browser storage that persists across sessions (IndexedDB). No network request SHALL be needed to read or write them.

#### Scenario: Reload keeps progress
- **WHEN** the learner closes and reopens the app
- **THEN** their selected languages, baseline and mastery states are unchanged

### Requirement: No data leaves the device by default
The app SHALL NOT transmit attempts, ink or progress to any server unless the learner explicitly exports them.

#### Scenario: Normal use
- **WHEN** the learner practises for a whole session
- **THEN** no request carrying learner data is made to any remote host

### Requirement: Export and reset
The learner SHALL be able to export their profile and attempts as a file and to erase all local data, after a confirmation step built into the page.

#### Scenario: Erase
- **WHEN** the learner confirms "Erase all my data" in Settings
- **THEN** all stored data is removed, proficiency records included, and the app returns to first-run defaults

#### Scenario: Placed again after an erase
- **WHEN** the learner practises again after erasing their data
- **THEN** Practice places them again in each target script (mastery-pacing "Placement")

### Requirement: Proficiency records
The per-script proficiency estimate (θ, word offset, attempt count, self-report, placement time and level, lapses of placed items) SHALL be stored locally next to the item states. Records stored by an older version without it SHALL keep working: a script with practice but no record SHALL get one derived from its item states, with no placement.

#### Scenario: Upgrade without records
- **WHEN** a learner who practised before this version opens Practice
- **THEN** they continue where they were, without a self-report page or probe

### Requirement: Profile type
The profile SHALL record whether the learner is an adult or a child (age band). Pacing limits SHALL follow the profile type. Adult is the default in this release.

#### Scenario: Default profile
- **WHEN** a new profile is created
- **THEN** its type is adult, with a limit of 4 new items per session

### Requirement: Versioned storage schema
Stored data SHALL carry a schema version, and the app SHALL migrate older versions forward without data loss.

#### Scenario: Upgrade
- **WHEN** an app update changes the storage schema
- **THEN** existing progress is migrated and remains visible

### Requirement: Checking settings
Settings SHALL offer "check automatically" (on by default) and a checking pace of quick, normal or patient, which scales every automatic-check wait by 0.7, 1.0 or 1.5. The pace SHALL default to quick for adults and patient for children. Both SHALL be stored in the profile with the other settings only once the learner changes them, so a profile that never chose follows the defaults (existing profiles included).

#### Scenario: Quick pace
- **WHEN** the learner chooses the quick pace
- **THEN** every automatic-check wait is 0.7 of its normal length, and the choice survives a reload

#### Scenario: Default pace
- **WHEN** an adult profile, new or existing, has never chosen a pace
- **THEN** automatic checks use the quick pace

#### Scenario: Child profile
- **WHEN** a child profile has not chosen a pace
- **THEN** automatic checks use the patient pace
