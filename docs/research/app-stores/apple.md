# Apple App Store: what a free educational app must meet

*Research for `openspec/changes/native-apps/`, written 2026-12-28.*

## 0. How far these facts were checked

**No Apple page could be opened from this forge on 2026-12-28.** Every request to `developer.apple.com` and `apple.com` was reset by the network (tried with the fetch tool and with curl, several times). So nothing below was read on Apple's own page. Each fact carries one of these marks:

- **[S]** from a search engine's summary of the named Apple page, seen 2026-12-28. The wording may differ slightly from the page.
- **[3P]** from another site that quotes Apple.
- **[GH]** read directly on GitHub on 2026-12-28.
- **[Mem]** from memory, not checked.

Before acting on any row, open its link in a browser. Section 12 lists the five that matter most.

## 1. SDK and Xcode

| Fact | Mark | Page |
|---|---|---|
| Since 2026-04-28, uploads must be built with Xcode 26 or later and the iOS and iPadOS 26 SDK | [S] | https://developer.apple.com/news/upcoming-requirements/?id=04282026a |
| Since 2026-09-09, uploads must target iOS 13 or later | [S] | https://developer.apple.com/news/upcoming-requirements/ |
| From April 2027 (no day given): "iOS and iPadOS apps must be built with the iOS & iPadOS 27 SDK or later, and target iOS 15 or later" | [S] | https://developer.apple.com/app-store/submitting/ |

