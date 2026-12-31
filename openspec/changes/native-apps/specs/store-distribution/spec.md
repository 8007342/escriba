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

### Requirement: The iPad app is built with one command on a Mac
The repository SHALL contain a script, `tool/ios/build.sh`, that can compile the iOS app unsigned, start it on an iPad simulator, install it signed on a connected iPad, and export a signed `.ipa`. It SHALL name the commit, the Flutter version and the Xcode version it builds with, and SHALL say what to do when something is missing.

#### Scenario: A new iPad build months later
- **WHEN** someone runs `tool/ios/build.sh install` on a Mac with Xcode, Flutter, one signing certificate and one connected, unlocked and trusted iPad
- **THEN** the app of the checked-out commit is installed and opened, without editing any project file

#### Scenario: Something is missing
- **WHEN** Xcode, Flutter, the certificate or the iPad is missing
- **THEN** the script stops with a non-zero exit code and names what is missing

#### Scenario: Account details stay out of the repository
- **WHEN** a signed build has finished
- **THEN** no team identifier, account name, email address or device identifier has been written to a tracked file

### Requirement: The identifier of the app is escriba.tlatoani.net
Store builds SHALL use the bundle identifier `escriba.tlatoani.net`, the same as the public address. Builds signed by a team without a paid membership SHALL use `escriba.tlatoani.net.dev`, so that such a team never claims the store identifier.

#### Scenario: Installing with a free team
- **WHEN** `tool/ios/build.sh install` runs with no identifier given
- **THEN** the installed app is `escriba.tlatoani.net.dev` and the project file still says `escriba.tlatoani.net`

### Requirement: An iPad build can match the website
An iPad build meant for comparison SHALL be made from the commit the website serves, with the same Flutter version and the same date and version labels as `scripts/cf-build.sh`.

#### Scenario: Side by side
- **WHEN** a web release is live and its commit is known
- **THEN** the iPad build contains that commit's `lib/` and `assets/` unchanged, and any other difference is listed for the owner

### Requirement: Cloud builds run only on request
Workflows on hosted macOS runners SHALL NOT start on an ordinary push.

#### Scenario: Pushing a work branch
- **WHEN** a commit is pushed to any branch
- **THEN** no macOS runner is started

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
