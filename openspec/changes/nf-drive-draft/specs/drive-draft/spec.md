# Spec Delta: Drive draft

## Purpose

Tells learners that keeping progress in their own Google Drive is planned, without doing anything yet.

## ADDED Requirements

### Requirement: A draft row for Google Drive
The Settings page SHALL show, for adult profiles, a row "Keep my progress in Google Drive" marked as coming soon. A tap on it SHALL do nothing.

#### Scenario: Tapping it
- **WHEN** an adult taps the row
- **THEN** nothing happens and nothing is sent

### Requirement: No sign-in code ships with the draft
The app SHALL contain no sign-in code, no Google script or address, and no client secret while the row is a draft.

#### Scenario: The build is searched
- **WHEN** the sources are searched for Google sign-in addresses or a client secret
- **THEN** none is found
