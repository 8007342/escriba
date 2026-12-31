# Keeping progress in the learner's own Google or Apple storage

Research, 2026-12-31. Nothing was created, configured or signed in to. No code or spec was changed. The owner's steps are in `plan/google-sign-in.md` and `plan/apple-sign-in.md`.

How far each fact was checked:

- **[V]** read on the vendor's own page on 2026-12-31
- **[S]** seen only as a search summary of the vendor's page, because the page could not be opened from the forge
- **[R]** reported by other developers, not by the vendor
- **[I]** our own conclusion
- **[T]** must be tried on a device before anything is built on it

## 1. Short answer

1. **A progress file first** (save and open). It needs no account, works everywhere and is the way out when the rest fails. Two specs already promise it, and the app no longer has it (section 8).
2. **Google Drive on the web second.** One setup serves iPad, desktop and Android browsers, costs nothing and needs no scope review. Its weak point: with no server the permission lasts about an hour, and each renewal needs a tap. So it must be a **"save to my Google Drive" button**, not silent syncing.
3. **iCloud with the native iPad app third.** There it needs no sign-in button and syncs by itself. The web app can then open the same iCloud data with a sign-in that lasts up to two weeks.
4. **Native Android:** rely on Android's own backup at first. Add Drive only if learners ask for syncing.

Two things must be tried on the owner's iPad before the Google button is built: whether Google's window reports back to the installed web app, and whether Google accepts the safer sign-in flow without a secret (section 2).

## 2. Google on the web

### Which flow