Flutter 3.50 supports iOS 15 to 27 (https://docs.flutter.dev/reference/supported-platforms, read directly 2026-12-28), so both rules are met by a current Flutter and a current Xcode. GitHub's `macos-26` runner image of 2026-12-15 carries Xcode 26.0.1 to 26.6, and an `xcode-27` label carries Xcode 27.0 to 27.3 (https://github.com/actions/runner-images, read directly 2026-12-28). Use the Xcode 27 image from the start, so April 2027 needs no change.

## 2. Review guidelines that bite

Page: https://developer.apple.com/app-store/review/guidelines/ . Last update 2026-10-16 according to Apple's news post https://developer.apple.com/news/?id=vvzx6cul [S]. The October update is reported to have renumbered some rules, so check numbers on the page.

| Guideline | What it says | What it means for Escriba |
|---|---|---|
| 4.2 Minimum functionality | "Your app should include features, content, and UI that elevate it beyond a repackaged website. If your app is not particularly useful, unique, or 'app-like,' it doesn't belong on the App Store." [S] | Low risk. A Flutter build is compiled code with its own renderer, not a web view around the PWA. It works offline, grades handwriting on the device and uses Apple Pencil pressure and tilt. Say so in the review notes. Do not describe it as "our website as an app". |
| 4.2.2 | Apps should not be mainly marketing material, web clippings or link collections [S] | Not relevant. |
| 2.1 Completeness | Placeholder content and unfinished parts are refused; Apple says over 40% of unresolved issues fall here [S, https://developer.apple.com/distribute/app-review] | Every script offered must work. The 33 content entries still marked `"verify": true` in `docs/research/content-seed/README.md` are a quality matter, not a blocker. The Piper voice controls must not appear in the native app (`native-port.md` 2.2). |
| 1.3 Kids Category | Opt in only. Kids apps may not link out or offer purchases outside a parental gate, and may not carry third-party analytics or advertising [S] | Do not join it. Escriba is for adults. |
| 2.3.8 | "Use of terms like 'For Kids' and 'For Children' in app metadata is reserved in the App Store for the Kids Category." [S] | Keep those words out of the name, subtitle, keywords and description. |
| 5.1.1(i) | "All apps must include a link to their privacy policy in the App Store Connect metadata field and within the app in an easily accessible manner." [3P quoting Apple] | A privacy policy page on the web and a link to it inside the app are both required, even though nothing is collected. |
| Open-source licences | No guideline about them was found [Mem] | The GPL question is about Apple's terms, not the guidelines. See `licensing.md`. |

Not retrieved: the rest of 2.3 (metadata accuracy) and section 3 for free apps. From memory, a free app with no purchases, no account and no external payment links meets section 3 without action.

## 3. Category

Primary category Education [Mem: it exists; the category list was not retrieved]. A second category such as Reference is optional. The Kids Category is a separate choice and stays off.

## 4. Age rating and age assurance

- The rating tiers are 4+, 9+, 13+, 16+ and 18+. The new questions had to be answered by 2026-01-31 for existing apps [S, Apple news].
- From July 2026 the questionnaire also asks about social-media features, and answering is required to submit from September 2026 [S].
- Escriba has no user content, no chat, no web access, no purchases, no advertising and no mature themes, so the honest answers should give 4+. A 4+ rating does not make it a Kids app.
- **Open point: age-assurance laws.** Apple shares age categories through the Declared Age Range API for new accounts in Utah (from 2026-05-06), Texas (from 2026-06-04, after an injunction was lifted) and Louisiana (from 2026-07-01) [S, https://developer.apple.com/news/?id=f5zj08ey and https://developer.apple.com/news/?id=sg176nne]. Apple says developers "may have separate obligations". No Apple text was found that says whether an app with no accounts and no data has any duty. This is a legal question for the owner. Apple's page is https://developer.apple.com/support/age-assurance/ .

## 5. Privacy

**Nutrition label.** Apple's meaning of "collect" is sending data off the device in a way that lets you or a partner keep it longer than the request needs; processing that stays on the device is not collection [S, https://developer.apple.com/app-store/app-privacy-details/]. The native app makes no network request at all (`native-port.md` 2.2), so the answer is "Data Not Collected". This holds only while that stays true: a crash reporter, analytics, a remote font or a voice download would change the answer.

**Privacy policy URL.** "Required for iOS and macOS apps." [S, https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/] One short page on the existing site is enough. It must also say what the PWA does, because the same page will serve both.

**Privacy manifest (`PrivacyInfo.xcprivacy`).**

- UserDefaults and file-timestamp APIs are on the required-reason list. An app or plugin that calls them must declare a reason in the manifest [S, https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api].
- Reason `CA92.1` covers UserDefaults data used only by the app itself [S]. For file timestamps the usual reason is `C617.1` [Mem].
- Apple lists SDKs that must ship their own manifest; the list includes Flutter and `flutter_local_notifications`, and `path_provider` according to a forum post [S, https://developer.apple.com/support/third-party-SDK-requirements/]. Flutter's framework has carried its manifest since 3.19 [Mem].
- Plan: add an app manifest that declares no tracking, no collected data, and the reasons for the APIs its plugins use. App Store Connect sends an email naming any missing reason after the first upload, which is the practical check.

**Tracking.** None. No App Tracking Transparency prompt is needed.

## 6. Accessibility Nutrition Labels

Voluntary today, with no date for a duty. Apple says developers will over time need to share accessibility details to submit [S, https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels/]. They can be edited without a new build [S, forum].

For Escriba: claim only what was tested on a device. A handwriting canvas cannot be operated by VoiceOver, and that is acceptable for the canvas itself. The navigation, the settings page and the quick settings should carry semantic labels, and text should follow Dynamic Type where the notebook layout allows it. Leave the labels unclaimed at first release rather than claim them untested.

## 7. EU trader status (Digital Services Act)

- Every developer must declare trader or non-trader, even without distributing in the EU [S, https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/].
- Non-trader: no contact details are published. EU users are told that consumer-protection law does not apply to contracts with this developer [S].
- Trader: address, phone and email are verified by Apple and shown on the EU product page [S for the rule, Mem for the field list].
- Without a declaration the app is removed from EU storefronts, in force since February 2025 [S, https://developer.apple.com/news/?id=einwn76m].

Which one applies is for the owner to decide. A trader is someone acting for purposes of their trade, business, craft or profession. A private person who gives away a free app with no advertising, no purchases and no business behind it is the usual non-trader case. If the app is connected to a business or professional activity of the owner, the answer may differ. This is not legal advice.

## 8. Export compliance

- If the app and its libraries use no encryption, or only exempt encryption, set `ITSAppUsesNonExemptEncryption` to `NO` in `Info.plist` [S, https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption].
- Without the key, the question is asked on every upload and TestFlight builds wait as "Missing Compliance" [S].
- The native app does no networking and no cryptography of its own, so `NO` is correct. Any new plugin that encrypts would reopen the question.

## 9. TestFlight

From https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/ [S]:

- Internal testers: up to 100 people who are users in App Store Connect. No beta review. This is how the owner gets the first build onto an iPad.
- External testers: up to 10,000, by email or a public link. The first build of a group goes through a short beta review.
- Builds expire after 90 days.

Apple has no rule like Google's 12 testers for 14 days.

## 10. The account, and the name the public sees

| | Individual | Organisation |
|---|---|---|
| Price | 99 USD a year [S, https://developer.apple.com/programs/enroll/] | the same |
| Needs | identity check of the person | a legal entity and a D-U-N-S number; trade names are not accepted [S, https://developer.apple.com/help/account/membership/program-enrollment] |
| Seller name on the App Store | **the person's legal name** ("is displayed as the seller name") [S] | the organisation's legal name |
| Fee waiver | no | only for nonprofits, accredited educational institutions and government bodies that distribute only free apps [S, https://developer.apple.com/help/account/membership/fee-waivers/] |

This matters here: the project's commits are signed with a pen name. With an individual membership the App Store shows the owner's legal name beside the app, and it cannot be replaced by a pen name. The only way to show another name is an organisation membership, which needs a registered legal entity. The owner must check which kind the existing membership is.

If the membership lapses, the app leaves the store. A free app therefore costs 99 USD every year it stays listed.

## 11. Listing: screenshots and text

| Item | Rule | Mark |
|---|---|---|
| iPhone screenshots | one is enough, at 6.5" or 6.9" (6.9": 1290 x 2796 or 1260 x 2736) | [S, https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/] |
| iPad screenshots | one is enough, at 13" (2064 x 2752 or 2048 x 2732) | [S] |
| Screenshot change in April 2027 | the same page mentions a rule tied to the iOS 27.1 SDK; the wording was unclear | [S] |
| Name | 2 to 30 characters | [S, https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/] |
| Subtitle | up to 30 characters | [S] |
| Keywords | up to 100 bytes | [S] |
| Description | up to 4,000 characters | [S] |
| Support URL | required, and must lead to real contact information | [S] |
| Privacy policy URL | required | [S] |

Notes:

- The name "Escriba" may already be taken on the App Store. Names are unique per storefront. Have a second choice such as "Escriba: learn to handwrite".
- Screenshots must show the app in use. The existing `tool/ux_shots` output is a starting point; the sizes above are needed. Show the iPad with a Pencil stroke on the page, since that is the main use.
- iPhone support is a choice. The app can ship for iPad only, which removes the iPhone screenshots and the small-screen layout work. An iPad-only app cannot later drop iPhone support if it once had it, but the reverse (adding iPhone later) is allowed [Mem].
- A custom licence agreement can be supplied under App Information > License Agreement [S, https://developer.apple.com/help/app-store-connect/manage-app-information/provide-a-custom-license-agreement]. See `licensing.md` section 3.
- Review notes: say that there is no account and no network use, that an Apple Pencil is optional and a finger works, and how to reach a first graded letter in three taps.

## 12. Check these on Apple's pages first

1. The Standard EULA and the Usage Rules in the Media Services Terms (https://www.apple.com/legal/internet-services/itunes/dev/stdeula/ and https://www.apple.com/legal/internet-services/itunes/), because `licensing.md` depends on their wording.
2. The guidelines' "Last Updated" stamp and the text of 2.1, 2.3, 4.2 and 5.1.1.
3. The age-assurance page, for whether an app with no accounts has duties.
4. The exact day in April 2027 for the iOS 27 SDK rule.
5. The seller-name rule for the kind of membership the owner holds.

**Checked for us on 2026-12-28** by another session that could open Apple's pages (its summary, not our own reading):

- Guidelines, last updated 2026-10-16. 4.2 asks for features beyond a repackaged website; 5.2 allows only content you created or licensed; "For Kids" wording is reserved for the Kids Category.
- An individual member's personal legal name is shown as the seller. No alias.
- The Standard EULA bans redistribution, sublicensing and derivative works, which conflicts with GPL-3.0 and CC BY-SA. This makes the custom licence in `licensing.md` necessary, not optional.
- Uploads need Xcode 26 and the 26 SDKs since 2026-04-28.

Still open: points 3 and 4, the Usage Rules, and 2.1, 2.3 and 5.1.1.

## 13. Costs on the Apple side

| Item | Cost |
|---|---|
| Developer Program | 99 USD a year (already paid, per the owner) |
| TestFlight | included |
| macOS build minutes | see section 14; zero on a public GitHub repository |
| A Mac | not needed for building or uploading; an iPad for testing is needed |

## 14. Building and uploading without a Mac

Flutter says: "Xcode is required to build and release your app. You must use a device running macOS" (https://docs.flutter.dev/deployment/ios, read directly 2026-12-28). A rented macOS runner meets this. Marks in this section: **[V]** read on the vendor's page on 2026-12-28, **[V-repo]** read in the vendor's documentation repository on GitHub, plus the marks of section 0.

### 14.1 The three services

| Service | Free allowance | Price beyond it | Works without a Mac? |
|---|---|---|---|
| GitHub Actions, standard macOS runner (`macos-26`, M1, 3 cores) | **public repository: free, no limit** ("Standard GitHub-hosted runners in public repositories" are free) [V]. Private repository on the Free plan: 12 USD of compute a month, which is about 193 macOS minutes | 0.062 USD a minute [V, https://docs.github.com/en/billing/reference/actions-runner-pricing] | yes |
| Codemagic | 250 minutes a month on macOS M2 for a personal account, not for teams [V-repo, https://github.com/codemagic-ci-cd/codemagic-docs/blob/master/content/billing/pricing.md]. Search summaries of the documentation site still say 500, so confirm on the pricing page | 0.095 USD a minute on M2, 0.114 on M4 [V-repo] | yes; signing from an API key is built in |
| Xcode Cloud | 25 compute hours a month with the membership [S, https://developer.apple.com/xcode-cloud/] | 49.99 USD a month for 100 hours [S] | **no**: "You need to use Xcode to initially configure your project or workspace to use Xcode Cloud" [S, https://developer.apple.com/documentation/xcode/configuring-your-first-xcode-cloud-workflow] |

GitHub lowered hosted-runner prices on 2026-01-01 and confirmed that "Standard GitHub-hosted or self-hosted runner usage on public repositories will remain free" [V, https://github.com/resources/insights/2026-pricing-changes-for-github-actions].

A release build of a Flutter iOS app, with signing and upload, takes roughly 15 to 25 minutes on such a runner (an estimate, not measured for this app). In a private repository that is about 1.00 to 1.55 USD a build on GitHub, or 10 to 16 builds a month inside the free minutes of Codemagic.

**Recommendation:** GitHub Actions if the repository is public on GitHub, which a GPL project normally is. Otherwise Codemagic. Whether the GitHub repository is public was not checked from here.

### 14.2 Signing with an App Store Connect API key

What signing needs: a distribution certificate (with its private key), a provisioning profile for the bundle identifier, and a login for the upload. An API key replaces the login and lets a tool create the other two.

- The key is made in App Store Connect under Users and Access > Integrations. Use a **team key**: "It is highly recommended to create a Team Key, as it is required for any provisioning-related API access"; individual keys "can't use Provisioning endpoints" [V-repo, https://github.com/fastlane/docs/blob/master/docs/app-store-connect-api.md].
- The key file (`.p8`) "cannot be downloaded again after the page has been refreshed" [V-repo]. Three values go into CI secrets: the key ID, the issuer ID and the content of the file.
- Only the Account Holder can request API access the first time [S, https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/]. An old forum post says individual memberships cannot get API access; solo developers are reported to create team keys today [Mem]. The owner sees the truth on the Integrations page. **If no team key can be made, signing without a Mac is not possible by this route, and the plan needs a borrowed Mac for one afternoon.**
- fastlane 2.243.0 is preinstalled on the GitHub macOS image [V]. With an API key it supports `cert`, `sigh`, `match`, `pilot` and `deliver`, but not `produce`, so the app record and the bundle identifier are made by hand [V-repo].
- The private key of the certificate must survive between runs. A certificate made by `xcodebuild -allowProvisioningUpdates` on a runner loses its key when the runner is thrown away [S, Apple forum]. Two sound ways:
  1. Make the private key once on Linux (`openssl genrsa -out dist.key 2048`), keep it as a CI secret, and let the tool fetch or create the matching certificate and profile on each run. Codemagic documents this: "based on the Certificate private key that you provide, Codemagic will automatically fetch the correct certificate from the App Store or create a new one if necessary" [S, https://docs.codemagic.io/yaml-code-signing/signing-ios/]. fastlane `cert` and `sigh` do the same on GitHub.
  2. fastlane `match` with a private repository that stores the encrypted certificate.
- The role "App Manager" is enough for the key [S, Codemagic documentation].

### 14.3 What the owner must do by hand, in a browser

1. Sign in to the developer account and accept any pending agreement. An unaccepted agreement blocks uploads and API calls.
2. Check the membership kind (individual or organisation) and the seller name.
3. Register the bundle identifier under Certificates, Identifiers & Profiles (for example `net.<domain>.escriba`; it cannot be changed after the first upload).
4. Create the app record in App Store Connect: name, primary language, bundle identifier, SKU.
5. Request API access if asked, create a team API key with the App Manager role, download the `.p8` once.
6. Put the key ID, the issuer ID and the `.p8` content into the CI secrets. Nobody else should see them, and they should not be pasted into a chat.
7. Fill in App Privacy ("Data Not Collected"), the age rating, the trader status, the price (free) and the countries.
8. Install TestFlight on an iPad, add themselves as an internal tester, and run the device checklist in `docs/devices.md` with an Apple Pencil.
9. Press "Submit for Review".

Everything else (platform folders, workflow file, certificate and profile, build, upload, listing text and screenshots as files) can be prepared in the repository.
