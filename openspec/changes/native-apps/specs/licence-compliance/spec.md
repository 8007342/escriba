# Spec Delta

## Purpose

Keeps Escriba free software that can lawfully be offered in app stores, and makes every build tell its user what it contains, under which terms, and where the source is.

## ADDED Requirements

### Requirement: One stated licence with a store permission
The repository SHALL state one licence identifier for the project's own work in every place that names a licence, and SHALL carry a written permission from the copyright holders that allows distribution through app stores on condition that the source of the distributed version is public.

#### Scenario: Reading the repository
- **WHEN** someone reads `LICENSE`, the permission file, `README.md`, `package.json` and a content pack
- **THEN** all name the same licence and the README points to the permission

#### Scenario: A contribution from someone else
- **WHEN** a person other than the owner offers a change
- **THEN** the README has told them that contributions are accepted under the project licence with the store permission

### Requirement: Licence and source screen in every build
Every build, web and native, SHALL offer a screen that shows the app's version, its licence and the store permission, the address of the source of exactly that version, the privacy policy link, and the notices of every bundled third-party work.

#### Scenario: Finding the source from the store app
- **WHEN** a learner opens the licence screen in the App Store build
- **THEN** it names GPL-3.0 and the permission and shows an address that leads to the source of that version

#### Scenario: Third-party notices
- **WHEN** the licence screen is opened
- **THEN** it lists each package, each font, KanjiVG, Make Me a Hanzi with the Arphic Public License, and the hanzi-writer port, each with its licence text or address

### Requirement: Every bundled work has a notice
Each file under `assets/` and each third-party source port SHALL be covered by an entry that names the work, its holder and its licence, and a test SHALL fail when an asset has no entry.

#### Scenario: A new data set is added without a notice
- **WHEN** a new folder of reference data is added under `assets/` without a notice entry
- **THEN** the test suite fails and names the folder

### Requirement: No third-party copyleft code in the native binary
The native apps SHALL NOT contain code under the GPL, or under another licence that forbids added restrictions, whose copyright belongs to someone who has not granted the store permission.

#### Scenario: A speech engine under the GPL is proposed
- **WHEN** a change would link espeak-ng or a GPL-licensed Piper engine into the iOS or Android app
- **THEN** the change is refused for native, and system voices or a permissively licensed engine are used instead

### Requirement: Fonts keep to their reserved names
A modified font SHALL NOT carry a reserved font name inside a native app unless its author has permitted that use in writing.

#### Scenario: LXGW WenKai subset in the iPad app
- **WHEN** the native app is built
- **THEN** the bundled subset of LXGW WenKai carries an internal name without the reserved names, or the repository holds the author's written permission

### Requirement: Share-alike data is shipped only on a recorded decision
Third-party data under a share-alike licence SHALL be included in an App Store build only after the owner's decision is recorded with its date, and the app SHALL be able to load such data from outside the bundle without a redesign.

#### Scenario: Before public release on the App Store
- **WHEN** the first public App Store release is prepared
- **THEN** the repository holds the owner's dated decision on KanjiVG and Make Me a Hanzi data and any answers from their maintainers
