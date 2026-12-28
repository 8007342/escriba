# Design: A personal hand

Reasoning, sources and the arithmetic behind the numbers: `docs/research/personal-style/personal-style.md`.

## D1. Influence runs one way

```
published forms ─► legibility gate ─► form matched ─► personal model ─► consistency, guide
                   (no personal input)
```

**The invariant.** The legibility verdict of an attempt is a function of the attempt, the target, the frame, the content and the grader version. Loading, changing or erasing a personal profile does not change it.

Enforced in code by construction (the gate's entry point takes no profile argument) and by a test: the variant harness runs with an empty profile and with profiles built to mislead, and the verdicts must be identical.

Consequence for existing code: `HandwritingGrader` may not turn a failed stage-0 verdict into a pass with a score that personal prototypes took part in. If recognition is ever allowed to overturn stage 0, it uses the bundled model only, per script, after that model has been measured. The bundled Arabic, Cyrillic, Devanagari and Hebrew models are built from random curves (`open-models.md` §5) and do not qualify.

**Rejected:** widening tolerances per learner (a messy writer would earn a looser gate); personal prototypes as extra accepted shapes (a mistake accepted once would accept itself afterwards).

## D2. Forms are content

A form is one published way to write a letter. In the content pack, under the letter:

```json
"forms": [
  {"id": "print",   "hand": "print",          "ref": {"font": "NotoSans"},        "source": "...", "confusables": ["г"]},
  {"id": "cursive", "hand": "school-cursive", "ref": {"strokes": "cyrl/0442-c"},  "source": "...", "confusables": ["ш", "m"]}
]
```

- A form without a named source does not ship (the rule of `arabic-stroke-order`).
- Confusables belong to the form. Cursive т is close to ш; print т is not.
- The gate compares the attempt with every form of the target (stage 0 already takes `alternates`), keeps the best, then checks that form's confusables and the script's competitors. Forms of other letters are competitors.
- Adding forms adds competitors. A script's forms ship only when the harness shows its false-accept rate has not risen.

**Rejected:** accepting a shape because the learner writes it often.

## D3. Evidence

An attempt is evidence for the personal model when it passed the gate clearly (match above the threshold by a margin and a lead over the best confusable and competitor; start at 0.05 each), was not traced, and was not marked wrong by the learner. Copy counts half, recall fully. Everything else teaches the profile nothing.

## D4. Which forms the learner uses

Per letter, a count per form: prior 1 for the form the active style teaches, 0.5 for the others; each attempt weighted 0.98 per later attempt of that letter. A form is **in use** at a posterior share of 0.8 with at least 5 evidence attempts (five of five in a non-taught form gives 0.85; four of five gives 0.69 and decides nothing).

Per script, a count per hand. When 3 letters are decided for one hand, letters without evidence start at 0.6 for that hand. This affects the guide only.

A stated choice wins: the app names what it inferred once ("You write т like this. Keep it?"). Yes fixes the form. No returns to the style's form and stops inference for that letter.

## D5. The personal model

Per script, from the last 50 evidence attempts: median and robust spread of slant, size relative to the line, aspect and baseline offset; for words also letter gap and slope. Per form in use: up to 12 evidence attempts and their mean shape (strokes mapped to the reference, aligned with the fit stage 0 used, 32 points per stroke, median per coordinate from 8 samples on), with the spread per point.

Every value carries its sample count. Below the minimum (24 letters for a centre, 32 for a spread, 5 for a mean shape) a consumer gets nothing, never a default.

The model is derived from stored attempts. It records the grader version and is rebuilt when that changes.

## D6. The guide: choose per letter, interpolate only inside a form

1. Per letter, the form in use, whole, from the published set.
2. The learner's slant, size and aspect applied to it, clamped to the style's band. Guides are drawn as centrelines at one pen width so forms from different fonts look like one hand.
3. Inside one form only: `guide = (1 − λ)·reference + λ·mean`, λ from 0 at 5 samples to at most 0.5 at 12. The blended guide is run through the gate as if it were an attempt. If it does not pass clearly, the reference is shown.

**Rejected:** interpolating strokes between two fonts or two forms. It needs the same strokes in the same order on both sides, and the shapes half way between two different forms are not letters. Step 3 starts behind a switch, to be compared with step 2 alone.

## D7. Consistency

For size, aspect, baseline and slant:

```
score = exp(−((x − c) / s)²)     c = clamp(personal centre, style band)     s = the style's sigma
```

Until a personal centre exists, single letters get no consistency score for that feature. Words are scored inside the word (spread of height, slant, baseline; gap evenness) and need no history. Steadiness, the learner's spread over the last 20 evidence attempts against the style's sigma, is shown as a trend. Fluency, smoothness and width are unchanged.

Three limits keep "consistent" from meaning "consistently wrong": the band (each style declares an acceptable interval per feature), the fixed tolerance (never the learner's own spread), and legible first.

The mean shape may leave the reference. It may not approach another letter: when its lead over a confusable of the form falls under 80% of the reference's own lead, the mean is frozen at its last good value and the learner is told which two letters are growing alike.

## D8. Storage

| Store | Key | Content |
|---|---|---|
| `personalHand` | script | versions, centres and spreads with counts, hand counts |
| `personalForms` | script + letter | counts per form, stated choice, frozen flag |
| `personalShapes` | form id | mean shape, per-point spread, ids of the attempts used |

Under 100 KB per script. Evidence attempts are referenced, not copied, and pinned against pruning (at most about 3.6 MB per script). `localHandBank` and `LocalHandAdapter` go; the old bank is dropped (no time, size or verdict in it to rebuild from). "Erase all my data" removes everything; a new control resets one script's personal hand and keeps progress.

## D9. Sample export

A file `escriba-samples` v2 (NDJSON): a header (format, version, CC0, app and grader versions, id of the consent text, a random writer id new for each export, pointer kind, optional left or right hand, whether timing is included) and one line per attempt (script, target, style, matched form, assistance, frame, strokes in the lesson frame with optional time and pressure, verdict and scores, the learner's "was right" or "was wrong"). Rejected and disputed attempts are included: they are what a grader is fixed with.

Never in the file: names, identifiers of the account or device, user agent, locale, dates or clock times, profile or progress, free writing, any text the learner typed.

Flow: Settings → a page that says what is and is not in the file, that the app sends nothing, that handwriting can be recognised by people who know it, that CC0 cannot be taken back after publication, and that younger learners should ask a parent → a preview with counts and a sheet of the samples, each removable → an unticked box "I give these samples to the public domain (CC0)" → save. The words "anonymous" and "anonymised" are not used.

**Rejected:** an upload endpoint (breaks "no data leaves the device by default" and makes the project a data collector); exporting accepted attempts only (hides every false reject); a stable writer id by default (links files).

Before the project accepts a file from anyone else: a page saying where files go and what happens to them, a format check, deletion on request before publication, and a legal check of the consent text.

## Risks

- **The numbers are estimates.** Group 0 measures spreads and margins on real attempts; the thresholds above change with them.
- **More forms, more false accepts.** Gated by the harness per script (D2).
- **Wrongly accepted attempts as evidence.** Limited by the clear-margin rule, the median, the confusable lead and the learner's "was wrong". They cannot move the gate.
- **A guide that flatters.** The blend is bounded, gated and behind a switch.
- **No school-cursive font under an open licence** was found for Cyrillic (`stylus-and-grading.md`); its forms need authored reference strokes with sources.
