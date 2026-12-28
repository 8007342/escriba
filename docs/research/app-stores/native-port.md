# Native port: what the code needs, and which native extras are worth it

*Research for `openspec/changes/native-apps/`, written 2026-12-28. Code facts were read in this checkout (branch `work/words-never-block`, commit `927cc63`). Web facts carry the page and the date they were read. "Not read directly" means the page could not be opened from this forge and the fact comes from a search summary or from memory; check it before relying on it.*

## 1. Summary

- The app is already close to compiling for iOS and Android. Of 132 Dart files (30,660 lines) in `lib/`, only five use browser APIs, and each of the five already sits behind a conditional export with a non-web stub.
- One thing would fail silently: storage. A native build would start, work, and lose all progress when closed.
- Two things would be missing: speech (the stub is silent) and saving the progress file (the stub does nothing).
- No ONNX runtime is needed. The handwriting recogniser that runs today is pure Dart.
- The estimate is 8 to 12 working days of code for both stores, plus the store paperwork and a device test that only the owner can do.

## 2. What is web-only today

| Seam | Web file | Lines | Conditional export | Non-web stub does | Native work |
|---|---|---|---|---|---|
| Viewport and pointer hints | `lib/app/platform/viewport_web.dart` | 84 | `viewport.dart`, on `dart.library.js_interop` | nothing; coarse pointer unknown | none |
| Save a text file (progress export) | `lib/app/platform/save_file_web.dart` (the only user of `package:web`) | 17 | `save_file.dart` | returns false | share sheet or file save |
| PWA install button | `lib/app/platform/pwa_install_web.dart` | 71 | `pwa_install.dart` | reports "cannot install", so the button stays hidden | none |
| Speech | `lib/audio/speech_web.dart` | 424 | `audio.dart` | `StubSpeechService`, silent | new `speech_native.dart` on system voices |
| Neural recogniser | `lib/grading/neural_recognizer_web.dart` | 183 | `grading.dart` | `LocalNeuralRecognizer`, pure Dart | none |
| Storage | `lib/storage/default_repository.dart` | 10 | **none** | n/a | new factory, see 2.1 |

