# What only you can do

Written 2026-12-28. These are the steps that need your accounts, your identity, your decisions or your hands on a device. Nobody else can do them, and nobody should be given your passwords. Everything else is prepared in the repository.

Do them in this order. Parts A and B block the rest.

## A. Look things up (about 30 minutes)

1. **Apple membership.** Sign in at developer.apple.com > Account > Membership details.
   - Is it active, and when does it renew? It costs 99 USD each year. If it lapses, the app leaves the store.
   - Is the "Entity type" Individual or Organisation?
   - Write down the name shown there. **With an individual membership, this legal name is shown to everyone on the App Store as the seller.** A pen name is not possible. Another name needs an organisation membership, and that needs a registered legal entity.
   - If a banner asks you to accept a new agreement, accept it. Uploads fail until you do.
2. **Apple API keys.** In App Store Connect > Users and Access > Integrations > App Store Connect API: do you see "Team Keys" and a button to create one (it may first say "Request Access")? Report yes or no. Do not create the key yet. If the answer is no, we need a Mac for one afternoon.
3. **Google account.** Sign in at play.google.com/console.
   - Does a developer account exist at all? If not, registration costs 25 USD once and asks for an identity document.
   - Is it Personal or Organisation? When was it created? If it is personal and was created after 13 November 2023, Google will ask for a test with 12 people for 14 days (part F).
   - Is there any warning about verification or about an unused account?
   - Do you have an Android phone or tablet? Google asks personal accounts to confirm one with the Play Console app.

## B. Decide (take your time)

4. **The licence.** Escriba is GPL-3.0. Apple's store terms do not fit the GPL by themselves. You wrote the code, so you may allow it. The plan is to keep GPL-3.0 and add a short written permission for app stores; `docs/research/app-stores/licensing.md` section 3 has the options and a draft. Decide:
   - which option (the plan assumes "B"),
   - "GPL version 3 only" or "version 3 or any later version". The repository says both today.
   If you want certainty, show sections 3 and 5 of that file to a lawyer. This research is not legal advice.
5. **Two data sets that are not yours.** The Japanese stroke data (KanjiVG) and the Chinese stroke data (Make Me a Hanzi) belong to others, under licences that may not fit the App Store. It is uncertain, and many apps ship them. You decide later (step 17), but please send two short messages now, asking whether they object to an App Store app that ships their data with full credit and open files:
   - KanjiVG: through the contact on kanjivg.tagaini.net or an issue on its GitHub project.
   - Make Me a Hanzi: an issue on its GitHub project.
   Keep the answers.
6. **Name and identifier.**
   - The store name. "Escriba" may be taken on the App Store; pick a second choice (up to 30 characters).
   - The bundle identifier, written like a reversed web address ending in `.escriba`. It can never be changed after the first upload.
7. **Trader or not.** Both stores ask whether you publish as a "trader" (in the course of a business or profession) or not. A private person giving away a free app with no advertising is usually not a trader. If you are a trader, your address, phone and email are shown in public. Only you know which is true, and a false answer is not allowed. Google's deadline for existing accounts is 1 February 2027.

## C. Set up Apple (about 45 minutes, after the bundle identifier is agreed)

8. developer.apple.com > Certificates, Identifiers & Profiles > Identifiers > "+": register an App ID with the bundle identifier. No extra capabilities.
9. App Store Connect > Apps > "+" > New App: platform iOS, the name, primary language, the bundle identifier, any SKU text (for example `escriba-ios`).
10. Users and Access > Integrations > Team Keys > "+": name it for the build, role "App Manager". **Download the `.p8` file at once. It can be downloaded only one time.** Note the Key ID and the Issuer ID from that page.
11. In the build service's settings (GitHub: repository > Settings > Secrets and variables > Actions), create the secrets whose names the workflow file lists, and paste in the Key ID, the Issuer ID, the full text of the `.p8` file, and the signing key you will be given a command to create. Then store the `.p8` file somewhere safe and offline. **Never paste these into a chat, an issue or a commit.**

## D. Fill in Apple's forms (about 45 minutes; the texts will be ready in `store/`)

12. In the app's page in App Store Connect:
    - **App Privacy:** "Data Not Collected". Privacy Policy URL: the page we add to the site.
    - **Age rating:** answer the questions truthfully (no user content, no web access, no purchases, nothing mature). Expect 4+. Do **not** choose the Kids Category.
    - **Category:** Education.
    - **Price:** Free. **Availability:** the countries you want.
    - **Digital Services Act:** your trader answer from step 7.
    - Paste the name, subtitle, description, keywords, support address and review notes from `store/`, and upload the screenshots.

## E. Test on a real iPad (about one hour; the most valuable step)

13. Install the TestFlight app on your iPad. In App Store Connect > TestFlight, add yourself as an internal tester. When a build arrives, install it.
14. With an Apple Pencil, go through `docs/devices.md`. Tell us what you see, in particular:
    - Does the line follow the pen without lag? Do fast dots and short strokes all appear?
    - Does pressing harder widen the stroke? Does resting your palm leave marks?
    - Does a word get spoken in each language you practise? Which languages stay silent?
    - Close the app completely, restart the iPad, open it: is your progress there?
    - Export your progress from the web app and import it into the iPad app: does it arrive?
15. The same on an Android device, if you publish there.

## F. Google Play (if you publish there)

16. In the Play Console: create the app (free, app, not game). Fill in Data safety (no data collected or shared), Target audience (**18 and over**), the content rating questions, category Education, the privacy policy link, and your trader answer. Texts will be in `store/`.
    - If the 12-tester rule applies to you: create a closed test, invite at least 12 people by their Google account email, and ask them to install and keep the app for 14 days in a row. Someone who leaves starts over. Then fill in "Apply for production access"; we will draft the answers from what the testers said.

## G. Release

17. **Decide about the two data sets** (step 5), now with the answers. Either ship them inside the iPad app with full credit, or have the iPad app fetch them the first time Japanese or Chinese is opened. Write your decision down with the date; it goes into the repository.
18. Press "Add for Review" and "Submit" in App Store Connect, and "Send for review" in the Play Console. If a reviewer asks a question, forward it; a reply will be drafted for you to send.
19. Put a reminder in your calendar: Apple fee each year; Apple's new build rule in April 2027; Google's trader deadline on 1 February 2027.

## What you pay

| What | How much | When |
|---|---|---|
| Apple Developer Program | 99 USD | every year (you have it) |
| Google Play registration | 25 USD | once, only if you have no usable account |
| Building in the cloud | nothing if the GitHub repository is public; otherwise roughly 1 to 1.50 USD per iPad build | per build |
| A lawyer's hour on the licence | your choice | once |

## What to report back

- From A: membership kind and seller name; team keys possible or not; Google account kind, creation date and state; Android device or not.
- From B: licence option and "only" or "or later"; store name and second choice; bundle identifier; trader answer.
- From E: the answers to step 14.
