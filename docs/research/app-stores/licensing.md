# GPL-3.0 and the app stores: the conflict, the ways out, and what this repository bundles

*Research for `openspec/changes/native-apps/`, written 2026-12-28.*

**This is not legal advice.** It is a reading of licence texts and of public history by a non-lawyer. Where the law is unsettled the text says "uncertain". The owner should have a lawyer read sections 3 and 5 before the first upload to Apple if the risk matters to them.

How far the sources were checked: the files in this repository were read directly. GitHub pages marked **[GH]** were read directly on 2026-12-28. `apple.com`, `gnu.org`, `fsf.org` and `creativecommons.org` could not be opened from this forge; facts from them are marked **[S]** (search summary), **[3P]** (another site) or **[Mem]** (memory).

## 1. Short answer

1. The owner can publish Escriba's own code on the App Store. The owner wrote all of it (section 4.1) and is not bound by the licence they give to others.
2. To make that clean, and to let anyone else do the same with a fork, add a written **additional permission** for app stores to the GPL-3.0 notice. This is what other GPL apps on the App Store do.
3. Two bundled data sets are not the owner's and carry share-alike terms that have the same kind of conflict: **KanjiVG** (CC BY-SA 3.0) and **Make Me a Hanzi** (Arphic Public License). The owner cannot give permission for them. This is the one real licensing risk, and it is uncertain, not a clear prohibition. Section 5 gives the options.
4. One font, **LXGW WenKai**, has a reserved name whose exception is written for web delivery. In a native app the subset should carry another internal name. This is cheap to fix.
5. Nothing GPL from a third party is in the iPad app. The website has carried eSpeak NG (GPL-3.0) for the downloaded voices since r2-speech (section 4.5). It must stay out of iOS.
6. Google Play has no such conflict.

## 2. The known conflict

