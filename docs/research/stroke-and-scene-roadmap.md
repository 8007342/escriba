# Stroke guidance and illustrated recall

Proposed follow-up work. Ship each script and scene set independently. Preserve existing scheduling history and offline practice when an asset is absent.

## A Japanese benchmark

Record a fixture set for あ, し, ツ and 木 covering a clean trace, an early start, a pause, a merged stroke, a reversed stroke, an omitted mark and a wrong character. Replay through both touch and pen input. Measure time from pen-up to feedback, premature submissions, false rejection of legible variants, false acceptance of neighbours and cards until the first unaided success.

Each new pack must reproduce the same interaction. Begin on a grey model, play the demonstration after hesitation and yield immediately to ink. On recall, offer a meaning or sound cue first, then a grey model and finally the demonstration. Record which aid appeared before first contact. A fast wrong attempt earns support. A clean early answer earns an opportunity to write something new. An animation must never contribute ink to a score.

## Building reliable references

1. Inventory coverage by script, teaching group and grapheme. Audit existing `assets/refs` before importing. [KanjiVG](https://kanjivg.tagaini.net/) documents ordered, directed SVG paths and component metadata for Japanese kanji. Retain attribution, upstream revision, source URL, licence and modifications for each import. Check redistribution rights separately for each new source.
2. Keep the existing [RefGlyph format](../../lib/grading/ref_strokes.dart) for single glyphs. Validate finite normalised centreline points, direction, legal order permutations, merge flags and agreement between the reference and the painted lesson frame. Store multi-codepoint clusters under stable item IDs with an explicit manifest mapping, avoiding filename collisions. Version any schema change.
3. Where references are missing, ask two literate writers to draw and annotate common forms with consent for redistribution. A teacher chooses a demonstration and legitimate alternatives. Capture centreline paths, lifts and delayed marks. Hold out separate writers for evaluation. Keep raw handwriting local unless separately authorised.
4. For an optional authoring aid, skeletonise a licensed glyph mask, split branches at intersections and propose paths by continuity, plausible starts and few lifts. Draw candidate paths over the glyph for a reviewer. Outlines alone cannot establish pen order. Publish only reviewed paths. Unreviewed items retain shape feedback and manual submission.

| Pilot | Review questions | Grading safeguard |
| --- | --- | --- |
| Hindi Devanagari first | Compare क, कि, की and a conjunct. Annotate headline, body and vowel sign regions separately. Test both early and delayed headlines with teachers. | Align by the full written cluster. Wait for required marks, tolerate approved joins and avoid splitting a shared headline into pen lifts. |
| Latin print and Cyrillic | Try top-down stems, left-to-right bars and few lifts as authoring preferences. Compare dotted i, crossed t and handwritten Cyrillic т. | Keep manuscript and cursive models distinct. Accept approved delayed dots and crosses. Never infer a wrong answer solely from the number of lifts. |
| Arabic | Review contextual shapes, joining boundaries and delayed dots with native writers. | Score dot positions against the associated body. Test right-to-left word layout separately from individual stroke direction. |

The [W3C Devanagari resources](https://www.w3.org/TR/deva-lreq/) guide cluster and rendering checks. Handwriting sequences require independent review. Extend the [completion experiments](auto-evaluation.md) with pause fixtures immediately before each delayed mark.

**Proposed release gate** per script and input type. Replay at least 100 accepted forms and 100 incomplete or confusable attempts across five held-out writers. Report counts per item. Require zero premature commits on curated pause fixtures, at most five false rejections and at most five false accepts per hundred. Compare against shape-only grading and investigate every regression. Start with demonstration only, enable order hints after review, then enable automatic completion after the gate passes. Disable a failing feature per pack without resetting learner progress.

## Word cards with Tlatoāni and Mācron

Start with a language-neutral sense ID and an optional emoji. Bind each sense to reviewed target entries and known-language accessibility descriptions. Exclude flags, letter symbols and text-bearing emoji that reveal the answer. A single picture can denote several words. Offer audio or a short known-language gloss to disambiguate. Keep target spelling out of the hidden prompt, including its accessibility label. If no reliable cue exists, use audio or guided practice.

Pilot three silent vignettes using the [character canon](https://github.com/8007342/macron.dev/blob/main/assets/Tlato%C4%81ni%20%2B%20M%C4%81cron%20cannon%20guidelines.md) and [curated art](https://github.com/8007342/macron.dev/tree/main/assets).

| Sense | Visible action | Ambiguity check |
| --- | --- | --- |
| water a plant | Mācron tips a small can over roots while Tlatoāni steadies the pot | Water stream and soil must read at card size |
| read | Tlatoāni follows a picture book while Mācron leans closer | Keep pages free of lettering |
| open | Mācron lifts a hinged lid as Tlatoāni peers inside | Show a clear opening and hand contact. Use audio if confused with closing |

Keep Tlatoāni pink with one tail, coral gills, cream tunic and teal trim. Keep Mācron toy-sized with a cream shell, dark display, cyan eyes, antenna orb and modular right arm. Review silhouettes against the curated images and immutable canon before approving each scene.

Pin reference revisions and rights, storyboard at phone scale, then batch a small local ComfyUI contact sheet. Use Blender blocking for difficult poses if needed. Archive the workflow, model licence, seed, approved references and reviewer decision separately from the app. Export approved stills as lazily loaded WebP variants with dimensions and checksums. Reserve layout space above the writing area. Failed or offline loads must preserve the cue and ink coordinates.

Before replacing an emoji, test the scene without a caption with ten learners per target language. Require eight to identify the intended sense, review culturally ambiguous readings and check screen-reader prompts, small phones, tablets and offline mode. Roll back a confusing scene by removing its manifest entry.
