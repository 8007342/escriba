# Building Escriba for iPad: who can do what, and where

Written 2026-12-31 on branch `work/native-ios`. It complements `openspec/changes/native-apps/` (the plan) and `docs/research/app-stores/` (the rules). "Tested" means it was run for this repository; everything else names its source or says it is untested.

## Build it

Once per Mac:

1. Install Xcode from the App Store, then run `sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`, `sudo xcodebuild -license accept` and `sudo xcodebuild -runFirstLaunch`.
2. `xcodebuild -downloadPlatform iOS` for the simulator, and `brew install --cask flutter`.
3. Xcode > Settings > Apple Accounts: sign in, open your team, Manage Certificates, "+", Apple Development.

Once per iPad: connect it by cable, tap Trust, and turn on Settings > Privacy & Security > Developer Mode. After the first install, trust the developer in Settings > General > VPN & Device Management.

Then:

```bash
tool/ios/build.sh check      # does it compile? unsigned, no account needed
tool/ios/build.sh simulator  # start it on an iPad (A16) simulator
tool/ios/build.sh install    # sign it, install it on the connected iPad, open it
tool/ios/build.sh export     # signed .ipa in build/ios/ipa
```

Each takes under a minute on the owner's Mac. Keep the iPad unlocked for `install`.

With a free Personal Team the app is installed as `escriba.tlatoani.net.dev` and stops opening after 7 days; run `install` again. TestFlight and the App Store need the paid membership: then `ESCRIBA_EXPORT=store tool/ios/build.sh export` should write the store file. That path is **not tested**.

### A build that matches the website

1. Take the commit the site serves and merge it into the iOS branch.
2. `git diff <commit> -- lib assets pubspec.yaml` must print nothing.
3. `flutter --version` must be the version in the Cloudflare build log; the site takes the newest stable, so `flutter upgrade` usually does it.
4. `tool/ios/build.sh install`.

Known differences until they are built for iOS: sharing, links in Settings, and the cover that the website paints before Flutter starts.

## Can it be done without owning a Mac?

A Mac has to compile the app, but it can be GitHub's. The owner needs a browser and an iPad.

| Step | Forge (Linux) | GitHub macOS runner | Own Mac | Only the owner |
|---|---|---|---|---|
| Write code, analyze, run tests | yes, tested | yes | yes, tested | |
| Generate `ios/` with `flutter create` | untested | yes | yes, tested | |
| Icons, listing texts, privacy answers | yes | | yes | |
| Compile the iOS app (unsigned) | **no**: needs Xcode | yes, tested | yes, tested | |
| Run on an iPad simulator | **no** | yes, tested | yes, tested | |
| Create the signing key and certificate request | yes, with `openssl` (untested) | yes | yes | |
| Certificate and profile through Apple's API | yes in principle (untested) | yes, with fastlane (untested) | yes | needs the API key |
| Sign and export | not planned | yes (untested) | yes; tested for a development build, not for the store | |
| Upload to TestFlight | possible: Apple says its upload API works from any platform (untested) | yes (untested) | yes | |
| Live debugging on a cabled iPad | **no** | **no** | yes | |
| Membership, agreements, app record, API key | | | | browser |
| Try it with a real Pencil | | | | iPad and TestFlight |
| Submit for review | | | | browser |

What is lost without a Mac is live debugging on the iPad: each device test becomes a commit, a runner build, a TestFlight upload and an install.

Tools that build iOS apps on Linux exist (xtool, xcross), but the xcross project reports that Flutter's release compiler for iOS runs only on macOS, so they do not replace the runner.

## Results

The GitHub results come from a workflow that signed nothing and used no secrets. Standard macOS runners are free for public repositories.

The workflow is **not in the repository**: the owner allows only `release.yml` there, and wants few cloud minutes used. Its last version can be read with `git show 757fd17:.github/workflows/ios-check.yml` (from `work/native-ios`), for whoever adds iOS to `release.yml` one day.

| 2026-12-31, unsigned | GitHub `macos-26` | GitHub `xcode-27` | This Mac (Xcode 27.3) |
|---|---|---|---|
| Wait for a machine | 5 and 10 minutes | none within 15 minutes, twice; GitHub gave up | none |
| Release build for iPad | passed, job took 3 min 13 s | not run | passed in 29 s, 23 MB |
| Start on an iPad (A16) simulator | passed, job took 13 min | not run | passed |

GitHub's note on the run: "Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."

