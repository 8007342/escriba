# Tasks

Each group ships on its own and leaves the PWA working. Tasks marked **(owner)** can only be done by the owner; `owner-checklist.md` explains each in plain language.

## 0. Decisions and account checks
- [ ] 0.1 **(owner)** Apple: confirm the membership is active, whether it is individual or organisation, and which seller name it shows. 2026-12-31: the Apple ID signed in on the owner's Mac shows only a free Personal Team, so the paid membership still has to be found or bought
- [ ] 0.2 **(owner)** Apple: open Users and Access > Integrations and see whether a team API key can be created
- [ ] 0.3 **(owner)** Google: find out whether a Play Console account exists, its kind, its creation date and whether it is verified
- [ ] 0.4 **(owner)** Choose the licence way (plan assumes GPL-3.0 with a store permission) and `GPL-3.0-only` or `GPL-3.0-or-later`
- [ ] 0.5 **(owner)** Choose the store name (with a second choice) and the bundle identifier. Identifier chosen 2026-12-31: `escriba.tlatoani.net`; the store name is open
- [ ] 0.6 **(owner)** Decide trader or non-trader for both stores
- [ ] 0.7 Read again, in a browser, the five Apple pages listed in `docs/research/app-stores/apple.md` section 12 and the four Google pages in `google-play.md` section 12; correct the research files where they differ
- [x] 0.8 (2026-12-31: public; GitHub Actions) Confirm whether the GitHub repository is public; choose GitHub Actions or Codemagic accordingly

## 1. Licence and notices (improves the PWA too)
- [ ] 1.1 Add the store permission file beside `LICENSE`; state one licence identifier in `README.md`, `package.json` and the content packs
- [ ] 1.2 Rebuild the LXGW WenKai subset with another internal font name (`tool/fonts/subset.sh`), or record the author's written permission
- [ ] 1.3 Register notices for fonts, stroke data, models and the hanzi-writer port with `LicenseRegistry`; generate the attribution footnotes from the same list; remove "Flame"
- [ ] 1.4 Add the licence and source screen (licence, permission, source address of the exact version, privacy policy link, all notices); widget test that every bundled third-party work appears
- [ ] 1.5 Add a test that fails when a file under `assets/` has no notice entry
- [ ] 1.6 **(owner)** Write to the KanjiVG maintainers and to the Make Me a Hanzi author about App Store distribution; keep the answers in `docs/research/app-stores/`
- [ ] 1.7 Note in the README that contributions are accepted under the project licence with the store permission

## 2. Native shell
- [ ] 2.1 Add `ios/` and `android/` with `flutter create --platforms=ios,android .`; set the bundle identifier, display name, minimum versions, orientations and `ITSAppUsesNonExemptEncryption = NO`; verify `flutter build web` output is unchanged. Done for `ios/` 2026-12-31 except the web check; `android/` is open
- [ ] 2.2 App icons and launch screens for both platforms from `tool/pwa/generate_icons.go`. iOS icon done 2026-12-31; launch screens and Android are open. On the web the cover is painted by `web/index.html` before Flutter starts, so iOS needs a matching launch screen
- [x] 2.3 Move `createDefaultRepository` behind a conditional export; native factory on `idb_sqflite` in the backed-up folder; run the repository contract tests against it; test write, close, reopen, read. Done 2026-12-31 for iOS (`default_repository_native.dart`); the database lies in Documents, sqflite's own folder, so `path_provider` is not needed
- [ ] 2.4 Make `openRepository` report persistence truthfully on native; show the existing "not saved" notice when it is not
- [ ] 2.5 Keep the backed-up data under Android's 25 MB: cap or separate the attempt history; test with a large synthetic history
- [ ] 2.6 Native `saveTextFile` through the share sheet, and "import progress" from a file on all platforms; test a round trip from a PWA export
- [ ] 2.7 Hide the PWA install button and the voice-tier controls on native; verify by widget tests with the native factories
- [ ] 2.8 Assert no network: no `INTERNET` permission in the release manifest, no network entitlement or request on iOS; add the check to CI
- [ ] 2.9 Add `PrivacyInfo.xcprivacy` (no tracking, no collected data, reasons for the APIs the plugins use)
- [ ] 2.10 Safe areas and status bar on iPad and phone sizes; rerun the touch-alignment tests

