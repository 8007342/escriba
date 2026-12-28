# Google Play: what a free educational app must meet

*Research for `openspec/changes/native-apps/`, written 2026-12-28.*

## 0. How far these facts were checked

- **[V]** read on Google's own help page (`support.google.com/googleplay/android-developer`) on 2026-12-28.
- **[S]** from a search engine's summary of the named page, seen 2026-12-28. `developer.android.com`, the Android developers blog and `play.google` could not be opened from this forge.
- **[Mem]** from memory, not checked.

## 1. Target API level

- "New apps and app updates must target Android 16 (API level 36) or higher to be submitted to Google Play", in effect since 2026-08-31 [V, https://support.google.com/googleplay/android-developer/answer/11926878].
- "Existing apps must target Android 15 (API level 35) or higher to remain available to new users." [V, same page]
- No date for API 37 was found. The standing rule is one year after each major Android release, which would be about 2027-08-31. That date is an inference, not an announcement.
- Flutter 3.50 supports Android API 24 to 37 (https://docs.flutter.dev/reference/supported-platforms, read 2026-12-28), and its template sets the target from the Flutter version, so a current Flutter meets the rule.

## 2. Testing before production, for new personal accounts

From https://support.google.com/googleplay/android-developer/answer/14151465 [V]:

- The rule: "a closed test for their app with a minimum of 12 testers who have been opted in continuously for at least 14 days."
- It applies to "personal developer accounts created after November 13, 2023." An older personal account, or an organisation account, is exempt.
- After the 14 days the owner applies for production access and answers questions in three parts: about the closed test (how testers were found, whether they used all features, how feedback was gathered), about the app (audience, what it is good for, expected installs in the first year), and about readiness ("Describe any changes made to your app or game based on what you learned from your closed test").

What this means: if the owner's account is new and personal, **twelve real people with Android devices and Google accounts must join the closed test and stay in it for 14 days in a row.** A tester who leaves and rejoins restarts their own count. This is the longest fixed wait in the whole plan, so it should start as early as an Android build exists.

The owner "believes" an account exists. Its creation date and kind decide whether this rule applies, so that is the first thing to look up.

## 3. The account, and what the public sees

- Registration costs 25 USD once [V, https://support.google.com/googleplay/android-developer/answer/6112435].
- Identity is verified, possibly with a government identity document and a credit card in the legal name [V, same page].
- "personal account owners must verify access to an Android device using the Play Console mobile app before publishing apps" [V]. The owner needs a real Android device for this.
- A personal account shows the legal name, the country of the legal address and a developer email on Google Play [V, https://support.google.com/googleplay/android-developer/answer/13628312 and answer/14177239]. If the account earns money, "Google displays your full address"; a free app with no purchases does not trigger that. The phone number of a personal account is public only with trader status [V].
- An organisation account needs a D-U-N-S number and shows the full address and phone [V].
- Dormant accounts can be closed: Google will "close accounts that are dormant or not used or otherwise significantly engaged", with notice, and the fee is not returned [V, https://support.google.com/googleplay/android-developer/answer/9899234]. An account opened years ago and never used may already have been warned or closed.

As with Apple, a pen name cannot replace the legal name on a personal account.

## 4. Trader declaration

From https://support.google.com/googleplay/android-developer/answer/17594752 [V]:

- "all active developer accounts must declare whether they are a trader or non-trader."
- Existing accounts have until **2027-02-01**. New accounts declare when created.
- Trader details are shown to all users from 2027-03-01.
- Missing the deadline "may trigger enforcement including app update blocks and removal from the Play Store globally."
- The page cites the EU Unfair Commercial Practices Directive and the UK Digital Markets, Competition and Consumers Act.
- A false non-trader declaration is "strictly prohibited".

Whether the owner is a trader is the owner's decision, on the same reasoning as `apple.md` section 7. This is not legal advice.

## 5. Data safety and privacy policy

- "Even developers with apps that do not collect any user data must complete this form." [V, https://support.google.com/googleplay/android-developer/answer/10787469]
- "the completed form and privacy policy can indicate that no user data is collected or shared." [V, same page]
- "You must link to a privacy policy on your store listing and within your app", "even if your app doesn't access personal or sensitive user data or target children." [V, https://support.google.com/googleplay/android-developer/answer/9859455]

For Escriba: answer that no data is collected and none is shared. Progress stays on the device. Android's own backup copies it to the user's Google account, which is not a transfer to the developer. The same privacy policy page as for Apple serves here, and the app needs a link to it (the settings page is the natural place).

The native app requests no Android permission at first release. `INTERNET` is not needed. A reminder feature later would add `POST_NOTIFICATIONS` on Android 13 and above.

## 6. Audience, Families policy and content rating

From https://support.google.com/googleplay/android-developer/answer/9867159 and answer/9893335 [V]:

- Every app must declare a target audience.
- "Any apps that have at least one target audience age group that includes children must comply with Google Play's Families Policy Requirements."
- The 13 to 15 and 16 to 17 groups "may be considered to include children in some locales."
- With 18 and over only, the Families policy does not apply. An optional setting restricts access for users found to be under 18.
- If the listing looks made for children ("youthful animation or young characters in the graphic assets"), Google may refuse it until the graphics change or the audience is changed to include children.
- An app for adults has no duty to join a Families programme. "Teacher Approved" is opt in.

For Escriba: declare **18 and over**, since it is built for adults. This keeps the Families policy out entirely. The store graphics should look like an adult study tool (a notebook, a pen, real script), with no cartoon characters. The illustrated scene prompts inside the app are fine; the listing images are what Google inspects.

The content rating comes from a questionnaire in the Play Console, issued through IARC [V, https://support.google.com/googleplay/android-developer/answer/9859655]. Honest answers give the lowest rating. The rating and the target audience are separate things.

Choose the category Education.

## 7. Technical rules

| Rule | Mark | Page |
|---|---|---|
| "Apps that contain native code must support devices with 16 KB memory page sizes" and 64-bit devices. Flutter apps contain native code; a current Flutter builds for both | [V] | https://support.google.com/googleplay/android-developer/answer/17492799 |
| From 2027-02-15, apps "must meet memory usage thresholds", and thresholds for DEX optimisation apply | [V] | same page |
| New apps are enrolled in Play App Signing with a key Google makes. The developer keeps an upload key, "an RSA key of 2048 bits or more", which can be reset if lost | [V] | https://support.google.com/googleplay/android-developer/answer/9842756 |
| New apps are uploaded as an Android App Bundle (`flutter build appbundle`) | [Mem] for the rule; the command is in https://docs.flutter.dev/deployment/android, read 2026-12-28 | |

Any plugin added for the native extras must itself be built for 16 KB pages. Check this when choosing a plugin.

Android builds run on a Linux runner (0.006 USD a minute on GitHub, free in a public repository [V, https://docs.github.com/en/billing/reference/actions-runner-pricing]). No Android SDK is installed in this forge today.

## 8. Android developer verification

From search summaries of https://developer.android.com/developer-verification and the Android developers blog [S]:

- Developers must verify their identity and register package names and signing keys, for apps installed on certified Android devices.
- Registration became mandatory on 2026-09-30 in Brazil, Indonesia, Singapore and Thailand, with the rest of the world in 2027.
- A developer who is verified in the Play Console is reported not to need a second verification, and package names of Play apps are registered automatically in most cases.

For Escriba: nothing extra if the app is published through a verified Play account. It would matter if the APK were also offered for direct download or through another store.

## 9. GPL-3.0 on Google Play

No Play policy against GPL apps is known, and many are published there [Mem; the Developer Distribution Agreement could not be opened]. The conflict described in `licensing.md` concerns Apple's terms. Android users can also install an APK from elsewhere, so the freedoms the GPL protects stay available. The same notices and source link are required as anywhere else.

## 10. Costs on the Google side

| Item | Cost |
|---|---|
| Registration | 25 USD once, if no usable account exists |
| Yearly fee | none |
| Build minutes | none in a public GitHub repository; a few cents a build otherwise |
| An Android device | needed once for account verification and for testing |
| Twelve testers for 14 days | time and goodwill, if the account is new and personal |

## 11. What the owner must do by hand

1. Sign in to the Play Console and find out: does the account exist, is it personal or organisation, when was it created, is it verified, has it been warned as dormant.
2. Complete identity and device verification if asked.
3. Make the trader declaration before 2027-02-01.
4. Create the app (name, default language, free, app not game).
5. Fill in the Data safety form, the target audience (18 and over), the content rating questionnaire, the category and the privacy policy link.
6. If the testing rule applies: invite at least twelve testers to a closed test, keep them for 14 days, then apply for production access.
7. Create a service account for uploads, or upload the first bundle by hand. The first upload of a new app is commonly done by hand in the Console [Mem].
8. Press the button that sends the release for review.

## 12. Check again before work starts

1. The target API page at developer.android.com, for a 2027 date.
2. The 16 KB enforcement date (a search summary mentioned 2027-02-01 for updates).
3. The developer verification page, for the global date in 2027.
4. The Developer Distribution Agreement, for anything about licences.
