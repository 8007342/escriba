# iCloud for progress: the owner's steps

Written 2026-12-31. The reasons and sources are in `docs/research/google-sign-in/README.md`, section 5.

**Not now.** We recommend this together with the native iPad app, after Google Drive on the web. It moves forward only if the Google test fails on your iPad.

**What this gives:** in the native iPad app, progress syncs through the learner's own iCloud without any sign-in button. In the web app, the learner signs in to iCloud with Apple, for up to two weeks at a time. Both see the same progress, and we cannot read it.

You do **not** need "Sign in with Apple". It only says who someone is and stores nothing.

**(not confirmed)** marks a step or label we could not find in Apple's documentation.

## What is safe to share

| Thing | Share it? |
|---|---|
| Container name, such as `iCloud.net.tlatoani.escriba` | Yes |
| **API token** from "Tokens & Keys" | Yes, once it is limited to our domain. It will be in the web page |
| **Server-to-server key**, or any file ending in `.p8`, `.p12` or `.pem` | **No. Not needed for this.** Never put one in the repository |
| Your password or sign-in codes | Never, to anyone |

## A. Check and decide

1. Sign in at https://developer.apple.com/account and open the membership details. Is the membership **active**, when does it renew, and is it Individual or Organisation? iCloud storage needs an active membership (99 USD a year). Our notes say you have it; please confirm.
2. **Choose the bundle identifier**, for example `net.tlatoani.escriba`. This is step 0.5 of the native app plan. The iCloud container is normally named after it, and **a container can never be renamed or deleted**. Do not continue until we have agreed on it.

## B. Create the container

3. Go to **Certificates, Identifiers & Profiles** > **Identifiers** > **+** > **iCloud Containers** > **Continue**.
4. Description `Escriba`; identifier `iCloud.` followed by the bundle identifier. **Continue**, then **Register**.
5. Only when the native app is being made: open its App ID, switch on **iCloud** with CloudKit, and choose this container (labels not confirmed). The older checklist says "No extra capabilities"; this would be the one exception.

## C. Prepare the storage

6. Open https://icloud.developer.apple.com, choose **CloudKit Database**, and pick the container at the top.
7. We send you the exact record type and fields to add. It will be one small table.
8. When we say so, click **Deploy Schema Changes** on the left, check the list, and click **Deploy**. Fields cannot be removed after this, so wait for our word.

## D. Create the token for the web app

9. In the same place, under **Settings**, open **Tokens & Keys** > **New API Token**, and fill in:
   - Name: `Escriba web`
   - Sign in Callback: **URL Redirect**, with the address we give you
   - Allowed Origins: **Only the following domain(s)**: `escriba.tlatoani.net`

   Click **Save Changes**. If there is a choice between Development and Production, make one token in each (not confirmed).
10. Send us the container name and the token or tokens.

## E. Try it on the iPad

11. Open our test page in Safari and from the home screen. Sign in and tick **Keep me signed in**. Tell us whether it returned to Escriba, and whether you are still signed in after a day, a week and two weeks.

## What we need from you

- Is the membership active, and of which kind?
- Which bundle identifier?
- Should the iPad app use iCloud from the first release, or first appear with no network use at all, as planned now?
- Is it all right to leave Google out of the iPad app? With Google there, Apple may ask for a second kind of login.