All five exports use the pattern Dart recommends today, `export 'x_stub.dart' if (dart.library.js_interop) 'x_web.dart';` (https://dart.dev/interop/js-interop/package-web, read 2026-12-28: "the correct alternative now is to use `dart.library.js_interop` to differentiate between native and web").

The test suite is evidence that the rest is portable: `flutter test` runs the whole of `lib/` on the Dart VM, where no browser library exists.

### 2.1 Storage: the one silent failure

`lib/storage/default_repository.dart` imports `package:idb_shim/idb_browser.dart` without a condition and passes `idbFactoryBrowser` to `IdbRepository`. Its own comment says idb_shim "falls back to memory where IndexedDB is missing, e.g. on the Dart VM". On iOS or Android that means a database in memory: the app works and forgets everything at exit. `openRepository` in `lib/app/bootstrap.dart` would even report it as persistent.

The fix is small because `IdbRepository` takes any `IdbFactory`:

- idb_shim 2.11.7 (BSD-2-Clause, https://pub.dev/packages/idb_shim, read 2026-12-28) offers `getIdbFactorySembastIo(rootPath)` in `idb_io.dart`, which keeps each database in one sembast file. Its page calls this "fine for tools and tests" and recommends `getIdbFactorySqflite(sqflite.databaseFactory)` from `idb_sqflite` 1.5.4+1 (BSD-2-Clause, https://pub.dev/packages/idb_sqflite) for mobile.
- `idb_io.dart` imports `dart:io`, so the choice of factory needs its own conditional export, as the other seams have.
- `path_provider` 2.1.7 (BSD-3-Clause) gives the folder. Use Application Support on iOS and the files folder on Android, so the device backup includes it (section 5).
- The contract tests in `test/storage/repository_contract_test.dart` can run against the new factory unchanged.

A browser database cannot be read by the native app. A learner who moves from the PWA to the store app carries progress across with the existing export file, so the native app needs an import as well as the export.

### 2.2 Speech

- On the web the service has two tiers: Piper voices in a worker, and the browser's `speechSynthesis`.
- The Piper tier does not run today. `web/workers/tts_worker.js` and `web/workers/ml_worker.js` both test `typeof self.ort`, and nothing in `web/` loads an ONNX runtime (no `importScripts`, no script tag). So every learner hears the browser's voices now.
- The worker would download voices from `huggingface.co/rhasspy/piper-voices`. The native app must not carry this over: it is the only network request in the product, and system voices make it unnecessary.
- Native plan: `speech_native.dart` implements the existing `SpeechService` interface (`speak`, `prefetch`, `cancel`, `voiceStatus`, `upgradeVoice`, `isSpeaking`) on `flutter_tts` 4.2.5 (MIT; Android, iOS, macOS, web, Windows; https://pub.dev/packages/flutter_tts, read 2026-12-28). It wraps `AVSpeechSynthesizer` on iOS and `TextToSpeech` on Android. `isLanguageAvailable` exists on both; on Android filter voices on `network_required`.
- iOS system voices for Arabic, Hebrew, Hindi, Japanese, Korean, Mandarin and Russian exist and speak offline (from memory, not read directly: Apple's support page would not load). Only compact voices are preinstalled. The app must ask at run time and stay silent, with the existing "no voice" state, when a language is missing.
- `flutter_tts` also runs on the web. Keep `speech_web.dart` as it is: it holds the iOS Safari gesture unlock and the fade on cancel, and the PWA must not change.

### 2.3 Handwriting recogniser

`assets/models/*.onnx` are 2.5 to 18 KB each (84 KB in all) and `LocalNeuralRecognizer` in `lib/grading/neural_recognizer.dart` reads `assets/models/manifest.json` through `rootBundle` and computes in Dart. Because no ONNX runtime is loaded on the web either (2.2), the native app with the stub is at parity with the PWA from the first build.

If a real runtime is wanted later, `flutter_onnxruntime` 1.10.0 (MIT, about 2026-11-30; Android, iOS, Linux, macOS, web, Windows; https://pub.dev/packages/flutter_onnxruntime, read 2026-12-28) is the one general package that also covers the web. It is not part of this change.

### 2.4 What `web/` does that a native shell must also do

| `web/` behaviour | Native equivalent |
|---|---|
| `touch-action: none`, no pinch zoom, no context menu, no text selection (`index.html`) | not needed: there is no browser around the canvas |
| iPadOS Scribble workaround (`touchmove` listener, flutter/flutter#172865) | Scribble attaches to text fields only; check on a real iPad that fast Pencil dots are all captured |
| Opaque status bar so touches are not offset | `SafeArea` and the launch settings in `Info.plist`; check touch alignment on a device |
| Install prompt capture | not needed |
| Service worker and `_headers` cache rules | not needed: assets are inside the app |
| `manifest.json` name, colours, icons | app name, launch screen and icon set per platform (`tool/pwa/generate_icons.go` can grow the sizes) |
| `?e2e=1` hook (`lib/app/e2e.dart` reads `Uri.base`) | harmless on native; keep it off in store builds |

### 2.5 Things to check on a device, because the engine differs from the browser

- **Tilt and azimuth get better.** The iOS engine sets `tilt` to `π/2 − altitudeAngle` and `orientation` to `azimuthAngle − π/2`, `pressure` to `touch.force` and `pressureMax` to `maximumPossibleForce` (engine source `FlutterViewController.mm` on master, read 2026-12-28). `lib/ink/input/listener_ink_source.dart` already reads all four. The comment in `lib/ink/model.dart` that web tilt is an approximation does not apply to native.
- **Sample rate may get worse.** `docs/devices.md` expects about 240 Hz in Safari from coalesced events. No use of `coalescedTouchesForTouch` or `predictedTouchesForTouch` was found in the part of the iOS engine file that was read, and a search of flutter/flutter issues for coalesced touches on iOS returned nothing (2026-12-28). So native ink may arrive at the display rate (120 Hz on ProMotion, 60 Hz elsewhere). `CapabilityProbe.hasCoalesced` will show it. This affects the kinematic measures (rhythm, smoothness). It must be measured before release.
- **Pencil hover is wrong in Flutter today.** flutter/flutter#195249 (open, P3, opened 2026-10-25): "Apple Pencil hover is reported as PointerDeviceKind.mouse; hover zOffset is never forwarded". `ListenerInkSource.kindOf` maps `mouse` to `InkPointerKind.mouse`, so a hovering Pencil would look like a mouse. The hover-hold that pauses auto-check, and the rule that mutes finger ink after pen use, both need a test with this in mind.
- **One frame of extra latency.** flutter/flutter#110431 (open, P2, since 2022-08-28) "Flutter adds additional one frame touch latency compared to native". Work is in progress (PRs #191388, #191444).
- **120 Hz.** The iOS embedder documents `CADisableMinimumFrameDurationOnPhone` as the "Info.plist key enabling the full range of ProMotion refresh rates" (https://api.flutter.dev/ios-embedder/vsync__waiter__ios_8h.html, read 2026-12-28). iPad Pro is believed not to need it (from memory). Check the generated `Info.plist`.

### 2.6 Versions

| Fact | Value | Source, date read |
|---|---|---|
| Current stable Flutter | 3.50.4 with Dart 3.14.4, released 2026-12-21 | `storage.googleapis.com/flutter_infra_release/releases/releases_linux.json`, 2026-12-28 |
| Flutter in this forge | 3.47.7 (2026-10-08) | `flutter --version`, 2026-12-28 |
| iOS versions Flutter supports | 15 to 27; 14 and earlier unsupported | https://docs.flutter.dev/reference/supported-platforms (page updated 2026-11-11), 2026-12-28 |
| Android versions Flutter supports | API 24 to 37; 23 and earlier unsupported | same |
| Android toolchain in this forge | none (`flutter doctor`: "Unable to locate Android SDK") | 2026-12-28 |

The project keeps no lock file and takes the latest of everything (`scripts/cf-build.sh`). Store builds follow the same rule. The one extra need is a build number that always rises, taken from the CI run number.

## 3. Size of the work

| Piece | Days | Notes |
|---|---|---|
| Platform folders, bundle identifiers, icons, launch screens, `Info.plist` and manifest settings | 1 to 1.5 | `flutter create --platforms=ios,android .` |
| Persistent storage factory, import of a progress file, contract tests | 1 to 1.5 | 2.1 |
| Native speech service and its tests | 1.5 to 2 | 2.2 |
| Progress export through the share sheet | 0.5 | needs one plugin; choose at implementation time |
| Licence and source screen (see `licensing.md`) | 0.5 to 1 | needed for the PWA too |
| Font rename for LXGW WenKai, notices in `LicenseRegistry` | 0.5 | `licensing.md` section 4 |
| CI: Android build and upload | 1 | Linux runner |
| CI: iOS build, signing with an API key, upload to TestFlight | 1.5 to 2.5 | first run always needs several tries |
| Privacy manifest, privacy policy page, store listing text, screenshots | 1 to 1.5 | screenshots can come from `tool/ux_shots` |
| Fixes after the first device test (hover, sample rate, safe areas) | 1 to 2 | unknown until measured |
| **Total** | **about 10 to 14** | before any native extra from section 4 beyond the first three |

Not counted: the 14 days of closed testing Google asks of a new personal account, and Apple's review time.

## 4. Native extras, ranked by learner value against effort

| Rank | Extra | Learner value | Effort | Flutter today | Verdict |
|---|---|---|---|---|---|
| 1 | True Pencil pressure, tilt and azimuth | high: brushes and the style profile get real angles | none | built in (2.5) | comes free; test it |
| 2 | Offline system voices | high: sound without any download | 1.5 to 2 days | plugin `flutter_tts` | in the first release |
| 3 | Progress in the device backup | high: a new or restored tablet keeps the progress | none beyond choosing the folder | built in to iOS and Android | in the first release |
| 4 | Coalesced and predicted samples, lower latency | high for the feel of the pen and for kinematic grading | 2 to 4 days, with risk | not in the engine; plugin `stylet` 0.1.4 (MIT, about two months old, https://pub.dev/packages/stylet) adds coalesced touches, prediction, hover pose, barrel roll and squeeze beside the normal pointer events | measure first; do a spike if native ink is below 200 Hz |
| 5 | Daily practice reminder | medium: spaced repetition depends on coming back | 1 to 2 days | plugin `flutter_local_notifications` 23.2.0 (BSD-3-Clause; needs Flutter 3.44+, `compileSdk` 37) | second release; opt in; inexact time, so no exact-alarm permission |
| 6 | Pencil hover (preview where the stroke will start, pause auto-check) | medium | 1 to 2 days | broken in core (#195249); `stylet` reports hover pose on iPadOS 16.1+ | after rank 4, same plugin |
| 7 | Pencil squeeze or double-tap for undo, or to replay the model | medium for owners of Pencil 2 or Pro | 1 day | plugin only (`stylet`, or `flutter_apple_pencil` 1.0.0, MIT, iOS only, 15 months old) | later |
| 8 | Haptic tick on a legible verdict | low on tablets | 0.5 day on phones | `HapticFeedback` is built in (eight methods, https://api.flutter.dev/flutter/services/HapticFeedback-class.html) but iPads have no haptic motor; the Pencil Pro buzz needs `UICanvasFeedbackGenerator` through a small Swift channel, and no plugin was found | phones only, later |
| 9 | Home-screen widget (character of the day, due cards) | low to medium | 3 to 5 days | plugin `home_widget` 0.11.0 (BSD-3-Clause): "It still requires writing the Widgets with native code", made as a Widget Extension target in Xcode, with an App Group | later; needs a Mac |
| 10 | Sync between devices through iCloud | medium | high | needs entitlements and native code (from memory) | not planned; the export file covers it |

Notes on the ranking:

- Ranks 1 to 3 are the reason a native app is better than the PWA on day one, and together cost about two days.
- Rank 4 is the only item that can make the native app *worse* than the PWA if skipped, so it is a measurement task in the first release and a feature only if the measurement says so.
- Android Auto Backup holds at most 25 MB per app (https://developer.android.com/identity/data/autobackup, not read directly). Stored attempts hold packed strokes and can grow. Keep the profile, the item states and the preferences in the backed-up folder and cap, or move out, the attempt history.
- Deferred downloads of assets exist for Android and the web only ("Android and web apps have the capability to download deferred components", https://docs.flutter.dev/perf/deferred-components, read 2026-12-28). With 6.3 MB of assets nothing needs deferring.

## 5. Backups, without code

- iOS: files in Documents and Application Support are part of the iCloud or computer backup by default; Caches and tmp are not (not read directly).
- Android: Auto Backup is on by default for apps that target API 23 or later, up to 25 MB, and includes the files folder and shared preferences (not read directly).
- Neither is a transfer of data to the developer, so the privacy answers stay "no data collected" (`apple.md` section 5, `google-play.md` section 5).

## 6. Licence notices in a native build

The flutter tool gathers each package's LICENSE into one `NOTICES` asset, and `showLicensePage` shows it (https://api.flutter.dev/flutter/foundation/LicenseRegistry-class.html, read 2026-12-28). Fonts, stroke data and models are not packages, so they need `LicenseRegistry.addLicense` entries. The app has an attribution list on the settings page (`lib/app/real_view_models.dart`) but no licence page. It also lists "Flutter, Flame", and Flame is not a dependency.

## 7. To check again before work starts

1. Whether the iOS engine delivers coalesced touches (read the first half of `FlutterViewController.mm`, or measure).
2. The state of flutter/flutter#195249 and #110431.
3. iOS system voice coverage for each taught language, on a real device.
4. The Android and iOS backup rules at the vendors' own pages.
