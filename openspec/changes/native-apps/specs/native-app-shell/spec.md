# Spec Delta

## Purpose

Lets the same Escriba run as an installed iOS and Android app that keeps a learner's progress, needs no network and treats the pen at least as well as the browser does, while the PWA stays as it is.

## ADDED Requirements

### Requirement: One codebase for web, iOS and Android
The iOS and Android apps SHALL be built from the same `lib/` as the PWA. Platform-specific code SHALL sit behind conditional exports with a stub, and the cores for content, learning and grading SHALL stay free of platform imports.

#### Scenario: The PWA is unchanged
- **WHEN** the native platform folders and implementations are added
- **THEN** `flutter build web` succeeds and the PWA's storage, speech and install behaviour are the same as before

#### Scenario: Core code has no platform import
- **WHEN** the test suite runs on the Dart VM
- **THEN** every test of content, learning and grading passes without a browser or a device

### Requirement: Progress persists on native
On iOS and Android the app SHALL store the profile, item states, preferences and attempts in a database file in the app's own storage, and SHALL find them again after the app is closed and the device restarted.

#### Scenario: Close and reopen
- **WHEN** a learner completes a session, force-closes the app and opens it again
- **THEN** the same items are due and the same statistics are shown

#### Scenario: Storage cannot be opened
- **WHEN** the database cannot be opened on a device
- **THEN** the app says that progress is not being saved and does not report the session as saved

### Requirement: Progress is part of the device backup
The database of profile, item states and preferences SHALL live where the platform's own backup includes it, and its size SHALL stay under the platform's backup limit.

#### Scenario: Long use on Android
- **WHEN** a learner has stored a very large number of attempts
- **THEN** the backed-up data stays under 25 MB and the profile and item states are still restored on a new device

### Requirement: Progress can move between the PWA and the apps
Every build SHALL be able to export progress to a file and import progress from such a file.

#### Scenario: From the PWA to the iPad app
- **WHEN** a learner exports progress in the PWA and imports that file in the iPad app
- **THEN** the app shows the same scripts, mastered items and due cards

### Requirement: The native apps use no network and ask for no permission
The iOS and Android apps SHALL make no network request and SHALL request no system permission at first release.

#### Scenario: Release manifest
- **WHEN** the Android release build is inspected in CI
- **THEN** it declares no `INTERNET` permission, and the build fails if it does

#### Scenario: Aeroplane mode from first launch
- **WHEN** the app is installed and first opened with all radios off
- **THEN** every script can be practised, graded and heard where the system has a voice

### Requirement: Pen input is at least as good as in the browser
On native the ink pipeline SHALL record pressure, tilt and azimuth as the engine reports them, and a release SHALL NOT ship while its pen sample rate or kinematic scores are worse than the PWA's on the same device beyond the agreed tolerance.

#### Scenario: Measured on an iPad
- **WHEN** the device checklist is run with an Apple Pencil on a ProMotion iPad
- **THEN** pressure varies, tilt and azimuth are present, and the sample rate is recorded and compared with the gate

#### Scenario: A hovering Pencil reported as a mouse
- **WHEN** iOS reports Pencil hover as a mouse pointer
- **THEN** no ink is drawn, finger writing is not muted and the next Pencil stroke is recorded as pen

### Requirement: Web-only controls are hidden on native
Controls that only make sense in a browser SHALL NOT appear in the native apps.

#### Scenario: Settings on the iPad app
- **WHEN** a learner opens settings and quick settings in the iPad app
- **THEN** there is no "install app" button and no voice download or voice tier control
