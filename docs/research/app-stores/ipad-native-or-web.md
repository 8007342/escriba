# iPad: native app or web app?

*Written 2026-12-28 on Flutter 3.50.4 (current stable) and Safari 27.3 (current, released 2026-12-14). It adds to `apple.md`, `native-port.md` and `openspec/changes/native-apps/` and does not repeat them.*

## Verdict

1. **For writing with the Pencil, the web app is the stronger of the two today.** Safari hands a web page the extra pen samples between frames; Flutter's iOS engine does not ask UIKit for them. A plain native export will very likely draw with *fewer* samples than the PWA. (Reason confirmed in source; the size of the gap is not measured.)
2. **The web app has one real defect: it does not start without a network.** This is a fault in our build, not a limit of the iPad, and it is small to fix (last section). Fix it whatever else is decided.
3. **Do the native export anyway, as a one-day measurement, not as a release.** The app's Dart code already compiles for iOS unchanged (checked here). What native gives that the web cannot: storage the system never clears, a device backup, better voices, Pencil Pro squeeze and roll, and from iPadOS 27 Apple's own handwriting recogniser. None of these is "heavier assets". The app is 7 MB and nothing a learner needs is too big for the web.

The three strongest reasons: (a) coalesced pen samples exist in Safari and are missing in Flutter iOS; (b) everything else that favours native is about keeping data and sound, not about ink; (c) the experiment is cheap because the code compiles today and TestFlight internal testing needs no review.

## How each fact was checked

- **[C]** confirmed here: read in this checkout, in the Flutter 3.50.4 engine source, or in a build made today.
- **[R]** read directly on the named page on 2026-12-28.
- **[S]** from a search engine's summary of the named page, 2026-12-28. `developer.apple.com`, `webkit.org` and `bugs.webkit.org` could not be opened from this forge, so no Apple or WebKit page was read directly. Open the link before relying on the row.
- **[I]** inferred from the rows above it. **[Mem]** from memory, not checked.