- The GPL lets every recipient copy, change and pass on the program, and section 10 of version 3 says the distributor "may not impose any further restrictions on the exercise of the rights granted".
- Apps from the App Store come with Apple's terms: the Usage Rules of the Apple Media Services Terms and the Licensed Application End User License Agreement. They limit on which devices an app may be used and forbid passing it on. Apple also wraps the program in FairPlay copy protection. The standard agreement makes an exception "to the extent as may be permitted by the licensing terms governing use of any open-sourced components" for the ban on copying and reverse engineering [Mem; the page https://www.apple.com/legal/internet-services/itunes/dev/stdeula/ could not be opened]. The Usage Rules have no such exception.
- In May 2010 the Free Software Foundation told Apple that a port of GNU Go broke the GPL for this reason, and Apple removed the app [3P, https://lwn.net/Articles/391423].
- In January 2011 VLC was removed after a complaint from one of its own copyright holders [3P, https://9to5mac.com/2011/01/07/vlc-for-ios-removed-from-the-app-store/]. It came back in 2013 after the project relicensed its code (MPL 2.0 for the app) with the consent of its contributors [3P].
- Both cases have the same shape: **someone who held copyright in the code objected.** Apple acts on complaints from rights holders. It does not check licences itself, and no review guideline about open-source licences was found (`apple.md` section 2).

So the practical question for any part of the app is: who holds the copyright, and have they agreed?

## 3. What a sole copyright holder can do

The GPL is a licence from the author to everyone else. The author keeps every right and may give the same work to Apple under Apple's developer agreement, to the public under the GPL, and to anyone under any other terms, all at once [S, GPL FAQ: "the developer itself is not bound by it"; the same code can be released "under various different non-exclusive licenses"].

| Way | What it is | For | Against |
|---|---|---|---|
| A. Just upload | The owner uploads as copyright holder. The licence file stays as it is | No change at all | Nobody else may lawfully put a fork on the App Store. An App Store user receives the app under Apple's terms and must fetch the source to get GPL rights. Unclear to outsiders |
| **B. Additional permission (recommended)** | Keep GPL-3.0 and add a permission under section 7 of the GPL that allows distribution through app stores whose terms add restrictions, on condition that the source stays public | Stays free software. Forks can be published too. Honest about the situation. Used by others (below) | Must be worded with care. Covers only code whose authors agree |
| C. Second licence for store binaries | GPL-3.0 for the source, and a second licence (for example MPL 2.0) for the binaries sent through the App Store. This is the libsignal wording below | A known licence governs the store copy | Two licences to explain |
| D. Move to a permissive licence | MIT, BSD or Apache-2.0 for everything | No conflict left | Gives up copyleft, which the project chose on purpose |

Real wording in use, read 2026-12-28:

- **Nextcloud for iOS**, GPL-3.0 with a promise not to enforce [GH, https://raw.githubusercontent.com/nextcloud/ios/master/COPYING.iOS]:
  > "...we have committed not to pursue any license violation that results solely from the conflict between the GNU GPLv3 or any later version and the Apple App Store terms of service. In other words, as long as you comply with the GPL in all other respects, including its requirements to provide users with source code and the text of the license, we will not object to your distribution of the Nextcloud iOS app through the App Store."
- **libsignal-protocol-c**, GPL-3.0 with a second licence for store binaries [GH, https://raw.githubusercontent.com/signalapp/libsignal-protocol-c/master/README.md]:
  > "Additional Permissions For Submission to Apple App Store: Provided that you are otherwise in compliance with the GPLv3 for each covered work you convey (including without limitation making the Corresponding Source available in compliance with Section 6 of the GPLv3), Open Whisper Systems also grants you the additional permission to convey through the Apple App Store non-source executable versions of the Program as incorporated into each applicable covered work as Executable Versions only under the Mozilla Public License version 2.0 (https://www.mozilla.org/en-US/MPL/2.0/)."

A draft for Escriba, for the owner and a lawyer to edit. It is a proposal, not tested wording:

> Additional permission under section 7 of the GNU General Public License, version 3. The copyright holders of Escriba permit you to convey Escriba, or a work based on it, in object code form through an application store whose terms of service or technical measures restrict recipients in ways the License would not otherwise allow (for example the Apple App Store), provided that (a) you comply with the License in every other respect, (b) the complete Corresponding Source of exactly that version is offered to everyone, free of charge, from a public network server, and (c) the application and its store listing say where that source is. This permission covers only material whose copyright holders have granted it. It does not cover third-party material distributed with Escriba, which keeps its own licence.

Things that go with way B:

- **Decide "only" or "or later".** `package.json` says `GPL-3.0-or-later`, the content packs say `GPL-3.0-only`, and `README.md` says `GPL-3.0`. Pick one and use it everywhere.
- **Future contributors.** Today there is one author. From the first outside contribution on, that person's code needs the same permission, or it blocks the App Store build. Say in the README that contributions are accepted under GPL-3.0 with the store permission.
- **Custom licence text in App Store Connect.** Apple allows one (`apple.md` section 11). It must keep Apple's minimum terms, so it does not remove the conflict by itself [S plus inference]. It is still useful: it can say that the app is free software, name the licence and the permission, and give the source address.
- **Source and notices in the app.** The GPL asks that recipients get the licence text and a way to the source. The store build needs a screen with the GPL text, the permission, and the address of the source for exactly that version (a tag or commit).

Other GPLv3 points, both uncertain: the duty to give "Installation Information" (section 6) applies when software is conveyed together with the sale of a consumer device, which an app download is not, so it probably does not apply. Section 3 (no legal protection for technical measures) concerns the conveyor's own powers, and Apple applies the protection, not the developer.

## 4. Audit: what the repository bundles

### 4.1 The project's own work

| Part | Evidence | Licence | App Store |
|---|---|---|---|
| Dart code in `lib/` (132 files), tools in `tool/`, `web/` scripts and workers | 146 commits. Five author identities, all the same person: four share one GitHub account number, one uses a personal address. No other human author | GPL-3.0 | owner can permit |
| Commit trailers | 112 "Claude Code", 115 Claude models, 12 "OpenAI Codex", 12 "Google Antigravity" as co-authors | see below | see below |
| Content packs `assets/content/*.json` (1.5 MB) | Each declares `GPL-3.0-only` and `Unicode-3.0`. `docs/research/content-seed/README.md`: "compiled from standard reference knowledge ... No external data was downloaded"; code points from the Unicode database | GPL-3.0; Unicode licence for character data (permissive) | owner can permit |
| `assets/content/enrichment.json` | "CC0-1.0 / GPL-3.0 (original Escriba linguistic curation)" | own | fine |
| Hangul references `assets/refs/hangul` | `NOTICE.txt`: original work, positions fitted to Gowun Dodum outlines, "no outline data is stored here" | GPL-3.0 | fine |
| Arabic references `assets/refs/arab` (577 files in all reference sets) | Each file: "escriba Arabic strokes, fitted to Amiri; order after: ..." three books and one database, which `docs/research/arabic-stroke-order/ductus.json` records as "Read as a source, nothing copied" and "Used for measurement only" | GPL-3.0 | fine; one uncertain point below |
| Basic strokes `assets/refs/strokes` | `NOTICE.txt`: drawn by `tool/refs/basic_strokes.lua`, no upstream data | GPL-3.0 | fine |
| Hebrew references `assets/refs/hebr` | `NOTICE.txt`: order after how-to-write-letters, MIT, Copyright (c) 2026 Moti Sorkin; fit to Noto Sans Hebrew by escriba | GPL-3.0, with the MIT notice kept | fine. MIT was not an accepted licence for data before; the owner decided on 2026-12-31 to show this order, as beta and never graded |
| Models for Hangul, Arabic, Cyrillic, Devanagari, Hebrew (`assets/models`) | `LICENSE.txt`: trained by `tool/ml/train_export_onnx.lua` from own strokes and font prototypes | GPL-3.0 | fine |

Uncertain points in the project's own work:

- **Work written with AI tools.** Most commits name an AI tool as co-author. Whether such text has copyright at all differs by country and is unsettled. The usual terms of these tools leave the output to the user [Mem; not checked for each tool]. For the App Store this is not a blocker: no third party gains a claim through it. It could weaken the owner's own ability to enforce the GPL on those parts.
- **Strokes fitted to font outlines.** `tool/refs/arabic` reads Amiri's outlines to place the strokes, and the Hangul tool reads Gowun Dodum's. Both fonts are under the Open Font License, which allows use and bundling freely and restricts only the fonts themselves. Whether a centre line fitted to an outline is a "modified version" of a font is uncertain and unlikely. If it were, the result would have to stay under the Open Font License, which does not hinder the App Store.
- **Word lists.** Lists such as HSK 1 or JLPT N5 are used as guides for which words to teach. Short lists of common words are generally facts, not protected works. Low risk.

### 4.2 Packages (from `pubspec.lock`, 2026-12-28)

| Package | Version | Licence | Source of licence |
|---|---|---|---|
| Flutter SDK, `material_ui` 1.14.0, `cupertino_ui` 1.1.8 | 3.47.7 here | BSD-3-Clause | pub.dev score tags, read 2026-12-28 |
| `clock` | 1.1.3 | Apache-2.0 | same |
| `fsrs` | 2.0.1 | MIT | same |
| `idb_shim` | 2.11.7 | BSD-2-Clause | same |
| `sembast` (through idb_shim) | 3.10.3+1 | BSD-3-Clause | same |
| `synchronized` (through sembast) | 3.6.1+3 | MIT | same |
| `perfect_freehand` | 2.5.2+1 | MIT | same |
| `web` | 1.1.2 | BSD-3-Clause | same |
| `intl`, `collection`, `characters`, `meta`, `path`, `vector_math`, `async` | various | BSD-3-Clause family [Mem for those not listed above] | |
| Port of hanzi-writer's stroke matcher in `lib/grading/stroke_order.dart` | n/a | MIT, Copyright (c) 2014 David Chanin; notice kept in the source | file read |

All are permissive and compatible with GPL-3.0 and with the App Store. Their duty is that the notices travel with the binary. Flutter collects package licences into a `NOTICES` asset by itself; the hanzi-writer notice is not a package and must be added by hand (`native-port.md` section 6). The planned native packages are also permissive: `flutter_tts` (MIT), `path_provider` (BSD-3-Clause), `idb_sqflite` (BSD-2-Clause).

### 4.3 Fonts (`assets/fonts`, 2.5 MB, all subsetted)

All ten are under the SIL Open Font License 1.1, which allows bundling with software of any licence and forbids only selling the fonts alone.

| File | Copyright line in the bundled licence | Reserved name? |
|---|---|---|
| `Kalam-Regular.ttf` | 2014, Indian Type Foundry | none stated |
| `Caveat-Bold.ttf` | 2014 The Caveat Project Authors | none |
| `NotoSans`, `NotoSansHebrew`, `NotoSansDevanagari` | 2022 The Noto Project Authors | none |
| `Amiri-Regular.ttf` | 2010-2022 The Amiri Project Authors | none |
| `KleeOne-Regular.ttf` | 2020 The Klee Project Authors | none |
| `GowunDodum-Regular.ttf` | 2021 The Gowun Dodum Project Authors | none |
| `LXGWWenKaiTC-Regular.ttf` | 2024 The LXGW WenKai Project Authors | none |
| **`LXGWWenKai-Regular.ttf`** | 2021-2026 LXGW, "with Reserved Font Name '霞鹜', '霞鶩', '落霞孤鹜', '落霞孤鶩' and 'LXGW'" | **yes** |

The Open Font License says a modified version may not use a reserved name. A subset is a modified version. LXGW adds a permission: the names may stay "in Modified Versions subsetted or converted to other formats (e.g., WOFF/WOFF2) solely for web font delivery, provided such Modified Versions are not made available as installable desktop fonts". The PWA fits that. A font file inside an iOS or Android app is arguably not "web font delivery". The subset keeps its name table (`--name-IDs='*'` in `assets/fonts/script/SOURCES.txt`), so it still calls itself LXGW WenKai.

Fix, either one: give the subset a different internal name when it is built (`tool/fonts/subset.sh`), which the licence allows without asking; or ask the author for a written yes. Uncertain how strictly this would be read; the rename removes the question.

The licence texts in `assets/fonts/**/OFL-*.txt` are not in the `flutter: assets:` list of `pubspec.yaml`, so they are not inside the built app. The licence asks that each copy of a font comes with its copyright notice and licence. The name tables inside the font files carry them, which the licence accepts; adding the texts to the licence screen makes it plain.

### 4.4 Third-party stroke data: the uncertain part

| Data | Where | Holder | Licence | Notices bundled? |
|---|---|---|---|---|
| KanjiVG r20250816 | `assets/refs/kanji` (244 KB), `assets/refs/kana` (876 KB); `jpan.onnx` is trained from it | Ulrich Apel and the KanjiVG contributors | Creative Commons Attribution-ShareAlike 3.0 | yes: `ATTRIBUTION.txt` and the full licence are in the asset folders |
| Make Me a Hanzi `graphics.txt`, through hanzi-writer-data 2.0.1 | `assets/refs/han` (332 KB); `hans.onnx` and `hant.onnx` are trained from it | Arphic Technology (fonts), Shaunak Kishore (derived strokes) | Arphic Public License | yes: `NOTICE.txt`, `ARPHICPL.TXT`, `MMAH-COPYING.txt` |
| AnimCJK `graphicsZhHant.txt`, commit 5bcfadee (added 2026-12-31) | `assets/refs/hant` (3 files) | Arphic Technology (fonts), Make Me a Hanzi, FM&SH (AnimCJK) | Arphic Public License | yes: `NOTICE.txt`, `ARPHICPL.TXT`, `ANIMCJK-COPYING.txt`; every file made from Arphic data says in `modified` when and how it was changed |

See section 5.

### 4.5 Audio

- **Changed by r2-speech, on the website only:** `tool/tts/runtime.sh` puts ONNX Runtime Web (MIT) and eSpeak NG (GPL-3.0) into `build/web/workers/voice/` as files of their own, with `NOTICE.txt` and the licence texts. Neither is in the repository, and `tool/ios/build.sh` does not run it. The rest of this item describes the time before.
- **Nothing is bundled.** No espeak-ng, no Piper engine, no ONNX runtime and no voice file is in the repository or in the build. `web/workers/tts_worker.js` contains a catalogue of Piper voice addresses on Hugging Face and code that would run them, but nothing loads the ONNX runtime it needs, so that path never runs today (`native-port.md` 2.2). Speech comes from the browser's own voices.
- The existing proposal `fluid-learning-tts-and-ml` speaks of "`piper1-gpl` / `espeak-ng` WASM (GPLv3)". **If either were ever built into the iOS app, the App Store route would be closed**, because they are GPL code owned by others and the owner cannot give permission for them. The native app must use system voices, or an engine under a permissive licence.
- Piper voices have their own licences, set by the data each was trained on, and some forbid commercial use [Mem]. Any future download of voices needs a check per voice. The native plan avoids the question by using system voices.

### 4.6 Other

- App icons in `web/icons` are generated by `tool/pwa/generate_icons.go` (own work).
- The settings page lists "Flutter, Flame" as attributions. Flame is not a dependency; remove it from the list.

## 5. The two share-alike data sets

**Why they are a question.** Both licences say, like the GPL, that whoever passes the work on may not add restrictions:

- CC BY-SA 3.0, section 4(a), as bundled in `KANJIVG-COPYING.txt`: "You may not offer or impose any terms on the Work that restrict the terms of this License or the ability of the recipient of the Work to exercise the rights granted", and "You may not impose any effective technological measures on the Work that restrict the ability of a recipient of the Work from You to exercise the rights granted".
- Arphic Public License, section 5, as bundled in `ARPHICPL.TXT`: "You may not impose any further restrictions on the recipients' exercise of the rights granted herein."

Creative Commons' own wiki on technical protection measures is reported to name the App Store as an example where "distribution of CC-licensed materials via the App Store may constitute a violation of the license" [S, https://wiki.creativecommons.org/wiki/4.0/Technical_protection_measures; not read directly].

**Why it is uncertain and not a clear prohibition.**

- Apple's copy protection encrypts the program code. Data files inside an app are not encrypted [Mem]. The JSON files stay readable to anyone who opens the package.
- The data are separate files beside the program, not part of it (`assets/refs/han/NOTICE.txt` says so).
- The same files are served openly by the PWA and are in the public source.
- Apps that bundle KanjiVG or hanzi-writer data have been on the App Store for years [Mem; no list was collected]. That shows practice, not permission.
- Only the holders could complain: the KanjiVG project and Arphic Technology or the Make Me a Hanzi author. A complaint would lead to a removal request, not to an automatic penalty. This is still the owner's risk to judge.

**Options.**

| Option | Effect on the learner | Cost | Removes the question? |
|---|---|---|---|
| 1. Ship as it is, with full notices, the licence texts in the licence screen and a link to the plain data | none | none | no; accepts the uncertainty |
| 2. Ask the holders in writing (KanjiVG's maintainers; Make Me a Hanzi's author) whether they object to App Store distribution with open data | none | a letter each, and waiting | yes for the one who answers yes; Arphic itself is unlikely to answer |
| 3. On iOS, leave these two data sets out of the app and fetch them from the project's own site when Japanese or Chinese is first opened | first use of those scripts needs a connection; the app is no longer network-free, so privacy answers must mention the download | 2 to 3 days | largely: the data then never pass through Apple |
| 4. Replace them with strokes drawn for Escriba, as was done for Hangul and Arabic | none once done | large: 211 kana are feasible, thousands of characters are not quick | yes |

The models `jpan.onnx`, `hans.onnx` and `hant.onnx` are numbers trained from the data. Whether trained numbers are an "adaptation" of the data is unsettled. `assets/models/LICENSE.txt` already states the sources. Under option 3 or 4 they would be treated like the data they come from.

Recommendation for the plan: option 1 for the first TestFlight builds, with option 2 sent at once (it costs two letters), and the decision between 1 and 3 taken by the owner before the public release. The OpenSpec change records it as an open decision (`design.md`, D3).

## 6. Google Play

No conflict of this kind is known for Google Play [Mem; the distribution agreement could not be opened]. Its terms do not forbid recipients from copying or changing an app, and Android lets users install a changed build. The share-alike data raise no question there. The notices, the licence screen and the source link are needed all the same.

## 7. What to do, in order

1. Owner: choose way A, B, C or D. This plan assumes B.
2. Owner: choose `GPL-3.0-only` or `GPL-3.0-or-later`.
3. Write the permission into a file beside `LICENSE` and name it in the README, in `package.json` and in the content packs' licence field.
4. Add a licence and source screen to the app: GPL text, the permission, every notice of section 4, the source address of the exact version.
5. Rename the LXGW WenKai subset, or get the author's yes.
6. Owner: write to KanjiVG and to the Make Me a Hanzi author (option 2), and decide between options 1 and 3 before public release.
7. Keep a rule in the spec: no third-party GPL or share-alike code in the native binary, and a licence check for every new package and data set.
8. Correct the attribution list (remove Flame, add hanzi-writer and the packages).
