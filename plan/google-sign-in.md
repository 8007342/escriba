# Google Drive for progress: the owner's steps

Written 2026-12-31. The reasons and sources are in `docs/research/google-sign-in/README.md`. Nothing here has been done yet.

**What this gives:** a learner can choose to keep a copy of their progress in a hidden folder of their *own* Google Drive. We run no server and cannot read it. Everyone else notices nothing.

**(not confirmed)** marks a step or label we could not find in Google's documentation. If the screen looks different, stop and send us a picture.

## What is safe to share

| Thing | Share it? |
|---|---|
| Client ID, ending in `.apps.googleusercontent.com` | Yes. It is public and will be in the web page |
| Project ID, such as `escriba-123456` | Yes |
| **Client secret**, often starting with `GOCSPX-` | **No. We do not need it.** Do not copy or download it, and never put it in the repository |
| Your password or sign-in codes | Never, to anyone |

If a secret is ever pasted somewhere by mistake, tell us. It can be replaced.

## A. Decide first

1. **Which Google account will own this?** Learners will see a support email address. It must be this account's address or a Google Group you manage. Choose one you are happy to show in public.
2. **Which name will learners see?** We suggest `Escriba`.
3. **Is a warning-free test with your own account enough for now?** Parts B to D are enough to try it on your iPad. Do part E only once that works.

## B. Create the test project

Google asks for separate projects for testing and for the public, so we begin with a test project.

4. Open https://console.cloud.google.com and sign in with the account from step 1.
5. Click the project name at the top, then **New project** (not confirmed). Name it `Escriba test`. No organisation is needed. If you are asked to add a payment card, stop and tell us; Google says normal Drive use is free of charge.
6. Make sure `Escriba test` is selected at the top. Search for **Google Drive API**, open it and click **Enable**.
7. Open the menu > **Google Auth platform** > **Branding** > **Get started**, and fill in:
   - App name: `Escriba test`
   - User support email: from step 1
   - Audience: **External**. Do not pick Personal; that can never be changed later
   - Contact email: yours
   - Agree to the policy, then **Continue** and **Create**
8. Open **Audience**. Under **Test users** click **Add users**, enter your own Google address, and **Save**. Leave the status at **Testing**.
9. Open **Data Access** > **Add or remove scopes**. Tick only the one ending in `/auth/drive.appdata`. It must appear under **non-sensitive**. Click **Save**. If it appears under sensitive or restricted, stop and tell us.

## C. Create the client ID

10. Open **Clients** > **Create client** > Application type **Web application**. Name: `Escriba web test`.
11. Under **Authorized JavaScript origins** add these, with no slash at the end:
    - `https://escriba.tlatoani.net`
    - `http://localhost`
    - `http://localhost:8080` (we will tell you if we use another port)

    If the console refuses the first one, add `tlatoani.net` under **Branding** > **Authorized domains** and try again.
12. Under **Authorized redirect URIs** add `https://escriba.tlatoani.net/`, this time **with** the slash. We need it to compare two ways of signing in on the iPad.
13. Click **Create** and copy the **client ID**. If a client secret is shown too, ignore it and close the window.

## D. Send us this, then try it on the iPad

14. Send us:
    - the client ID
    - the project ID
    - whether step 9 said "non-sensitive"
15. We build a small test page. Open it on your iPad in Safari **and** from the home screen, and tell us:
    - Did the Google window open, and close by itself?
    - Did the page then say "connected"?
    - What did you see an hour later, and after closing and reopening the app?

    While the project is in Testing, Google shows a warning and forgets the permission after seven days. That is expected.

**Stop here until the test works.** If it does not work on the iPad, we may do Apple's way first (`plan/apple-sign-in.md`).

## E. Go public

We first put two pages on the site: one that describes Escriba in plain text, and a privacy policy. Wait until we say both are online, then open them yourself.

16. **Prove that the domain is yours.** Open https://search.google.com/search-console with the *same* Google account. Add a property of type **Domain** and enter `tlatoani.net`. Google shows a text starting with `google-site-verification=`.
17. In Cloudflare open `tlatoani.net` > **DNS** > **Records** > **Add record** (labels not confirmed). Type **TXT**, name `@`, content: the text from step 16. Save, go back to Google and click **Verify**. It can take a while. Leave the record in place afterwards.
18. Create a second project, `Escriba`, and repeat steps 5 to 13 for it, with these differences:
    - App name: `Escriba`, or the name from step 2
    - Skip the test users
    - Leave out both `localhost` addresses
    - Client name: `Escriba web`
19. In the `Escriba` project open **Branding** and fill in:
    - Home page: `https://escriba.tlatoani.net/about` (we confirm the address)
    - Privacy policy: `https://escriba.tlatoani.net/privacy` (we confirm the address)
    - Authorized domain: `tlatoani.net`
    - Logo: optional; square, 120 by 120, under 1 MB. We can supply it

    **Save.**
20. Open **Audience** and click **Publish app**. The status must become **In production**.
21. Go back to **Branding** and click **Verify branding**. It usually takes a few minutes. If a person has to look at it, 2 to 3 working days.
    - "Ready to publish": click **Publish branding** within 7 days, or the check has to be repeated.
    - "Need to fix issues": click **View issues** and send us the text.
22. Send us the new client ID, and whether **Data Access** still lists only the one non-sensitive scope.

Google may write to your support or contact address. Please watch that inbox for some weeks and forward anything about this project.

## F. Afterwards

23. Changing the name, logo, pages or domain means verifying again. Tell us before you change anything.
24. Google can delete a client that has not been used for six months. It writes first, and you can restore it for 30 days.
25. To switch it all off, delete the client under **Clients**. Learners keep the progress on their devices.

## What we need from you

- Which account and email address may learners see?
- Is `Escriba` the name, or could it still change for the app stores?
- May the button say "Keep my progress in Google Drive" instead of "Sign in with Google"?
- Is it all right that saving needs a tap about once an hour of use?
- Is it all right to hide the button for child profiles? Google does not allow it in apps made mainly for children.