Web support versions come from MDN browser-compat-data 8.1.14 (https://github.com/mdn/browser-compat-data, files under `api/`, read 2026-12-28), called **BCD** below. Engine source is `engine/src/flutter/shell/platform/darwin/ios/framework/Source/FlutterViewController.mm` at tag 3.50.4 (https://github.com/flutter/flutter, read 2026-12-28), called **FVC**.

## Pencil input

| | Safari web app (what we ship) | Flutter iOS, no plugin | Needs a plugin or native view |
|---|---|---|---|
| Samples between frames (coalesced) | Yes. `getCoalescedEvents` since Safari 18.2 [R, BCD]. Flutter web uses it: `lib/web_ui/lib/src/engine/pointer_binding.dart:1334` [C]. `docs/devices.md` expects about 240 Hz | **No.** No `coalescedTouches`, `predictedTouches`, `rollAngle` or `UIPencilInteraction` anywhere under the engine's `darwin/ios` folder [C, grep of the 3.50.4 SDK]. Apple: Pencil reports "up to 240 Hz" and UIKit delivers about 60 Hz unless the app asks for coalesced touches [S, https://developer.apple.com/documentation/uikit/getting-high-fidelity-input-with-coalesced-touches] | `stylet` 0.1.4 lists "Coalesced touches" for iOS [R, https://pub.dev/packages/stylet]: two months old, 286 downloads, 0 likes |
| Predicted samples | The API exists since Safari 18.2 [R, BCD]; Flutter web does not call it [C] | No [C] | `stylet` (UIKit prediction) [R] |
| `pointerrawupdate` | Not in Safari [R, BCD] | n/a | n/a |
| Pressure | Yes, since Safari 13 [R, BCD] | Yes: `touch.force` over `maximumPossibleForce`, FVC:1231 [C]. Open issue: first contact reported as 0.33, flutter/flutter#164363 [R] | no |
| Tilt and direction of the pen | Tilt only, and coarse: Flutter web takes the larger of `tiltX` and `tiltY` and never reads `altitudeAngle` or `azimuthAngle`, `pointer_binding.dart:1377` [C], though Safari has both since 18.2 [R, BCD] | **Better.** True altitude and azimuth, FVC:1249 and 1269 [C] | no |
| Roll (Pencil Pro) | `twist` exists in Safari [R, BCD]; whether the Pencil Pro fills it is not known, a request for Pencil Pro barrel roll was filed with WebKit [S, bug number not confirmed; see also https://developer.apple.com/forums/thread/776468]. Flutter web does not read it [C] | Not forwarded [C]. UIKit has `UITouch.rollAngle` [S, https://developer.apple.com/documentation/uikit/uitouch/rollangle] | `stylet`: "iOS 17.5+" [R] |
| Hover | WebKit says it sends hover events for the Pencil [S, same search]; untested by us | Arrives as a **mouse**, height never forwarded: flutter/flutter#195249, open, no pull request [R]; FVC:2127 on master still says mouse [C] | `stylet`: "iPadOS 16.1+" [R] |
| Squeeze, double tap | No web API [Mem] | No: flutter/flutter#150376 and #73172, both open [R] | `stylet` or a small Swift channel on `UIPencilInteraction` [S, https://developer.apple.com/documentation/applepencil/handling-squeezes-from-apple-pencil]. If the owner set squeeze to run a shortcut, the app gets nothing [S] |
| Haptics | `navigator.vibrate` is not in Safari [R, BCD] | iPads have no haptic motor; the Pencil Pro tick needs native code [Mem] | Swift channel; no plugin found (`native-port.md`) |
| Latency | Not measured | One extra frame against native UIKit: flutter/flutter#110431, open, updated 2026-12-26 [R] | A PencilKit canvas in a platform view would draw with Apple's own ink, but then the ink, the brushes and the stroke data are no longer ours [I] |
| Scribble stealing fast strokes | Needs the `touchmove` workaround in `web/index.html` [C]; flutter/flutter#172865 still open [R]. A forum post quotes Apple that a page cannot switch Scribble off [S, thread not identified; WebKit bug 217430 is the one named in `web/index.html`] | The engine attaches Scribble through its text input plugin only, FVC:832 [C], so a canvas with no text field should be left alone [I]. Test it | no |
| Palm rejection | Our own rules in `lib/ink/input/listener_ink_source.dart` (contact size, pen cancels touch) [C]. Whether Safari reports contact size is doubtful [S, weak]. Users report worse palm rejection since iPadOS 26 [S, https://discussions.apple.com/thread/256141201] | The same Dart rules run; contact size comes from UIKit [Mem] | no |

Reading: native wins on pen angle, and loses on sample rate unless a young plugin is added. Squeeze, roll and hover are extras for Pencil Pro owners, and all three need that same plugin.

## The installed web app on iPad

| Topic | Web app on the Home Screen | Native app |
|---|---|---|
| Installing | Share, then Add to Home Screen, by hand. Since iPadOS 26 every site added this way opens as a web app by default [S, https://webkit.org/blog/17333/webkit-features-in-safari-26-0/]. Safari has no install prompt event [R, BCD `BeforeInstallPromptEvent`], and our install button waits for that event (`web/index.html`, `lib/app/platform/pwa_install_web.dart`), so **on iPad the button never shows** [C]. The first start after adding must be online, because the Home Screen app keeps its own storage [Mem] | App Store or TestFlight |
| How much it may store | About 60% of the disk per origin, the same as in Safari [R, https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria, page of 2026-01-05] | 4 GB app [S, https://developer.apple.com/help/app-store-connect/reference/maximum-build-file-sizes/] plus downloads |
| Can progress be deleted | In Safari, script-written data is deleted after seven days of browser use without a visit [R, same MDN page]. WebKit says a Home Screen web app has its own counter that only runs while it is used [S, WebKit's 2020 statement; reports since are mixed, https://bugs.webkit.org/show_bug.cgi?id=237350]. `navigator.storage.persist()` exists since 15.2 [R, BCD]; **the app never calls it** [C]. Removing the icon deletes the data, and nothing puts it in the device backup [Mem] | Never deleted by the system; in the device backup (`native-port.md` section 5) |
| Offline | Possible: service workers since Safari 11.1 [R, BCD]. **Not today**, see the last section [C] | Always |
| Icon and full screen | `apple-touch-icon` and `display: standalone` are present [C]. True fullscreen exists on iPad only and shows a button that cannot be removed [R, BCD `Element.requestFullscreen`] | Full control |
| Voices | Only the voices that come preinstalled; voices the owner downloads in Settings are not offered to web pages [S, https://developer.apple.com/forums/thread/723503 and https://bugs.webkit.org/show_bug.cgi?id=290497]. Voices went missing after iOS 18 for some [S, https://developer.apple.com/forums/thread/764438] | `AVSpeechSynthesizer` also sees downloaded enhanced voices [Mem]. For a learner copying sounds this is the largest audible difference [I] |
| Notifications | Yes for Home Screen web apps since 16.4, sent from a service worker [R, BCD `Notification`] | Local notifications by plugin |
| Screen stays on | Wake Lock works in Home Screen apps since 18.4 [R, BCD] | Yes |
| WebGPU, WebNN, WASM threads | WebGPU since Safari 26 [R, BCD `GPU`]. WebNN: no [R, BCD `ML`]. WASM threads since 15.2 [R, BCD], but they need cross-origin isolation headers [Mem] that `web/_headers` does not send [C] | Core ML and Metal |

## Heavier assets: what would help a learner

Today: `assets/` is 6.9 MB and the whole web build is 48 MB, of which 37 MB are renderer variants a device never downloads all of [C]. The recogniser models are 84 KB and run in Dart (`native-port.md` 2.3).

| Idea | Native | Web | Worth it? |
|---|---|---|---|
| Recorded human voices for every letter and word | In the app, or as Apple-hosted Background Assets: up to 200 GB, free hosting [S, https://developer.apple.com/help/app-store-connect/manage-asset-packs/overview-of-apple-hosted-asset-packs]. On-demand resources are deprecated from iPadOS 27 [S, https://developer.apple.com/help/app-store-connect/reference/on-demand-resources-size-limits/]. Flutter has no deferred assets on iOS (`native-port.md`) | Cached files; the quota is no obstacle | Yes for the learner, but it is a content job, and at about 15 KB a clip 2,000 clips are 30 MB [I]: the web carries that as well |
| Apple's handwriting recogniser | `PKStrokeRecognizer`, new in iPadOS 27: on the device, offline, 29 languages, takes PencilKit strokes [S, https://developer.apple.com/documentation/pencilkit/pkstrokerecognizer and https://developer.apple.com/videos/play/wwdc2026/203]. **The list of 29 was not found**: read `PKStrokeRecognizer.supportedLanguages` on the iPad | none | Maybe, as a second opinion on "can this be read". It returns text, not stroke order or direction, so it cannot replace our grading [I]. Needs Swift code and iPadOS 27 |
| Google ML Kit digital ink | Android and iOS, offline after a model download; has `ar`, `he`, `hi`, `ko`, `ja`, `zh-Hani`, `ru` [R, https://developers.google.com/ml-kit/vision/digital-ink-recognition/base-models]. Output is ranked text candidates [R, https://developers.google.com/ml-kit/vision/digital-ink-recognition]. Plugin `google_mlkit_digital_ink_recognition` 1.0.3, MIT, iOS 15+ [R, https://pub.dev/packages/google_mlkit_digital_ink_recognition] | "Web ... is not supported" [R, same] | Same use as above, on both stores. The model download breaks decision D6 (no network) of the native-apps change [C] |
| Vision, Foundation Models, Core ML | Vision reads pictures of text, not strokes; Foundation Models is a text model; Core ML would run our own model faster [Mem] | WebGPU could run a larger model of ours | No. Our models are tiny and Apple offers no stroke-order grading [I] |
| Larger fonts and stroke data | No limit that matters | No limit that matters | Not a reason for either |

## Android and Android tablets

- Chrome gives a web app everything in the pen table: coalesced events since Chrome 58, predicted events and `pointerrawupdate` since 77, `altitudeAngle` since 86 [R, BCD]. The install prompt exists, so our install button works there [C for the code].
- Flutter's Android engine also drops the samples between frames: no `getHistorySize` under `shell/platform/android` in 3.50.4 [C]. `stylet` lists "Motion history" for Android [R].
- So the picture is the same as on iPad, and the web app is on firmer ground: Chrome does not clear an installed app's storage the way Safari may [Mem].
- No Android SDK is in this forge (`flutter build apk`: "No Android SDK found") [C]. Store rules are in `google-play.md`.
- Advice: no Android native work until the iPad experiment has an answer.

## Would the code build? (checked in a scratch copy, 2026-12-28)

`flutter create --platforms=ios,android .` wrote 69 files and changed no Dart file. `flutter build bundle --target-platform=ios --release` then compiled all of `lib/` for a native target without one error [C]. The iOS binary itself needs Xcode and was not built.

Nothing blocks the build. Looking inside the compiled kernel shows what a native build would run [C]:

| File | On native |
|---|---|
| `lib/storage/default_repository.dart` | **Compiles, then loses data.** It imports `package:idb_shim/idb_browser.dart` with no condition; off the web that is a database in memory. Fix in `native-port.md` 2.1. Not needed to measure the pen |
| `lib/audio/audio.dart` | picks `speech_stub.dart`: silent. `speech_web.dart` is left out |
| `lib/grading/grading.dart` | picks `neural_recognizer_stub.dart`, the pure Dart recogniser; same results as the web |
| `lib/app/platform/viewport.dart`, `pwa_install.dart` | pick their stubs; nothing to do |
| `pubspec.yaml`: `web: any` | no file in `lib/` imports `package:web` any more; harmless |

`native-port.md` lists a `save_file` seam. It no longer exists in `lib/app/platform/`.

## The experiment

Building for iOS from Linux needs a rented Mac runner and an App Store Connect team key: `apple.md` section 14 has the services, free allowances and the owner's steps. Only steps 1 to 6 and 8 of its section 14.3 are needed here. TestFlight internal testing has no review.

**What to build (about one day, on a branch, nothing published):**

1. The iOS folder from `flutter create --platforms=ios .`, a bundle identifier, the icon.
2. A small readout of what the pen delivers, behind `--dart-define=PEN_READOUT=true`, in both the web and the iOS build: sample rate, pressure range, tilt, azimuth, hover seen. `CapabilityProbe.measure` already computes all of it for every attempt (`lib/ink/ink_controller.dart:254`) but no screen shows it [C].
3. One CI job that builds, signs and uploads to TestFlight.

Storage and speech stay as they are: the build forgets progress and is silent. That is fine for one sitting.

**Compare on the same iPad, same Pencil, same ten letters, web app from the Home Screen against the TestFlight build:**

| Check | How | Native passes if |
|---|---|---|
| Sample rate | readout, after ten slow strokes | 200 Hz or more (the gate in design D7). About 120 or 60 means the engine dropped the samples, as the source predicts |
| Latency | film both at 240 fps, count frames from tip to ink | not more than 2 film frames (8 ms) behind the web app |
| Fast dots and short strokes | 20 quick dots, 20 quick dashes | 40 of 40 appear; note the web app's count too |
| Palm | 10 strokes with the palm resting first | no palm ink, no broken stroke |
| Pen angle | turn the Pencil around its tip while writing | azimuth changes smoothly (the web readout will show none) |
| Hover | hold the tip 5 mm above the page, then write with a finger | no ink from hover; the finger still writes |
| Grading | the same ten letters in both | the same verdict for at least 9 of 10 |
| Start without network | airplane mode, close the app, open it | opens and grades (the web app fails this today) |
| Start time | stopwatch, cold start, three tries | not slower than the web app |

**What the result means:**

- Sample rate and latency pass: native is at least as good for ink. Continue `native-apps` as planned; the gains are storage, backup and voices.
- Sample rate fails, the rest passes (the expected result): spend 2 to 4 days on a `stylet` spike and measure again. If it reaches 200 Hz, native becomes the better app. If not, stay on the web and ship native only if the store listing itself is wanted.
- Scribble, palm or grading fail: stop, the web app is the product for now.

Two things the experiment cannot show and that still count for native: whether Safari ever clears progress on a seldom-used install, and how the downloaded voices sound. Compare voices in a second build once `speech_native.dart` exists.

## Does today's installed web app start without a network? No.

Evidence, from the release build made today with Flutter 3.50.4 (`build/web`, 722 files) [C]:

- `build/web/flutter_service_worker.js` is 784 bytes. On `activate` it calls `self.registration.unregister()` and reloads its pages. It caches nothing.
- `build/web/flutter_bootstrap.js` ends with `_flutter.loader.load({ serviceWorkerSettings: { serviceWorkerVersion: "1618183595" /* Flutter's service worker is deprecated ... */ } })`, so every start registers that stub.
- No other service worker exists: no `register(` in `web/index.html`, nothing in `lib/`, `tool/pwa/` only makes icons, `scripts/cf-build.sh` only runs `flutter build web --release`.
- Flutter's own page: "Flutter no longer generates or registers a caching service worker" [R, https://docs.flutter.dev/platform-integration/web/initialization, page of 2026-11-20].

So audit finding S1-6 still stands. Without a network the installed app shows the browser's error page. Not tried on a device.

**Smallest fix (three files, about half a day with a test):**

1. `web/sw.js`, written by hand, about 40 lines. On install, cache `/`, `index.html`, `flutter_bootstrap.js`, `main.dart.js` and `manifest.json`. On fetch, for same-origin GET requests: network first with the cache as fallback for those entry files (they are `no-cache` in `web/_headers`), cache first and fill on use for `/assets/`, `/canvaskit/` and `/icons/`.
2. `web/flutter_bootstrap.js` with the three lines Flutter documents, `{{flutter_js}}`, `{{flutter_build_config}}` and `_flutter.loader.load();` [R, same page]. Without it the stub is registered on the same scope, replaces our worker and unregisters itself.
3. `web/index.html`: `navigator.serviceWorker.register('sw.js')`, and call `navigator.storage.persist()` while there. Add `/sw.js` with `no-cache` to `web/_headers`.

A test should fail when `build/web/flutter_bootstrap.js` contains `serviceWorkerSettings` or `build/web/sw.js` is missing. Limit of this fix: only what was opened once online works offline. For every script to work offline from the first day, precache all of `/assets/` (8.2 MB) and the one renderer the device uses. Flutter's page points to a `precache_manifest.json` for that [R]; today's build does not contain one [C].
