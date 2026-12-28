# Spec Delta

## Purpose

Gets Escriba onto the App Store and Google Play as a free educational app for adults, built and signed in the cloud, with listings and declarations that are true and kept under review in the repository.

## ADDED Requirements

### Requirement: Store builds are made in the cloud without a Mac
The repository SHALL contain workflows that build, sign and upload the iOS app on a hosted macOS runner and the Android app on a hosted Linux runner, using the current stable Flutter and the latest packages.

#### Scenario: Cutting a test build
- **WHEN** the owner starts the iOS workflow by hand
- **THEN** a signed build appears in TestFlight with a build number higher than the last

#### Scenario: Ordinary pushes
- **WHEN** a commit is pushed to `main`
- **THEN** the PWA is deployed as before and no store build is started

### Requirement: Secrets are entered only by the owner
Signing keys and store API keys SHALL exist only as secrets of the build service, entered by the owner, and SHALL NOT appear in the repository, in logs or in messages.

#### Scenario: A workflow log is read
- **WHEN** anyone reads the log of a store build
- **THEN** no key, password or key file content is visible

### Requirement: Listings and declarations are files in the repository
The store name, descriptions, keywords, review notes, screenshots, and the answers given for privacy, age rating, audience, content rating and export compliance SHALL be kept as files and changed by commits.

#### Scenario: Checking what was declared
- **WHEN** someone asks what Escriba told Apple about data collection
- **THEN** the answer is in a file in the repository and matches what the app does

### Requirement: Declarations are true to the app
The stores SHALL be told that the app collects no data, is free, has no purchases and no advertising, and a build SHALL NOT be submitted while any of this is untrue.

#### Scenario: A package that phones home is added
- **WHEN** a dependency that sends data off the device is added
- **THEN** the no-network check fails and the declarations must be revised before a build can be submitted

### Requirement: Presented as a study tool for adults
The listings SHALL present Escriba as an educational app for adults: category Education, not in Apple's Kids Category, Google target audience 18 and over, and no wording or graphics that address children.

#### Scenario: Listing text
- **WHEN** the listing text and screenshots are reviewed before submission
- **THEN** they contain no "for kids" or "for children" wording and show a notebook and real script

### Requirement: A privacy policy both stores can link to
The site SHALL serve a privacy policy page that describes the PWA and the apps, and the app SHALL link to it.

#### Scenario: From the app
- **WHEN** a learner opens the licence screen and taps the privacy policy
- **THEN** the page on the site opens in the system browser and says that nothing is collected

### Requirement: The owner's part is written down in plain language
The change SHALL include a checklist of every step that only the owner can do, in the order to do them, without assuming knowledge of the build.

#### Scenario: The owner starts
- **WHEN** the owner opens `owner-checklist.md`
- **THEN** each step says where to click, what to decide, what to keep secret and what to report back

### Requirement: Outside rules are checked again before each first submission
Before the first submission to each store, the rules recorded in `docs/research/app-stores/` SHALL be read again on the store's own pages and the files corrected, with the date.

#### Scenario: Apple rules read second-hand
- **WHEN** the first App Store submission is prepared
- **THEN** the five pages named in `apple.md` section 12 have been read in a browser and the file says so with a date
