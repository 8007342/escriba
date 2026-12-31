# Proposal: A signature, and what is beta

## Why

The author reads English, Spanish and French natively and is a learner of every other language in the app. Learners should know which texts and stroke orders nobody has checked. The owner also asked for a signature above the credits.

## What Changes

- **"What is beta" on the Settings page:** where letter shapes come from, which languages the author reads natively, which are beta, and how far to trust the stroke orders.
- **A signature above "Thanks to":** "Made with love", "by Tlatoāni", and a small link to tlatoani.net.

## Impact

- New: `lib/notebook/pages/signature.dart`, `lib/app/platform/open_link*.dart`, the font Great Vibes (SIL OFL 1.1) cut down to the letters of the signature.
- Changed: `SettingsPage`, `SettingsViewModel`, `authorLanguages` in `lib/content/language.dart`.
