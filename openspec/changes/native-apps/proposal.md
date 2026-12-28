# Proposal: Escriba as a free app on the App Store and Google Play

## Why

Escriba is a web app. On an iPad, where most learners with a pen are, a web app is second class: it must be found in a browser and added to the home screen by hand, its storage can be cleared by the system, and the pen reaches it through the browser. A store app is found by search, keeps its data in the device backup, speaks with the system's offline voices and reads the Apple Pencil's real angle. The owner has an Apple developer membership and wants Escriba published as a free educational app, probably on Google Play too, while the PWA stays exactly as it is.

The research is in `docs/research/app-stores/` (`apple.md`, `google-play.md`, `licensing.md`, `native-port.md`), written 2026-12-28. Three findings shape this change:

1. **The code is nearly ready.** Five files use browser APIs and all five already sit behind conditional exports. One thing fails silently on native: storage falls back to memory, so progress would be lost at every exit.
2. **The licence needs a decision, not a rewrite.** The owner wrote all the code and can permit store distribution. Two bundled data sets (KanjiVG, Make Me a Hanzi) belong to others and carry share-alike terms whose fit with the App Store is uncertain.
3. **No Mac is needed** to build, sign and upload, as long as a team API key can be made in the owner's account. Several steps can only be done by the owner, in a browser and on a real iPad.

## What Changes

- **Native builds from the same code.** Add iOS and Android platform folders. The PWA build, its hosting and its behaviour do not change.
- **Progress that persists and is backed up.** A storage factory for native that writes to the app's own folder, inside the device backup, plus import of a progress file so a learner can move from the PWA.
- **Offline system voices.** A native speech service on the platform's own voices. No voice download and no network request of any kind in the native app.
- **Pen input checked on real hardware.** Pressure, tilt and azimuth come from the engine. Sample rate and hover are measured on an iPad before release, because Flutter's native engine may deliver fewer samples than Safari.
- **Licence made fit for stores.** A written store permission beside GPL-3.0, a licence and source screen in the app, complete notices, a renamed subset of one font, and a rule that no third-party copyleft code enters the native binary.
- **Builds in the cloud.** Workflows that build, sign and upload the iOS app on a rented macOS runner and the Android app on Linux, started by hand or by a version tag.
- **Store listings kept in the repository.** Name, descriptions, screenshots, privacy answers and review notes as files, so they are reviewed like code.
- **A plain checklist for the owner** of what only they can do (`owner-checklist.md`).

## Capabilities

### New Capabilities
- `native-app-shell`: iOS and Android builds of the same app, persistent storage in the device backup, progress import and export, no network use, pen input verified on devices, the PWA unchanged.
- `native-speech`: speech from the system's offline voices behind the existing `SpeechService` interface.
- `licence-compliance`: the store permission, the licence and source screen, notices for every bundled work, and the rules for what may be bundled.
- `store-distribution`: cloud builds with signing, store listings and declarations kept as files, and the split between what the repository does and what the owner does.

### Modified Capabilities
- None. `audio-phonology-tts` and `neural-handwriting-engine` (from `fluid-learning-tts-and-ml`) keep their web behaviour.

## Out of scope

- A real ONNX runtime, Piper voices or any voice download in the native app.
- Home-screen widgets, iCloud sync between devices, Pencil squeeze, haptics. They are ranked in `native-port.md` section 4 for later changes.
- Reminders. Worth doing next; not needed for a first release.
- macOS, Windows and Linux desktop builds.
- Any change to pricing: the app is free, with no purchases and no advertising.

## Impact

- **Code:** new `lib/storage/default_repository_io.dart` and a conditional export; new `lib/audio/speech_native.dart`; `lib/app/platform/save_file_*.dart` gains a native implementation and an import; a licence screen under `lib/notebook/pages/`. New `ios/` and `android/` folders. No change to grading, learning or content code.
- **Packages:** `path_provider`, `idb_sqflite` (with `sqflite`), `flutter_tts`, and one file-sharing package. All permissive. Still no pinned versions.
- **Assets:** the LXGW WenKai subset is rebuilt with another internal name. Licence texts become visible in the app.
- **Build and hosting:** new workflow files. Cloudflare builds of the PWA are untouched. A privacy policy page is added to the site.
- **Licensing:** GPL-3.0 stays. A store permission is added by the copyright holder. An open decision remains for two third-party data sets (`design.md` D3).
- **Privacy:** the native app makes no network request and asks for no permission. Store answers: no data collected.
- **Cost:** Apple membership 99 USD a year (held). Google registration 25 USD once if no usable account exists. Build minutes are free in a public GitHub repository.
- **Time:** about 10 to 14 working days of code and build work. Fixed waits outside the code: Apple review, and 14 days of closed testing with 12 testers if the Google account is new and personal.
