# Design: Escriba as a free app on the App Store and Google Play

## Context

Builds on `design-learning-runtime` and `fluid-learning-tts-and-ml`. Research and sources: `docs/research/app-stores/`. Every outside fact there carries the date 2026-12-28 and a mark for how far it was checked. Apple's own pages could not be opened from the forge that day, so the Apple rules must be read again in a browser before the first submission (`apple.md` section 12).

Constraints that stay:

- Free, GPL-3.0, no accounts, no advertising, no purchases.
- All grading and all learner data on the device.
- The PWA keeps working exactly as today, from the same `lib/`.
- No pinned versions and no lock file. Every build takes the current stable Flutter and the latest packages.
- Pure-Dart cores stay testable on the Dart VM. Platform code sits behind interfaces with stubs.
- Zero idle frames.

## Goals

- One codebase, three outputs: web, iOS, Android.
- A learner on a store app never loses progress and never needs a network.
- Nothing is shipped whose licence the owner cannot stand behind.
- The owner can release from a browser and an iPad, without a Mac.

## Non-goals

- Feature differences between the PWA and the store apps beyond what the platform gives for free.
- Native code written by hand (Swift, Kotlin) in the first release.

## Decisions

### D1. Platform folders are added to this project; nothing is forked
`flutter create --platforms=ios,android .` adds `ios/` and `android/`. `lib/` stays one tree. Platform differences stay in the existing pattern: `export 'x_stub.dart' if (dart.library.js_interop) 'x_web.dart';`, extended with `if (dart.library.io) 'x_io.dart'` where a native implementation exists.

- *Why:* five seams already use this pattern, and the VM test suite proves the rest is portable.
- *Alternative rejected:* a separate native project or a web view around the PWA. The first doubles the work; the second is what review guideline 4.2 refuses and gives no native benefit.

### D2. Native storage: the same `IdbRepository` on a SQLite-backed factory
`createDefaultRepository` moves behind a conditional export. On native it builds `IdbRepository(getIdbFactorySqflite(...))` from `idb_sqflite`, with the database in sqflite's own folder, which the device backup includes (Documents on iOS, databases on Android). `path_provider` is not needed.

- *Why:* `IdbRepository` and its migrations are reused unchanged; idb_shim's own page recommends the sqflite factory for mobile.
- *Alternative:* idb_shim's sembast file factory, which needs no new package but keeps the whole database in memory and is described as "fine for tools and tests". Kept as the fallback if `idb_sqflite` gives trouble.
- `openRepository` must report "not persistent" truthfully on native. A test opens, writes, closes, reopens and reads.
- Attempt history holds packed strokes and can grow. Android's backup holds 25 MB per app. The profile, item states and preferences stay small; attempt history is capped or kept in a second database outside the backup.
- **Moving from the PWA:** the browser's database cannot be read by the app. The existing export file is the bridge, so the native app gets "import progress" as well as "export progress".

### D3. Licence: GPL-3.0 with a store permission; third-party share-alike data is an owner decision
- The copyright holder adds an additional permission under section 7 of GPL-3.0 that allows distribution through app stores, on condition that the source of the exact version stays public (`licensing.md` section 3, way B, with a draft text). The owner may choose another way; this design assumes B.
- The owner also settles `GPL-3.0-only` against `GPL-3.0-or-later`, which the repository states inconsistently today.
- The app gets a licence and source screen (D8).
- **Open decision, owner's:** KanjiVG (CC BY-SA 3.0) and Make Me a Hanzi (Arphic Public License) are bundled data owned by others, and their terms forbid added restrictions. Whether App Store distribution breaks them is uncertain (`licensing.md` section 5). The default in this plan: ship them with full notices for TestFlight, write to both upstream projects at once, and decide before public release between shipping as is and fetching the two data sets on first use on iOS. The code keeps the reference loader behind its existing `RefFinder` so that either choice is a configuration, not a redesign.
- **Rule:** no third-party GPL, LGPL-with-static-linking or share-alike *code* enters the native binary. In particular no espeak-ng and no `piper1-gpl`. Every new package or data set gets a licence line in the notices before it merges.

### D4. Speech on native: system voices only
`speech_native.dart` implements `SpeechService` on a small method channel of our own: `ios/Runner/SpeechChannel.swift` (AVSpeechSynthesizer) on iOS, TextToSpeech on Android later. `flutter_tts` 4.2.5 was looked at and not taken: it has no Swift package, so it would bring CocoaPods into the build, and its end and cancel events do not say which word they belong to. `voiceStatus` reports "ready" when the system has a voice for the locale and "none" otherwise. `upgradeVoice` returns false. On Android only voices that do not need the network are used.

- *Why:* offline at once, nothing to download, nothing to license, and no network request, which keeps the privacy answers at "no data collected".
- *Alternative rejected for now:* a bundled neural voice engine. Size, licences per voice, and the App Store licence rule (D3) all speak against it.
- `speech_web.dart` is not touched. The quick-settings controls for voice tier are hidden on native.

### D5. Handwriting recogniser on native: the pure-Dart one
The stub already returns `LocalNeuralRecognizer`. No ONNX runtime is loaded on the web today either, so this is parity. No package is added.

### D6. No network, no permissions
The native app declares no network permission on Android and makes no request on either platform. It asks for no permission at first release. A test in CI fails the build if the Android manifest of the release build contains `INTERNET`, and a review of the dependency list guards iOS.

- *Why:* it makes the privacy label, the data safety form, the export compliance answer and the age rating trivially true and easy to keep true.