## 3. Native speech
- [x] 3.1 `lib/audio/speech_native.dart` on `ios/Runner/SpeechChannel.swift` (iOS; Android has no channel yet), selected by the conditional export; unit tests with a fake engine for speak, cancel, prefetch and status
- [ ] 3.2 Language check per locale; use only voices that work offline; silent "no voice" state where none exists
- [ ] 3.3 Flush-and-cancel timing and auto-advance after speech match the web behaviour within the scheduler's tests
- [ ] 3.4 **(owner)** On the iPad, listen to one word in each taught language and note any missing voice

## 4. Builds in the cloud
- [ ] 4.1 Android workflow: build the app bundle on Linux with the current stable Flutter, sign with the upload key from secrets, keep the bundle as an artefact
- [ ] 4.2 **(owner)** Create the upload key secret and, when ready, the Play service account or do the first upload by hand
- [ ] 4.3 iOS workflow: macOS runner with Xcode 27, fastlane with the API key, fetch or create certificate and profile from the stored private key, build, upload to TestFlight
- [ ] 4.4 **(owner)** Register the bundle identifier, create the app record, create the team API key, enter the three values and the private key as secrets
- [ ] 4.5 Build number from the run number; version from `pubspec.yaml`; optional Flutter version input; triggers by hand and by `v*` tags only
- [ ] 4.6 Record the size of the first builds (download and installed) in `docs/research/app-stores/native-port.md`

- [x] 4.7 `tool/ios/build.sh`: check, simulator, install and export on a Mac; all four run 2026-12-31 with Xcode 27.3 and Flutter 3.50.4
- [x] 4.8 Unsigned build and simulator start shown once on GitHub's `macos-26` (2026-12-31). The workflow is not kept: the owner allows only `release.yml` (`docs/ios-build.md`)
- [ ] 4.9 Export with `ESCRIBA_EXPORT=store` once the paid membership exists, and upload the first TestFlight build
- [ ] 4.10 iPad build from the commit of the live web release, for the owner's side by side comparison

## 5. Test on real devices
- [ ] 5.1 **(owner)** Install from TestFlight on an iPad and run `docs/devices.md` with an Apple Pencil; record sample rate, pressure, tilt, hover and palm rejection. First try 2026-12-31, installed by cable (iPad A16, Pencil USB-C, no pressure): the owner found the pen excellent and the app quick; nothing was measured
- [ ] 5.2 Fix what the test shows; make a hovering Pencil reported as a mouse harmless (no ink, no mute of finger writing)
- [ ] 5.3 Pen gate: if ink arrives below 200 Hz or kinematic scores differ from Safari beyond tolerance, run a spike with the `stylet` plugin and decide
- [ ] 5.4 **(owner)** Close the app, restart the iPad, confirm progress is still there; restore a backup if a second device is at hand
- [ ] 5.5 **(owner)** Same checks on one Android device

## 6. Listings and declarations
- [ ] 6.1 Privacy policy page on the site, covering the PWA and the apps; link it in the app
- [ ] 6.2 `store/` folder: names, subtitle, descriptions, keywords, review notes in English (other languages later); no "for kids" wording
- [ ] 6.3 Screenshots at the store sizes from `tool/ux_shots` (iPad 13 inch, iPhone 6.9 inch, Android phone and tablet); adult study look
- [ ] 6.4 Write the answers for Apple's privacy label, age rating and export question, and for Google's data safety form, target audience (18 and over) and content rating, as text in `store/`
- [ ] 6.5 **(owner)** Enter the answers and upload the listing in App Store Connect and in the Play Console

## 7. Release
- [ ] 7.1 **(owner)** Google, if the account is new and personal: run the closed test with at least 12 testers for 14 days, then apply for production access
- [ ] 7.2 **(owner)** Decide the open data question (design D3) with the upstream answers at hand
- [ ] 7.3 If the decision is "fetch on first use" for iOS: build that path behind `RefFinder`, update the privacy answers, test offline behaviour
- [ ] 7.4 **(owner)** Submit for review on both stores; answer review questions
- [ ] 7.5 After release: tag the source of the released version, confirm the in-app source link opens that tag, add the store links to the README and the PWA
- [ ] 7.6 Write `docs/release-native.md`: how to cut a release, which dates to watch (Apple SDK rule in April 2027, Google trader deadline 2027-02-01, yearly Apple fee)