`macos-26` has Xcode 26, which Apple accepts today. From April 2027 the iOS 27 SDK is expected to be required (`docs/research/app-stores/apple.md` section 1), so `xcode-27` machines must be obtainable by then, or the owner's Mac does the release.

Also on 2026-12-31: signed with a free team, installed on the owner's iPad (A16, iPadOS 27.2) and written on with an Apple Pencil (USB-C).

Not tested anywhere yet: signing for the store, upload, signing on GitHub.

## Grading differs on macOS

At `0d1eed3`, 12 tests that the forge reports passing on Linux fail on macOS 27.3. The values are identical with Flutter 3.47.7 and 3.50.1, so the Flutter version is not the cause. Different glyph rendering is the likely reason. iOS does not behave like macOS: see "Grading inside iOS". Do not loosen the thresholds to hide it.

| Test | Measured on macOS | Needed |
|---|---|---|
| Words apart, Cyrillic | 0.9167 | at least 0.95 |
| Words apart, Macedonian | 0.8889 | at least 0.95 |
| Words apart, Hebrew cursive | 0.8922 | at least 0.95 |
| Words apart, Hebrew | ירח never accepted | every word accepted |
| Words, Hebrew | 0.9333 | at least 0.95 |
| Words, Telugu | 0.9383 | at least 0.95 |
| Words, Cyrillic cursive, one letter off | 0.2336 | at most 0.2 |
| Variant harness, half 1 | 0.0508 | at most 0.05 |
| Variant harness, half 2 | 0.0208 | at most 0.02 |
| Half-height attempt | 0.7976 | more than 0.8 |
| Stroke demo, Latin `v` | rejected | accepted |
| Arabic layout, امرأة | 45 | at least 50 |

Escriba 1.2.0 (`87b3cea`, Flutter 3.50.4) on this Mac: 11 of the 12 above fail again (variant harness half 2 now passes), together with the Amiri guide height (-0.468 against -0.470) and the two cursive tests below.

| Test, 1.2.0 | Measured on macOS | Needed |
|---|---|---|
| Latin cursive, read as its own hand | 0.909 (30 of 33) | at least 0.93 |
| French cursive, joined words | 0.0526 | at most 0.045 |
| Words apart, Hebrew | ירח, כוח, משחק, לוח שנה never accepted | every word accepted |
| Words apart, Hebrew cursive | גיטרה, עגבנייה never accepted | every word accepted |

`test/scribbles/build_test.dart` needs Lua 5.4 as `lua` on the PATH (`brew install lua@5.4`). With Lua 5.5, `tool/scribbles/build.lua` line 484 stops with "attempt to assign to const variable".

## Grading inside iOS

The original test files can run inside iOS: a file in `integration_test/` sets `Directory.current` to the checkout, which a simulator can read, and calls their `main`. Everything here ran on the iPad (A16) simulator, iOS 27.3, Flutter 3.50.4, debug build. A real iPad has not been measured.

Most tests that fail on macOS pass on iOS: Hebrew, Cyrillic and Latin cursive, joined French, the Latin v, the half-height letter (on 1.2.0). Printed Hebrew was the exception:

| | 1.2.0 | 1.2.1+7 (`4005056`) |
|---|---|---|
| Right words accepted | 480 of 534 | 512 of 534 |
| Words never accepted | ים, כוח, לוח שנה, שנה חדשה | none |
| Wrong look-alike letters accepted (`variant_harness`) | 1 of 40 | 3 of 40 |

ח lost to ת, and final ם to ס. The masks of iOS and Linux differ by a few edge pixels, and the ink was fitted to the box of the coarse skeleton, where one pixel counts. `Stage0Thresholds.fitToLines` fixed that for Hebrew. Still open: `hebrew_leaning_test` fails on iOS, because ם in ים still loses to ס.

The saved inks, masks and scores are on the branch `work/ios-hebrew-diagnosis`, which is not for merging.

## Before a tester relies on the app

- Progress is kept in `Documents/escriba.db` (design D2). Tested on a real SQLite file and seen being created on the simulator; surviving a restart on a real iPad is not confirmed yet.
- Speech uses the system's voices (design D4). On the simulator there was a voice for every language tried except Macedonian, which stays silent. Silent Mode mutes it.
- The bundle identifier is `escriba.tlatoani.net`, chosen by the owner on 2026-12-31. The launch screen is the plain colour of the desk (`#8B5A2B`, as in `web/index.html`), until the cover is drawn.