### D7. Pen input: measure before release, add a plugin only if the numbers ask for it
Tilt, azimuth and pressure come from the engine. Two known gaps are checked on an iPad with a Pencil: the sample rate (the engine may not pass coalesced touches) and hover (reported as a mouse, flutter/flutter#195249).

- Gate: if native ink arrives below 200 Hz on a ProMotion iPad, or kinematic scores for the same writing differ from Safari beyond the test tolerance, a spike with the `stylet` plugin follows before public release. Otherwise the first release ships on core pointer events.
- Hover of kind `mouse` on iOS must never ink, never mute finger writing and never count as a mouse device.

### D8. Licence and source screen, also in the PWA
A page reachable from settings shows: the name and version, the licence and the store permission, where the source of this exact version is, the privacy policy link, and every notice. Package notices come from Flutter's `LicenseRegistry`; fonts, stroke data, models and the hanzi-writer port are added with `LicenseRegistry.addLicense`. The existing attribution footnotes are generated from the same list.

### D9. Builds: GitHub Actions, started by hand or by a tag
- iOS: a macOS runner with the Xcode 27 image, current stable Flutter, fastlane with an App Store Connect team API key. The distribution private key is made once on Linux and kept as a secret, so certificates and profiles can be fetched or made on any run. Upload goes to TestFlight.
- Android: a Linux runner, `flutter build appbundle`, signed with an upload key kept as a secret, uploaded to the internal or closed track.
- Triggers: `workflow_dispatch` and tags `v*`. A push to `main` keeps deploying only the PWA.
- Version name from `pubspec.yaml`; build number from the run number, so it always rises.
- *Why GitHub:* standard macOS runners are free for public repositories. *Fallback:* Codemagic's 250 free minutes if the repository is private or the runner image lags.
- *Not Xcode Cloud:* its first workflow must be made in Xcode on a Mac.
- Secrets are entered by the owner only. No secret is written into the repository, a log or a chat.
- **Since 2026-12-31 the owner's Mac is the everyday build machine** and the cloud is the fallback. `tool/ios/build.sh` builds, installs and exports; an unsigned build was shown to work on GitHub, but its workflow is not kept, since the owner allows only `release.yml`. *Why:* the Mac needs well under a minute and has no queue, while GitHub's macOS machines took 5 to 10 minutes to arrive and `xcode-27` ones did not arrive at all (`docs/ios-build.md`). The goal of a release without a Mac stays; signing and uploading from GitHub are still to be shown.

### D10. Store listings and declarations live in the repository
`store/` holds, per store and language: name, subtitle, short and long description, keywords, release notes, review notes, the privacy answers and the age-rating answers as text, and the screenshots. Screenshots are produced by the existing `tool/ux_shots` at the store sizes.

- Audience: adults. Apple: category Education, not the Kids Category, no "for kids" wording. Google: target audience 18 and over, so the Families policy does not apply; listing graphics show a notebook and real script, no cartoon characters.
- A privacy policy page is added to the site (`web/privacy.html`) and linked from the app and both listings. It covers the PWA and the apps.

### D11. Devices
iPad is the main target. The layouts already handle phone portrait, so the iOS app is universal and the Android app runs on phones and tablets. If phone layout problems delay the release, iOS ships iPad-only first and gains iPhone later (adding is allowed, removing is not).

Minimum versions are Flutter's own: iOS 15, Android API 24.

### D12. Order: paperwork with fixed waits first
1. Owner decisions and account checks (they can block everything).
2. Licence work and the licence screen (also improves the PWA).
3. Native shell, storage, speech.
4. Android build into a closed test, because a new personal Google account must wait 14 days with 12 testers.
5. iOS build to TestFlight and the device test with a Pencil.
6. Fixes from the device test; the pen gate (D7); the data decision (D3).
7. Listings, declarations, submission to both stores.

## Risks and trade-offs

- **Seller name.** An individual Apple membership and a personal Google account show the owner's legal name in public. Only an organisation account shows another name, and it needs a legal entity. → The owner checks this before anything is uploaded.
- **Team API key not available** on the owner's membership. → Then signing needs a Mac once. The checklist asks the owner to look at the Integrations page first.
- **Share-alike data on the App Store** (D3). → Notices, upstream letters, and a prepared fallback.
- **Native ink is coarser than in Safari** (D7). → Measured gate.
- **Google's closed test** needs twelve people for 14 days. → Start early; the owner recruits.
- **Apple rules read second-hand.** → Re-read list in `apple.md` section 12 is a task.
- **No pins.** A new Flutter or plugin release can break a store build on the day of a release. → The workflow accepts a Flutter version input, as `scripts/cf-build.sh` does.
- **Yearly cost.** If the Apple membership lapses, the app leaves the store. The PWA remains.

## Migration

Nothing migrates for PWA users. A learner who wants to move exports from the PWA and imports in the app.

## Open questions

1. Which licence way, and "only" or "or later" (owner).
2. Ship KanjiVG and Make Me a Hanzi data inside the iOS app, or fetch on first use (owner, after upstream answers).
3. Store name; "Escriba" may be taken (owner). The bundle identifier is decided: `escriba.tlatoani.net` (owner, 2026-12-31).
4. Trader or non-trader on both stores (owner).
5. Answered 2026-12-31: the GitHub repository is public, so standard macOS runners are free there.
6. Whether state age-assurance laws ask anything of an app without accounts (owner; `apple.md` section 4).