| Flow | Without a server? | Lasts | Finding |
|---|---|---|---|
| **Token model** (`initTokenClient`, Google's library, opens a window) | yes | "short"; Google's examples show 3600 and 3920 seconds [V1, V4] | **Recommended, if it passes the iPad test** |
| Same grant by hand, with a full-page redirect | yes | the same | Fallback. Google keeps it "only for legacy support and troubleshooting" and discourages it [V4] |
| Authorization code flow with PKCE, exchanged in the browser | **documents disagree** | could stay connected | Try it once we have a client ID [T] |
| Authorization code flow with a small server | no | could stay connected | Rejected: it needs a secret, and learners' tokens would pass through our server |

- Google's comparison table is plain: the token model gives no refresh token, needs the user present, needs no backend, and has the "least" security of the two [V2].
- Google's own pages disagree about the code flow:
  - The JavaScript page (updated 2026-12-04) calls the implicit grant "insecure" for single-page apps and recommends the code flow with PKCE [V4].
  - The code flow guide it points to requires "an endpoint on your backend server" [V3].
  - The token request page lists `client_secret` as "Optional" [V5], and the console help says JavaScript apps "do not use client secrets" [V8].
  - Google's machine-readable configuration lists only methods that use a secret [V6]. Developers report the error "client_secret is missing" for web clients [R1].
- The token endpoint does answer cross-origin requests from our address [V, checked with an empty preflight request]. That does not show it accepts an exchange without a secret.

**If Google accepts PKCE without a secret and gives a refresh token,** the learner could stay connected. We would then have to store a long-lived key in the browser, which is a separate safety decision.

### What renewing needs

- "A user gesture such as button press or clicking on a link is required to request and obtain a new, valid access token" [V2]. The library no longer renews by itself [V7].
- With `prompt: ''` the learner is "prompted only the first time your app requests access" [V9]. The comparison table says consent is needed "for every token request, including replacing expired tokens" [V2]. We read this as: a tap and a window every time, the permission question only the first time [I, T].

**So a purely client-side app cannot stay connected with the documented token model.**

### What the learner will experience

- **First time:** taps "Keep my progress in Google Drive", reads what is stored, picks an account, signs in if needed, and allows one permission: "See, create, and delete its own configuration data in your Google Drive" [V10].
- **Within the hour:** saving works by itself.
- **After about an hour, or after closing the app:** practice goes on as normal and nothing is lost. A quiet line says "saved here; last saved to Drive yesterday". Saving again takes a tap. A Google window opens and probably closes by itself, or asks which account to use when there are several [I, T].
- The app must never open that window without a tap, and never in the middle of practice.
- We keep the token in memory only, so closing the app forgets it.

### iPad: Safari and the installed app

This is the largest risk.

- Google's list of supported browsers includes Safari on iOS, with the note "Due to ITP redirect mode is required for iOS" [V11]. That table is about the *Sign in with Google* button. The token model supports "only the dialog UX" [V1], so it has no redirect mode.
- Developers report that Google's window sometimes never reports back on iPhone [R2], and that the return to a home-screen app is doubtful [R3]. One of these reports was never tested on a device. A third report, on Apple's forum, concerns native apps with an embedded web view, not web apps [R4]. **None of this proves that it works or fails for us.**
- A home-screen app keeps its cookies and storage apart from Safari [S1]. The learner has to sign in to Google once inside the installed app. The progress stored in Safari and in the installed app is separate too, so to us they are two devices.
- Safari deletes a site's stored data after seven days of Safari use without a visit. Home-screen apps are exempt [S1]. This is a good reason to offer a backup at all.
- Safari blocks windows that do not open directly from the tap [R5]. The Google library must be loaded before the tap.

Rules for the build:

1. Load Google's script only when the learner opens the "keep my progress" page. Someone who never opens it makes no request to Google.
2. Call `requestAccessToken` directly in the tap.
3. Handle `popup_failed_to_open` and `popup_closed` [V9], and add our own time limit, since a lost window may report nothing.
4. The site sends no `Cross-Origin-Opener-Policy` header today (checked). Google asks for `same-origin-allow-popups` [V12]. A stricter value, for example to speed up Flutter with threads, would break sign-in.
5. The service worker already ignores other origins, so Drive requests are never cached.

## 3. The app folder in Google Drive

- **Scope:** `https://www.googleapis.com/auth/drive.appdata`, and nothing else. It is **non-sensitive** [V13, V14].
- No email or profile is needed. `about.get` accepts this scope [V15], so the app may be able to show which account is connected [T].
- The folder is hidden from the learner and from other apps. Files in it cannot be shared or put in the bin; deleting is final [V13].
- **It counts toward the learner's Google storage** (hidden app data) [S2]. Our files are small (section 8).
- **Quotas:** 1,000,000 units a minute per project and 325,000 per user. A listing costs 100 units and a write 50 [V16]. The standard tier "never produces a charge" [V17]. The 5,000 requests a day in the same page apply to AI tool servers, not to us.

### Verification and limits before it

- Apps with only non-sensitive scopes are not required to go through app verification [V18].
- Showing the name "Escriba" and a logo needs the lighter **brand verification**: usually a few minutes, or 2 to 3 business days when a person looks at it [V19]. Without it the learner sees only the domain [V20].
- **While "Testing":** at most 100 listed test users, a warning, and permission that ends after seven days [V21].
- **"In production":** open to anyone. The 100-user cap applies to apps that show the "unverified app" screen, which comes from sensitive or restricted scopes [V21, V22]. We should not meet it [I].
- One help page says the cap goes only after verification [V23]. That sentence is about testing projects. Brand verification removes the doubt.

### Disconnecting and deleting

| What the learner does | What happens |
|---|---|
| "Stop using Google Drive" in Escriba | We delete our files if asked, then call `revoke`. This needs a valid token, so possibly one more tap [V9] |
| Drive > Settings > Manage apps > Options > Disconnect from Drive | Access ends. "The application data folder is deleted when a user uninstalls your app from their My Drive" [V13] |
| Drive > Settings > Manage apps > delete hidden app data | The data goes. Google's help gives this path up to "Manage apps" [V24]; the last button is from memory |
| Google Account > linked apps > Remove access | Access ends [V25]. Google does not say whether the hidden data goes too, so our text must not promise it |

Never rely on `revoke` to delete: delete first, then revoke.

## 4. Consent screen, domain and pages

- The console needs an app name, a support email, a home page, a privacy policy, the authorized domain `tlatoani.net` and a contact address [V12, V20]. Home page and privacy links are required for external apps in production [V20].
- **Domain:** proved in Google Search Console by an account that is also owner or editor of the Cloud project. Google wants the registrable domain, so `tlatoani.net`, not the subdomain [V19]. This takes one DNS record in Cloudflare.
- **Home page:** public, describes the app and why it asks for data, links to the privacy policy, does not redirect [V26].
  - Escriba's start page is drawn on a canvas, so an automatic check may find no text or link in it [I]. Make a plain page, for example `/about`, or put real text in `index.html`.
- **Privacy policy:** its own HTML page on the same domain, saying what is accessed, how it is used, stored, shared, protected and deleted [V27].
  - The site has none yet. `native-apps` already plans `web/privacy.html`.
  - Cloudflare redirects `/privacy.html` to `/privacy` [V28]. Register the short address.
  - Until the file exists, unknown paths return the start page (`wrangler.jsonc`), so a missing policy looks present to a quick check.
- **Children:** an app "directed primarily at children" must not use Google sign-in or any API that reads account data. A mixed-audience app may offer it if everything works without it [V29]. Escriba has a child profile, so **hide the Google button for child profiles** and keep describing Escriba as an app for adults first. That is our cautious reading, not legal advice.
- School and work accounts can be blocked by their administrator.
- Use a separate Cloud project for testing; Google's policy requires it for production apps [V30].
- A client unused for six months can be deleted, with 30 days to restore it [V30].

## 5. Apple

### The web app

Sign in with Apple only tells a site who someone is. The storage is **CloudKit JS**, which has its own iCloud sign-in and opens the same private database as a native app [V31].

- **No server and no secret.** The page uses an API token made in the CloudKit Console. It is meant for websites and can be limited to our domain [V32].
- **Needs:** an active Apple Developer Program membership [V33], a container, and a schema deployed to production [V34]. Apple's text says "you must have an existing CloudKit app" [V31]. A container can be registered on Apple's website without a Mac [V35]. Whether the web part then works before any app is in the store is not stated [T].
- **The container name is permanent**: it cannot be renamed or deleted [V33]. Xcode's default is `iCloud.` plus the bundle identifier, which the owner has not chosen yet.
- **How long it lasts:** 30 minutes, or **two weeks** if the learner ticks "Keep me signed in" [V36]. This is from Apple's archived but still published reference.
  - Every answer replaces the token [V36]. It is not stated whether the two weeks start again each time.
  - Between visits, CloudKit JS keeps the session with the `persist` setting [V37]. Safari may shorten that [T].
- **iPad:** the default sign-in window has the same weakness as Google's; one project reports it never finishes on iPad Safari [R6]. Apple documents a way without a window: a **redirect address** set with the token [V32, V36]. That makes Apple's web route the more solid one on iPad, on paper [I, T].
- **Quota:** it counts toward the learner's iCloud storage, and the developer portal does not show it [V38]. A record holds up to 1 MB and an attached file up to 50 MB [V39]. A full account returns an error that we must show.
- **Deletion:** Apple asks for an easy way in the app to delete the data [V40]. Learners can also delete it under iPad Settings > their name > iCloud > storage [S3].

### The native iPad app

- **No sign-in button.** The app uses the iCloud account already on the iPad. If there is none, private data is unavailable [V38] and the app stays local.
- **It shares data with the web app** when both use the same container and the production environment [V31].
- iCloud's simpler key-value store holds 1 MB in 1024 keys [V41], and we found no web access to it. Use CloudKit.
- The iPad's own backup already saves progress for a new iPad with no code (`docs/research/app-stores/native-port.md`). CloudKit adds *syncing* between devices.
- Flutter has no official CloudKit package [I], so this needs a small piece of Swift, and the iCloud capability that step 8 of the `native-apps` owner checklist now says to leave out.

### App Review Guideline 4.8

- An app that uses a third-party login such as Google "to set up or authenticate the user's primary account" must also offer an equivalent private login. A primary account identifies the learner and gives access to features [V42].
- A Drive backup is arguably not a primary account, but a reviewer may see a Google button and disagree [I].
- **iCloud alone is not a third-party login, so leave Google out of the iPad app** and the question never comes up. Progress can still move by file.
- 5.1.1(v): people must be able to use the app without a login, and an app with account creation must offer deletion [V42].

## 6. Google on native Android

- **Asking again:** Play services checks whether the permission was given before. If so, "the requested tokens will be returned in the result", with no window [V43]. The learner is asked once per device. The app calls the same method again whenever it needs a new token [S4].
- **Needs:** its own Android client ID (package name and signing certificate), Play services on the device, and the `INTERNET` permission that `native-apps` forbids.
- **Permission is shared:** agreeing on the web counts for the Android app of the same Cloud project [V44].
- **Is the folder shared too? Not settled.**
  - Google says only "the application that created the data" can reach it [V13], and elsewhere treats all clients of a project as one application [V44]. That suggests yes.
  - Developers report the opposite: one folder per client ID [R7, R8]. One of them saw no data arrive on the other platform.
  - Test with two client IDs of one project before promising web-to-Android syncing [T].
- **Android Auto Backup:** up to 25 MB per app in a private part of the learner's Google account, not counted in their storage. Only the latest copy is kept [S5].
  - It needs no sign-in in the app and no code beyond choosing what to include. It runs by itself, and only if the learner has device backup on.
  - It restores on a new or reset device. **It does not sync** two devices, and the web app cannot read it.

## 7. The ways compared

| | Asked again | Owner's work | Cost | Main doubt |
|---|---|---|---|---|
| **File**, everywhere | never; the learner moves the file | none | 0 | the learner must remember |
| **Google**, desktop web | a tap about every hour of use, and after reopening | Cloud project, domain, two pages, brand check | 0 | none large |
| **Google**, iPad web | the same | the same setup | 0 | does the window report back? |
| **Google**, Android browser | the same | the same setup | 0 | none known |
| **Apple**, iPad and desktop web | every 30 minutes, or up to 2 weeks | membership, container, schema, token | 99 USD a year (recorded as held) | does it work before an app exists? |
| **Apple**, iPad native | never | the same container, plus the app | the same membership | Swift code needed |
| **Google**, Android native | once per device | an Android client, plus the app | 25 USD once for the store | is the folder shared with the web? |
| **Android Auto Backup** | never | none | 0 | a backup, not syncing |

**Order:** file, Google on the web, iCloud with the native iPad app and then on the web, Drive on native Android only if asked for.

Google goes before Apple on the web because it reaches every platform, costs nothing and locks in no permanent name. **If the iPad test fails for both the window and the redirect,** swap them: settle the bundle identifier and do Apple's web route first, since iPad matters most.

### One interface behind all of them

    abstract class ProgressStore {
      Future<StoreStatus> status();          // off, connected, needs a tap, full
      Future<void> connect();                // only from a tap
      Future<List<SnapshotInfo>> list();
      Future<Uint8List> read(String id);
      Future<void> write(String deviceId, Uint8List snapshot);
      Future<void> deleteAll();
      Future<void> disconnect();
    }

`FileStore`, `DriveStore` and `CloudKitStore` sit behind it. The snapshot format and the merging are pure Dart, know nothing about Google or Apple, and are tested without a browser. `Repository` stays the only thing practice uses.

## 8. What to store and how to merge

### What goes in

| Stored now | In the snapshot? |
|---|---|
| Profile (languages, scripts, interests, settings) | yes |
| Item states (`allItemStates`) | yes: this is the progress |
| `proficiency`, `practiceDays`, style votes, preference ratings and models | yes |
| `practiceFocus` | no: what one device is doing now |
| `localHandBank`, `handReader`, `inkGaps` | **no:** specs and Settings say they stay on the device; they are learned again quickly |
| Attempts with raw ink; `attemptRatings` (keyed by local attempt numbers) | **no:** large and personal, and not needed for scheduling |

Add a format version, a random device id, and the time of saving.

**Size.** With invented data in the real record shape, 1,000 items with a full history of 20 attempts each came to 6.7 MB of JSON and **1.4 MB compressed**. Most learners will be far below that. Google's simple upload takes up to 5 MB [V45]. For Apple, attach the snapshot as a file because a record holds only 1 MB. Raw ink takes 16 bytes per point, so thousands of attempts reach tens of MB.

### Two devices

**One snapshot per device, never one shared file.** Each device writes only its own and reads all of them, so no device can overwrite another. This needs no locking.

1. Read all snapshots. Leave alone any with a newer format, and ask the learner to update the app.
2. Merge them with the local data, store the result, then write our own snapshot.
3. Each snapshot holds the whole merged state, so ones older than about six months can be removed.

| Data | Rule |
|---|---|
| Item on one side only | take it |
| Item where one side already contains the other's latest attempt | take the side that is further on |
| Item practised on both sides separately | keep the higher mastery state, the **earlier due date**, and the newest 20 of both attempt lists. The worst case is one review too many |
| Extra cards per item (`facets`) | the one reviewed last |
| Practice days | all of both |
| Proficiency per script | the one with more attempts; lapses and dropped items joined |
| Settings and scripts | the side changed last, setting by setting. Removing a script never removes its item states |
| Style votes and ratings | the side with more |

Merging must give the same result in any order and when repeated. Test that with random data.

Found while reading the code, to fix before building:

- **Attempt times carry no time zone.** They come from the device's local clock and are written with `toIso8601String()`, so two devices in different zones would sort wrongly. Store UTC.
- **Settings have no "changed at" time.** Add one.
- **Replaying attempts cannot rebuild the exact state**, because the attempt record holds neither the facet nor some of the options used. So merge states, as above, rather than histories.
- **The export is gone.** `learner-profile` requires export to a file and `native-apps` requires export and import, but commit `88c64e8` removed the export from `lib/`. `docs/research/level-and-pace` still says it exists.

### Offline

Practice never waits for the network. The app saves locally as today and marks "not yet in Drive". When online and connected it saves at the end of a session; otherwise it waits for a tap.

### "Erase all my data"

1. Erase this device at once, even offline.
2. If connected, ask: "Also erase the copy in your Google Drive?" That needs a valid token, so possibly a tap.
3. Delete every snapshot and leave one small marker holding only the time of erasing. Without it another device would put everything back.
4. A device that finds the marker asks: "You erased your progress on another device. Erase it here too, or keep it?" It uploads nothing until answered.
5. If the copy cannot be deleted now, say so and show the path in Google Drive. Never say "all erased" while a copy remains.

"Remove everything, including the marker" belongs under "Stop using Google Drive".

## 9. Conflicts with our promises, and the smallest changes

| Where | Now | Smallest change |
|---|---|---|
| `design-learning-runtime`, `learner-profile`, Purpose | "It works with no account and no network, and data is exported only when the learner asks." | Add: "or saved to the learner's own cloud storage after they turn that on" |
| Same, "No data leaves the device by default" | "...unless the learner explicitly exports them" | "...unless the learner explicitly exports them **or turns on saving to their own cloud storage. Ink SHALL NOT be included, and until it is turned on no request SHALL be made to the storage provider**" |
| Same, "Export and reset" | "erase all local data" | Add the erase rules of section 8 |
| Same, `design.md` Non-Goals | "cloud sync" | No change: it stays out of *that* change. The new change refers to it |
| `personal-hand` spec, and `reads-your-hand` | the personal model stays on the device | **None**, since we leave it out |
| `personal-hand` proposal, out of scope | "accounts, or any server" | None: still no account with us and no server of ours |
| `native-apps`, "no network and no permission" | "SHALL make no network request" | None for the first release. When iCloud is added: "...no network request **other than the system's iCloud, once the learner turns it on**". Android keeps its ban on `INTERNET` until Drive is wanted there |
| `native-apps` `store-distribution`, privacy scenario | the page "says that nothing is collected" | Keep it, and add that optional saving goes to the learner's own account and the project cannot read it |
| Settings page | "everything stays on this device" | Keep it while saving is off. While on: "also saved in your Google Drive" |

Suggested sentence for the site and the app:

> Escriba needs no account and keeps your progress on your device. If you choose to, it can also keep a copy in your own Google Drive or iCloud. We have no server and never see it.

Say "never see it" only if we also collect no error reports that contain progress.

**Naming:** this is permission to use storage, not an account with Escriba. "Keep my progress in Google Drive" is clearer than "Sign in with Google", and avoids suggesting an account.

## 10. Try before building

1. **iPad, Safari and installed app:** does the token window open, report back, and close by itself the second time? Try after an hour, after a restart, and with two Google accounts.
2. The same with a full-page redirect.
3. Does the code exchange with PKCE work without a secret, and does it give a refresh token?
4. Do two client IDs of one Cloud project see the same app folder?
5. What does the consent screen show before and after brand verification?
6. Later: CloudKit JS on iPad with a redirect address; how long the session really lasts; whether it works before an app is in the store.

1 to 3 need only a client ID and a small test page.

## 11. Sources

All read 2026-12-31. The date in brackets is the page's own "last updated".

**Google**

- V1 Token model (2026-05-26): https://developers.google.com/identity/oauth2/web/guides/use-token-model
- V2 Choosing a model (2026-05-26): https://developers.google.com/identity/oauth2/web/guides/choose-authorization-model
- V3 Code model (2026-10-29): https://developers.google.com/identity/oauth2/web/guides/use-code-model
- V4 OAuth for JavaScript apps (2026-12-04): https://developers.google.com/identity/protocols/oauth2/javascript-implicit-flow
- V5 OAuth for web servers (2026-12-10): https://developers.google.com/identity/protocols/oauth2/web-server
- V6 Configuration file: https://accounts.google.com/.well-known/openid-configuration
- V7 Migration guide (2026-10-28): https://developers.google.com/identity/oauth2/web/guides/migration-to-gis
- V8 Manage OAuth clients: https://support.google.com/cloud/answer/15549257
- V9 Library reference (2025-08-20): https://developers.google.com/identity/oauth2/web/reference/js-reference
- V10 Scope texts: https://developers.google.com/identity/protocols/oauth2/scopes
- V11 Supported browsers: https://developers.google.com/identity/gsi/web/guides/supported-browsers
- V12 Setup (2026-11-18): https://developers.google.com/identity/oauth2/web/guides/get-google-api-clientid
- V13 App data folder (2026-09-03): https://developers.google.com/workspace/drive/api/guides/appdata
- V14 Drive scopes: https://developers.google.com/workspace/drive/api/guides/api-specific-auth
- V15 `about.get`: https://developers.google.com/workspace/drive/api/reference/rest/v3/about/get
- V16 Drive quotas (2026-12-12): https://developers.google.com/workspace/drive/api/guides/limits
- V17 Usage tiers: https://developers.google.com/workspace/guides/quota-usage-tiers
- V18 Verification: https://support.google.com/cloud/answer/13463073
- V19 Brand verification (2026-11-18): https://developers.google.com/identity/protocols/oauth2/production-readiness/brand-verification
- V20 Branding page: https://support.google.com/cloud/answer/15549049
- V21 Audience page: https://support.google.com/cloud/answer/15549945
- V22 Unverified apps: https://support.google.com/cloud/answer/7454865
- V23 When verification is not needed: https://support.google.com/cloud/answer/13464323
- V24 Drive: apps https://support.google.com/drive/answer/2523073 and clearing storage https://support.google.com/drive/answer/6374270
- V25 Linked apps: https://support.google.com/accounts/answer/13533235
- V26 Home page rules: https://support.google.com/cloud/answer/13807376
- V27 Privacy policy rules: https://support.google.com/cloud/answer/13806988
- V29 User data policy (2024-02-15): https://developers.google.com/terms/api-services-user-data-policy
- V30 OAuth policies: https://developers.google.com/identity/protocols/oauth2/policies
- V43 Android `AuthorizationClient` (2025-07-23): https://developers.google.com/android/reference/com/google/android/gms/auth/api/identity/AuthorizationClient
- V44 Cross-client identity (2026-11-18): https://developers.google.com/identity/protocols/oauth2/cross-client-identity
- V45 Uploads (2026-09-03): https://developers.google.com/workspace/drive/api/guides/manage-uploads

**Cloudflare**

- V28 HTML addresses: https://developers.cloudflare.com/workers/static-assets/routing/advanced/html-handling/

**Apple**

- V31 CloudKit JS: https://developer.apple.com/documentation/cloudkitjs
- V32 API token: https://developer.apple.com/documentation/cloudkit/obtaining-an-api-token-for-an-icloud-container
- V33 Enabling CloudKit: https://developer.apple.com/documentation/cloudkit/enabling-cloudkit-in-your-app
- V34 Deploying the schema: https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema
- V35 Creating a container: https://developer.apple.com/help/account/identifiers/create-an-icloud-container/
- V36 Web token lifetime (archived reference): https://developer.apple.com/library/archive/documentation/DataManagement/Conceptual/CloudKitWebServicesReference/SettingUpWebServices.html
- V37 `persist`: https://developer.apple.com/documentation/cloudkitjs/cloudkit/configure
- V38 Private database: https://developer.apple.com/documentation/cloudkit/ckcontainer/privateclouddatabase
- V39 Size limits (archived, 2016): https://developer.apple.com/library/archive/documentation/DataManagement/Conceptual/CloudKitWebServicesReference/PropertyMetrics.html
- V40 Deleting data: https://developer.apple.com/documentation/cloudkit/responding-to-requests-to-delete-data
- V41 Key-value store: https://developer.apple.com/documentation/foundation/nsubiquitouskeyvaluestore
- V42 App Review Guidelines 4.8 and 5.1.1(v): https://developer.apple.com/app-store/review/guidelines/

**Search summaries only; open these in a browser before relying on them**

- S1 WebKit tracking prevention: https://webkit.org/tracking-prevention/
- S2 Google storage: https://support.google.com/googleone/answer/9312312
- S3 iCloud storage: https://support.apple.com/en-us/108922
- S4 Android authorization: https://developer.android.com/identity/authorization
- S5 Android Auto Backup: https://developer.android.com/identity/data/autobackup

**Developer reports**

- R1 https://github.com/stoptalkingishh/openquiz/pull/94 (search summary)
- R2 https://github.com/youssef235/flutter-feature-library/pull/246
- R3 https://github.com/Sarin-jacob/SpreadShare/issues/5 (not tested on a device)
- R4 https://developer.apple.com/forums/thread/759487
- R5 https://github.com/AlikZ0/-Dentora/pull/6 (search summary)
- R6 https://github.com/chf-NewStart/chf-NewStart.github.io/pull/46
- R7 https://github.com/bigtlb/healthcoach/issues/46
- R8 https://rxdb.info/replication-google-drive.html (search summary)
