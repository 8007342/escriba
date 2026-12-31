# Proposal: Share a scribble

## Why

The owner (2026-12-31): a "Woah!" on a Scribble is worth showing. For a moment before the page turns, a share icon offers a ready picture of that scribble, in the learner's own ink, with "Grab a stylus!" and the address, and a funny line to post with it. The owner also asked for a GitHub link beside the version in Settings.

## What Changes

- After a woah on a Scribble, and only then, a small share icon appears beside the lifted corner.
- A tap opens a postcard: the picture, a one-liner that can be swapped, and share, copy and save.
- Everything happens on the device. Nothing is sent to Escriba, and nothing leaves without the learner's tap.
- Settings: a round icon beside the version line opens the GitHub repository.

## Capabilities

### New Capabilities
- `scribble-share`: the icon, the postcard, the ways out, privacy.
- `signature-links`: the GitHub icon beside the version.

## Impact

`lib/scribbles/share/`, `lib/app/platform/share_image*.dart`, `assets/content/share_lines.json`, `lib/notebook/pages/signature.dart`, one icon asset. Needs the page of `nf-scribbles` (groups 5 to 7) and the verdict levels of `nf-ink-and-bling`.
