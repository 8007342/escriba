# escriba: stylus input, ink rendering and local handwriting grading

Research report, 2026-11-28. Scope: Flutter web (+Flame) PWA, stylus on tablets and 2-in-1s,
scripts Arabic, Chinese (simplified/traditional), Cyrillic and Latin, with grading done locally
and offline, calligraphy quality included.

Confidence markers: **[verified]** means I read the source code or primary document;
**[reported]** means a secondary source, an issue thread, or search-summarised; **[unverified]** means my
own knowledge that should be re-checked before relying on it.

---

## 1. How arabiya does it (sibling project, read-only)

Clone: `scratchpad/arabiya` (commit `7a651d0`, "feat: add cinematic comic, neural voices and stylus
writing games"). All ink code is in `lib/src/ink/` (about 1,070 lines), plus the playground UI
`lib/src/widgets/stylus_playground.dart`. There is no JavaScript ink code and no platform view.
`web/index.html` is the stock Flutter bootstrap. It adds no `touch-action`, no Scribble workaround and no meta tweaks.

### 1.1 Input API: plain Flutter `Listener`, nothing web-specific [verified]

`lib/src/ink/ink_canvas.dart`:

```dart
child: Listener(
  behavior: HitTestBehavior.opaque,
  onPointerDown: (e) => _down(e, size),
  onPointerMove: (e) => _move(e, size),
  onPointerUp: (e) => _up(e, size),
  onPointerCancel: (e) => _up(e, size, cancelled: true),
  child: GestureDetector(
    onPanStart: (_) {},      // claims the gesture arena so an ancestor
    onPanUpdate: (_) {},     // scroll view cannot steal the drag
    child: AnimatedBuilder(... CustomPaint(painter: InkPainter(...)))
```

- Raw pointer events come from `Listener`. The empty `GestureDetector` pan handlers exist only to win the
  gesture arena so a surrounding `SingleChildScrollView` doesn't scroll while you write.
- Device kind: `e.kind == PointerDeviceKind.stylus || e.kind == PointerDeviceKind.invertedStylus`
  ⇒ "pen". `pointerKind` is stored as a string (`event.kind.name`) on each stroke.
- Pressure is read **only for pens**, normalised by the reported range:
  ```dart
  final range = e.pressureMax - e.pressureMin;
  pressure: pen && range > 0 ? ((e.pressure - e.pressureMin) / range).clamp(0.0, 1.0) : null,
  tilt: pen ? e.tilt : null,
  orientation: pen ? e.orientation : null,
  ```
  On Flutter web, `tilt` and `orientation` are degenerate (see §2.1), so the stored values aren't meaningful.
- Timestamps: `e.timeStamp` relative to `_origin`, which resets at the first pointer-down of an attempt.
  All samples therefore share one per-attempt microsecond timeline (`elapsedMicros`). That's good for fluency.
- Mouse: only the primary button starts a stroke.
- Coalesced events: not handled by arabiya explicitly, but Flutter's web engine already expands
  `getCoalescedEvents()` for `pointermove` (§2.1). This likely explains part of why it "worked reasonably well".

### 1.2 Palm rejection: simple pen-priority rule [verified]

```dart
final Map<int, PointerDeviceKind> _pointers = {};
...
// a pen arriving cancels an in-progress *touch* stroke (likely the palm)
if (_pointer != null && incomingPen && _stroke?.pointerKind == 'touch') {
  _stroke!.cancelled = true; _pointer = null; _stroke = null;
}
if (_pointer != null) return;                 // single active pointer only
// a touch arriving while a stylus is down is ignored
if (event.kind == PointerDeviceKind.touch &&
    _pointers.values.any((kind) => kind == PointerDeviceKind.stylus)) return;
```

Limitations: a pen is "known" only while it is in contact (`_pointers` holds down pointers only), so hover
is never used. A palm that lands *before* the pen tip touches still starts a touch stroke, which is then
cancelled when the pen goes down. There is no sticky "pen mode" and no use of contact size (`width`/`height`).

### 1.3 Stroke storage [verified]

`lib/src/ink/ink_model.dart`:

- `InkSample {position (normalised 0..1 to canvas), elapsedMicros, pressure?, tilt?, orientation?, rawPosition, canvasSize}`
- `InkStroke {pointerKind, brush (round|pressure|broadNib), nibAngle (default π/4), width (9), samples, cancelled}`
- `InkAttempt {target, assistance (guided|copy|recall), strokes, startedAt}`. `toJson()` has `schema: 1`.
- Raw samples are kept separately from rendering, and the plan doc explicitly says "never grade predicted display points".
- Persistence: `ink_evidence_store.dart` stores only *assessment summaries* (last 120) in
  `SharedPreferences` (`localStorage` on web) under `arabiya.ink.evidence.v1`. Raw strokes leave the
  device only on explicit "copy JSON" export from the playground.
- Replay: `InkPainter` filters samples by `elapsedMicros <= replayMicros`, driven by a 32 ms timer.
  Demonstrations are synthetic strokes (`pointerKind: 'demonstration'`, 30 ms per resampled point).

### 1.4 Smoothing and rendering [verified]

- **No smoothing at all.** Samples are drawn as raw polyline segments.
- `InkPainter.paint` repaints *everything* (background, baselines, guide, all strokes) on every sample
  (`controller.changed()` per move, so `shouldRepaint` is true). That costs O(total samples) per event, which is fine for one letter
  and won't scale to words or pages.
- Each segment is drawn with `canvas.drawLine(a, b, ink)` using a per-segment `strokeWidth` and round caps:
  - `round`: constant width.
  - `pressure`: `width * (.35 + pressure * 1.3)` (pressure defaults to 0.5 when missing).
  - `broadNib`: `width * (.25 + 1.8 * |sin(direction − nibAngle)|) * (.7 + pressure * .6)`. This is a
    broad-edge approximation, where width depends on the angle between the stroke direction and a fixed virtual nib angle.
  Per-segment round-capped lines give visible "beading" at width changes. A broad nib really produces a
  parallelogram sweep with sharp corners, not round caps.

### 1.5 Recognition and grading [verified]

`lib/src/ink/ink_rubric.dart` (`rubricVersion = 'constrained-family-geometry-v1'`). The doc comment
calls it "a narrow, unvalidated template exercise, not Arabic recognition". It covers only 4 targets (ب ت ث ا),
whose guides are hand-authored polylines in normalised coordinates plus dot positions.

The algorithm is a pure geometric template check against a *known* target:
1. Classify strokes into **dots** (length ≤ .14, extent ≤ .045, centre within `tolerance=.065` of an expected dot)
   and **bodies**.
2. `resamplePath(guide, spacing .012)`. **Coverage** is the fraction of guide points within tolerance of any body
   stroke. **longestCoverage** is the same measure for the best single stroke.
3. **Length ratio**: body ink length must fall between 0.65× and 1.85× of the guide length.
4. **Extra ink**: the fraction of resampled user points farther than tolerance from the guide must be ≤ .12.
5. **Dot matching**: greedy nearest unused expected dot, with duplicates within .07 counted as extra.
6. **Stray marks**: short body strokes off-guide.
7. Accept iff coverage ≥ .88, longestCoverage ≥ .72, length within range, extra ≤ .12, all dots matched and none extra.
   It produces one feedback sentence.

Explicitly *not* used: stroke order, direction, pressure, speed. Calligraphy is a creative "ribbon garden" with
no grade. Tests: `test/ink_rubric_test.dart`, `test/ink_widget_test.dart`. arabiya's `plan/platform-architecture.md`
and `plan/comic-writing-direction.md` contain useful prior reasoning: ML Kit Digital Ink is native-only and its
terms forbid extracting models; MyScript is cloud-backed; ONNX Runtime Web is the inference baseline;
"personalisation must not gradually learn to accept malformed writing".

**What to reuse:** the data split (raw samples kept separately from rendering), the per-attempt µs timeline,
pen-priority palm rule, coverage/extra-ink/dot checks as one component of grading, replay. **What to improve:**
hover-aware palm rejection, real tilt/azimuth via JS interop, smoothing, outline-based rendering
with dry/wet layer caching, a stroke-order/direction-aware matcher, and reference data from datasets instead of
hand-typed polylines.

---

## 2. Input architecture

### 2.1 What Flutter web actually delivers [verified, read from `flutter/flutter@master`
`engine/src/flutter/lib/web_ui/lib/src/engine/pointer_binding.dart`]

| Field | Flutter web behaviour |
|---|---|
| Event source | DOM Pointer Events (`pointerdown` on view; `pointermove`/`pointerup` on a global target) |
| Coalesced samples | **Yes** for `pointermove`: `_expandEvents` calls `getCoalescedEvents()` and falls back to the single event. Each coalesced sample keeps its own `timeStamp`. |
| Predicted events / `pointerrawupdate` | **No.** Not exposed. |
| `PointerDeviceKind` | `'pen'` ⇒ `stylus`, `'touch'` ⇒ `touch`, `'mouse'` ⇒ `mouse`. **`invertedStylus` is never produced** (eraser end arrives as `stylus` with `buttons` bit 32; see flutter#187532, open, draft PR #189206). |
| Device id | All pens share one device id (`_stylusDeviceId = -4`), so only one stylus is supported. |
| Pressure | `event.pressure` passed through, `pressureMax: 1.0`, `pressureMin` 0. Per spec, a mouse with buttons down and non-pressure hardware report 0.5, and hover reports 0. |
| Tilt | `max(|tiltX|, |tiltY|) / 180 * π`. This is **not** the true tilt from the normal, and azimuth is lost. |
| Orientation / twist / `altitudeAngle` / `azimuthAngle` / contact `width`,`height` | **Not passed** (orientation stays 0). |
| Hover | Pen in range with `buttons == 0` ⇒ `PointerHoverEvent` of kind `stylus` (usable for palm rejection) |
| `touch-action` | Full-page embedding sets `touch-action: none` on the host element (`full_page_embedding_strategy.dart`), and the custom-element embedding does too. |
| `preventDefault` | On `pointerdown` targeting the view. A dummy `touchstart` listener exists only as an old Safari workaround (#70858). |

Known issues to track:
- **flutter#172865** (open, P2): on Flutter web on iPad, Apple Pencil *skips strokes when writing quickly*.
  A community root-cause analysis blames iPadOS **Scribble** intercepting fast pen down/up (WebKit bug 217430). The workaround is
  a capturing, non-passive `touchmove` listener calling `preventDefault()` in `web/index.html`. They say
  `touchstart` also works but intermittently freezes input with CanvasKit. [reported]
- **flutter#187532** (open): first stylus barrel button misreported (`0b100000`) on web, and eraser not mapped to
  `invertedStylus`. App-level workaround: read `buttons & 32`. [reported]
- **flutter#197348**: stylus tap on a `TextField` in Android Chrome throws from `Scribe.isFeatureAvailable`
  (only relevant if we put text fields over the canvas). [reported]
- **flutter#116638**: `MouseRegion` enter/exit doesn't fire for stylus hover on web/Android. [reported]
- flutter#193439: renderer performance data point. Single-threaded skwasm/CanvasKit edit latency p90 was 36 ms vs 178 ms in one app,
  so measure renderer choice (`--wasm` vs CanvasKit). [reported]

### 2.2 Browser and device capabilities (Pointer Events level 3)

- **Chrome/Edge (Windows Ink, Surface Pen, Lenovo pens, Wacom via Windows Ink)**: `pointerType: 'pen'`, pressure,
  tiltX/Y, twist (where hardware has it), `altitudeAngle`/`azimuthAngle`, coalesced and predicted events, `pointerrawupdate`
  (secure context), desynchronized canvas, and **Delegated Ink Trail** (`navigator.ink.requestPresenter`, Chromium 94+,
  not Baseline, Windows the primary target). [reported]
- **Chrome Android / Samsung Internet (S Pen, USI)**: pen type and pressure supported. Hover pressure is 0. [reported]
- **Safari / iPadOS (Apple Pencil)**: pressure 0..1 at up to 240 Hz. **Safari 18.2** added `getCoalescedEvents()`,
  `getPredictedEvents()`, `altitudeAngle`, `azimuthAngle` (WebKit blog). Before 18.2 there were no coalesced events, so only about 60 Hz reached the page.
  All iPad browsers use WebKit. Scribble interference: see above. [reported, WebKit primary source]
- **Firefox**: pen pressure works on Windows/Linux, and coalesced events work in secure contexts (being unshipped in insecure ones).
  There's no Ink API. [reported]
- Linux/Fedora Chrome with Wacom-class pens: works via XInput2/libinput, but verify pressure range per device. arabiya's
  own plan flags Lenovo Yoga + Fedora as an untested target.

**Principle (from arabiya's plan, endorsed):** capabilities must be *measured per device*. Constant pressure must never be
presented as expressive input, so record `pressureVaries` / `sampleRateHz` / `hasCoalesced` / `hasTilt` with each attempt.

### 2.3 Options for the writing surface

**A. Flutter `Listener` only (what arabiya does).**
Pros: simplest, testable with `flutter_test`, works on native builds too, coalesced samples already included.
Cons: no altitude/azimuth/twist/contact size/eraser, no predicted points, latency bound to Flutter's frame pipeline.

**B. Flutter `Listener` plus a JS-interop "enrichment" side channel (recommended for v1).**
Register our own `pointerdown/pointermove/pointerup/pointercancel` listeners (passive, capture phase) on the
`flutter-view` host element via `package:web` + `dart:js_interop`. They read the *same* DOM events, so expand
`getCoalescedEvents()` and record `{pointerId, pointerType, timeStamp, tiltX, tiltY, twist, altitudeAngle,
azimuthAngle, width, height, buttons, pressure, tangentialPressure}` into a small ring buffer. Flutter's
`PointerEvent.timeStamp` is derived from the same `event.timeStamp` (`_eventTimeStampToDuration`), so the Dart
side joins enrichment to Flutter samples by `(pointerType, timeStamp)`. Hit-testing, gesture-arena, layout
and tests stay in Flutter, and the native build simply has no enrichment.
Also add in `web/index.html`: the Scribble `touchmove` workaround (scoped to the flutter view), `contextmenu`
`preventDefault` on the canvas (long-press menu), and CSS `-webkit-user-select:none; -webkit-touch-callout:none`.

**C. `HtmlElementView` platform view with a native `<canvas>` + JS pointer pipeline (spike, only if B measures too slow).**
Pros: full Pointer Events fidelity; `getContext('2d', {desynchronized: true})` low-latency path; `getPredictedEvents()`
for a "wet ink" tail; Delegated Ink Trail on Chromium/Windows; zero dependency on Flutter's frame scheduling.
Cons: Flutter web composites platform views by splitting its canvas, so overlays (guides, hints, Flame effects on top of ink)
cost extra canvases and complicate z-order. Pointer events on the platform view don't reach Flutter's
gesture system. The surface is invisible to `flutter_test` and must be reimplemented natively. Two renderers must look identical
(guide drawn in Flutter, ink in JS). Mixed results are reported for `desynchronized`/`pointerrawupdate` in practice
(it is "easy to fall off the fast path"). Recommendation: keep the `InkInputSource` interface abstract
so C can be dropped in, and measure end-to-end latency on the real devices (high-speed phone camera, 240 fps) before
deciding.

### 2.4 Palm rejection and gesture hygiene (recommended rules)

1. **Sticky pen mode:** once any `stylus` event (including hover) is seen in the session, touches no longer ink.
   Touches may still do two-finger pan/zoom of the page, or nothing. Offer a toggle ("finger writing") for touch-only devices.
2. While a pen is hovering or down, ignore all touch for drawing (hover is visible on Wacom/Surface/S Pen/Apple Pencil Pro
   hover-capable devices; Flutter delivers it as `PointerHoverEvent`).
3. Without pen mode, cancel a touch stroke when a pen goes down (arabiya's rule), and reject touches whose contact
   `width*height` exceeds a threshold (needs enrichment channel B; palms are large).
4. Single active inking pointer. Mouse primary button only.
5. `touch-action: none` (already set by Flutter on the host). Add the Scribble workaround for iPad. Keep the canvas outside
   scrollables, or keep arabiya's empty-pan `GestureDetector` trick.
6. Eraser: treat `buttons & 32` (eraser end) as an erase gesture, or "undo stroke" for v1.

---

## 3. Smoothing and rendering beautiful ink

### 3.1 Pipeline

```
raw samples (stored, graded) ──► filter (display only) ──► outline/brush model ──► dry layer (cached) + wet layer (active)
```

- **Never grade the smoothed or predicted points.** Store raw samples, and grade on a deterministic resample of raw.
- **Filter for display:** a 1€ filter (Casiez et al., adaptive low-pass with low jitter at low speed and low lag at high speed),
  or perfect-freehand's built-in streamline (EMA). Pressure gets an EMA too.
- **Dry/wet layers:** on pen-up, record the finished stroke into a `ui.Picture` (or rasterise to `ui.Image` via
  `PictureRecorder`) and only re-tessellate the active stroke per frame. Wrap the canvas in a `RepaintBoundary`.
  Drive repaint via `CustomPainter(repaint: listenable)`, not `setState`, and coalesce to one repaint per frame.

### 3.2 Variable width: perfect-freehand

- **`perfect_freehand`** on pub.dev, MIT, official Dart port by Steve Ruiz (v2.x needs Flutter; repo pushed 2026-07).
  `getStroke(points, options)` returns an *outline polygon* that you fill as one `Path`, so there are no per-segment beads.
  Options: `size`, `thinning` (pressure ⇒ width), `smoothing`, `streamline`, `simulatePressure` (velocity-based,
  for touch/mouse), taper/cap at start/end, `easing`. A tldraw-fork port, `freehand` (MIT), also exists, with a known "hot elbows"
  artifact.
- **Pressure ⇒ width:** `w = size * (1 - thinning * (1 - f(p)))`, with `f` a gamma curve (p^γ, γ≈0.6–0.8 feels natural)
  and calibration per device (track the observed pressure min/max per session; Apple Pencil and Wacom differ).
- **Simulated pressure (no hardware pressure):** `p_sim = clamp(1 - v / v_max)` smoothed by EMA (faster ⇒ thinner,
  which mimics ink flow), plus start/end tapers. perfect-freehand's `simulatePressure` implements this.

### 3.3 Calligraphy nib/brush models

- **Broad-edge nib (Arabic naskh/thuluth/ruq'ah, also Latin italic/blackletter):** the mark is the *sweep of a line
  segment* of length W at a fixed angle θ along the path. For each segment p_i→p_{i+1}, fill the quad
  `p_i ± n, p_{i+1} ± n` with `n = (W/2)(cos θ, sin θ)` (all quads filled with an opaque colour, or union the outline).
  Width then emerges naturally as `W·|sin(direction − θ)|` (arabiya approximates exactly this with round caps).
  Pressure should modulate W only slightly. For the Arabic reed pen (qalam), hairlines and the rhombic *nuqta* (dot) come from
  the same geometry. The nuqta (one nib-width rhombus) is also the **proportion unit** (alif height ≈ N nuqtas,
  depending on style and school). θ per style (naskh vs thuluth vs ruq'ah vs diwani) must be **configured per
  style and validated by a calligrapher**, so don't hard-code folklore values. If `azimuthAngle`/`twist` are available
  (channel B), real pen rotation can drive θ. Otherwise use a fixed virtual θ.
- **Pointed brush (Chinese kaishu, also Cyrillic/Latin copperplate-like pointed pen):** an elliptical or teardrop footprint
  stamped along the path, with radius from pressure (or simulated pressure), orientation lagging behind the direction of travel,
  plus stroke-specific entry (起笔/顿) and exit (收笔/出锋, a tapering "hook" when lifting fast). A simple useful model:
  perfect-freehand with strong thinning, a start-cap press, and end taper scaled by exit velocity. Ink-dryness texture
  (飞白) is optional polish through a fragment shader (`FragmentProgram` works on web).
- **Monoline (school print/cursive for Latin/Cyrillic):** constant-width round pen with mild pressure.
- Flame: use Flame for celebratory effects, character animation and games around the canvas, but keep the ink surface a plain
  Flutter `CustomPainter` (or Flame component that delegates to the same painter) so grading/tests don't depend on the game loop.

---

## 4. Grading and recognition (local, offline)

Key distinction: in a lesson the **target is known**. We need *verification + diagnostic feedback*, not open
recognition. Recognition is needed only for free writing, recall quizzes with "which letter is this" and confusion detection.

### 4.1 Reference representation

Per glyph (per script, per style), a **reference** = ordered list of strokes. Each stroke is a centreline polyline (median),
with direction, optional width profile, plus named components (Arabic dots/hamza/madda, Chinese radicals) and metric anchors
(baseline, x-height, ascender/descender, character box / 米字格 grid).

### 4.2 Stage-0 deterministic grader (ship first)

Normalisation: translate/scale into the lesson frame (the guide box the learner was shown). For *shape* comparison, also
compute a fully normalised version (centroid to origin, scale by RMS radius). Keep both, because **proportion and position
matter for calligraphy and for Arabic baseline**, so we must not throw them away entirely.

1. **Resample** each stroke to N equidistant points (N≈32–64), as in $1/$P.
2. **Stroke correspondence:** cost matrix C[i][j] = DTW (or discrete Fréchet) distance between user stroke i and
   reference stroke j, computed both forward and reversed. Solve the assignment (Hungarian, n ≤ ~30 so trivial).
   This yields:
   - **stroke count** errors (merged or split strokes; for Arabic, joined letters legitimately merge strokes, so allow
     a reference "may-merge" flag),
   - **stroke order** errors: the assignment permutation compared to the identity (count inversions, Kendall τ),
   - **direction** errors: the reversed match being better than forward, or start/end points swapped,
   - **per-stroke shape** score: normalised DTW/Fréchet, with a hanzi-writer-style rotation search.
3. **hanzi-writer criteria as a proven baseline** (MIT; `src/strokeMatches.ts`, read): average distance to the reference
   median, start and end distance (`START_AND_END_DIST_THRESHOLD = 250` in the 1024² MMAH space), direction via
   cosine similarity of edge vectors, **shape fit = Fréchet distance after normalisation, minimised over small rotations**
   (`FRECHET_THRESHOLD = 0.4`), and minimum length ratio (`MIN_LEN_THRESHOLD = 0.35`), all scaled by a `leniency` knob.
   Port this to Dart (≈200 lines).
4. **Component checks** (arabiya's rubric generalised): dots/diacritics count and placement relative to the body, stray
   marks, extra-ink fraction, coverage of the reference by the user ink.
5. **Recognition for recall and confusion:** **$P / $P+ / $Q point-cloud recognisers** (Vatavu, Anthony, Wobbrock).
   $Q is up to 142× faster than $P. These are *articulation-invariant* (they ignore stroke order and direction), so they complement
   step 2: "it looks like ت but you wrote ث's dots" or "that's a Cyrillic и, not a Latin u". Templates = reference
   strokes plus a few learner-accepted samples.
6. Output a structured `Assessment` with per-criterion scores in 0..1, flags, and feedback keys. No single opaque
   number at this stage.

Cost: all O(strokes² · N²) DTW on ≤ 30 strokes × 64 points, well under 10 ms in Dart. Run it in a web worker (Dart
isolate via `compute` doesn't give real threads on web; use a JS Worker with a dart2js/dart2wasm-compiled worker
entry) only if profiling shows jank.

**Update 2026-11-30.** The shipped stage 0 compares against the style font's skeleton (design D4). A variant harness
found it rejected correct letters (slant, aspect, near-identical confusables, the kai font vs the stroke data) and
accepted other letters (tolerances were a share of the box, not of the letter). The tolerant comparison, the variant
harness with before/after rates, and the error highlight shown after a check are in
[error-highlighting.md](error-highlighting.md).

### 4.3 Stage-1 "beauty" / calligraphy quality (deterministic features vs a chosen exemplar)

Per style exemplar (rendered from a licensed font or authored reference strokes):

| Feature | Measure |
|---|---|
| Shape similarity | normalised DTW/Fréchet per stroke; **chamfer / distance-transform** score between the rasterised attempt (rendered with the style's nib) and the rasterised font glyph; IoU of filled ink |
| Proportions | bbox aspect ratio; component height ratios in style units (nuqta for Arabic, x-height for Latin/Cyrillic, 米字格 cell for Chinese); centroid offset |
| Baseline adherence | signed distance of baseline-touching anchor points (Arabic bowls/tails, Latin/Cyrillic feet) to the ruled baseline; variance across a word |
| Slant consistency | dominant stroke angle variance (Cyrillic/Latin cursive) |
| Spacing / balance | inter-letter gaps (words), stroke-spacing evenness in Chinese (均间), left-right balance |
| Smoothness | curvature-change energy; **log dimensionless jerk**; **number of velocity peaks (NVP)** per stroke (classic handwriting-fluency measure; fewer = more automatic) |
| Width consistency | (pressure or simulated) width profile vs the style's expected profile (e.g. thick/thin rhythm of broad nib) |
| Stroke terminals | Chinese 顿笔/出锋 presence (pressure + velocity profile at stroke ends) |

Combine with a transparent weighted sum per script and style. Keep **legibility gates** (Stage 0) separate: beauty
is scored only for attempts that pass legibility.

### 4.4 Stage-2 per-user preference ("thumbs up" on my best attempts)

- Feature vector **x** = the Stage-1 features (≈20–40 floats). Model: logistic regression or a pairwise **Bradley–Terry**
  model on (liked vs not-liked) pairs from the same session and glyph. Train in pure Dart with SGD or L-BFGS in milliseconds. Persist the
  weights in IndexedDB.
- Regularise toward the expert prior weights (L2 penalty on w − w₀) and **cap influence** so personal taste can
  re-weight style aspects but can never accept attempts that fail Stage-0 legibility gates (arabiya's own rule).
- Use it to choose which exemplar style to steer toward, to sort the learner's gallery, and to surface "your best ب".
- Optional later: a tiny MLP head over a frozen stroke embedding (Stage 3), still trainable in-browser.

### 4.5 Stage-3 trained classifiers (later, only after collecting data)

- **Runtimes:** ONNX Runtime Web (wasm/webgpu). The default `ort-wasm-simd-threaded.wasm` is ~13.6 MB (≈6 MB gzipped for
  the WebGPU build per a maintainer); a minimal ORT-format-only build is smaller. **LiteRT.js** (Google, 2026, WASM+XNNPACK,
  WebGPU via ML Drift, WebNN experimental) runs `.tflite`. TensorFlow.js remains an option. For the ~100 k-parameter models
  we'd need, **pure-Dart inference** (hand-written matmul/conv1d with int8/float32 weights) avoids a 6–14 MB runtime
  entirely. That matters for an offline PWA cache budget.
- **Model shape:** input = resampled (dx, dy, pen-state, optional pressure) sequence, or a 64×64 rasterisation. A small 1D-CNN/GRU
  or Transformer-lite for per-script recognition. Budget ≤ 1–2 MB per script (int8). Chinese with ~3–7 k classes is
  the hardest; prefer "verify against expected" (siamese/embedding distance) over open-set classification.
- **Datasets (online, i.e. with trajectories) and licenses:**
  | Dataset | Script | Content | License (as reported) |
  |---|---|---|---|
  | CASIA-OLHWDB 1.0–2.2 | Chinese | ~3.9 M online characters, 1,020 writers | Free **academic only** with a signed form from a full-time researcher; **commercial requires payment** |
  | SCUT-COUCH2009 | Chinese | online chars | academic, by request [unverified] |
  | Online-KHATT | Arabic | 10,040 online text lines, 623 writers, partial char segmentation | free for **academic/research** |
  | ADAB | Arabic | online town names (IfN/ENIT vocabulary) | research, by request [unverified] |
  | AltecOnDB, OHASD, CHAKEL-DB | Arabic | online chars/words/sentences (CHAKEL: chars with diacritics, stroke level) | research, check each |
  | **Calliar** (ARBML/Calliar) | Arabic calligraphy | 2,500 online-annotated calligraphic samples across styles | **MIT** (repo); check provenance of source images |
  | IAM-OnDB, UNIPEN | Latin | online text | non-commercial research |
  | HKR | Russian/Kazakh | **offline** images | CC BY-NC-ND 4.0 |
  | Cyrillic Handwriting Dataset (Kaggle) | Russian | **offline** crops, 73,830 | CC0 |
  No permissive *online* Cyrillic dataset was found. **Conclusion:** almost all online handwriting corpora are
  research-only. A shipped product model should be trained on (a) synthetic data from reference strokes with
  elastic and affine perturbation, plus (b) **opt-in learner data we collect ourselves** (consent, local-first, explicit export, as arabiya does).
  Research-only sets can still be used for *internal* benchmarking if the terms allow.

---

## 5. Reference stroke data and style fonts

### 5.1 Stroke-order / centreline data

| Source | Covers | License | Notes |
|---|---|---|---|
| **Make Me a Hanzi** `graphics.txt` | ~9,000+ simplified & traditional hanzi: outline paths, **medians** (stroke centrelines) in stroke order | **Arphic Public License** (graphics); `dictionary.txt` LGPL | 1024² coords, y-up (offset). Derived from Arphic PL KaitiM GB / UKai. Shapes follow PRC Kai forms; APL requires shipping ARPHICPL.TXT, and modified data must stay under APL |
| **hanzi-writer-data** | same data, per-character JSON on npm/jsDelivr | **Arphic PL**; hanzi-writer code MIT | easiest to consume; vendor offline (don't hit the CDN at runtime) |
| **AnimCJK** | hanzi zh-Hans **and zh-Hant (Taiwan forms)**, kanji, hanja, with medians | graphics/SVG files **Arphic PL**, rest LGPL | use for traditional where Taiwan MOE stroke order/forms differ from MMAH |
| KanjiVG | Japanese kanji | CC BY-SA 3.0 [unverified] | not needed except as a format reference |
| **Hershey fonts** | Latin, **Cyrillic**, Greek single-stroke vectors (incl. script faces) | public domain with attribution conditions (keep NBS/Hershey acknowledgement) | stroke order and direction aren't pedagogically authored; use as a starting skeleton |
| Single-line fonts (Relief SingleLine, EMS fonts in Inkscape) | Latin (some Cyrillic) | OFL / various [unverified] | skeleton source |
| **Arabic** | — | — | **No open stroke-order dataset found.** Author our own reference strokes per letter × contextual form (isolated/initial/medial/final), which is what arabiya started doing |

**Recommended generation workflow (all scripts):**
1. Render the glyph from an OFL font. 2. Extract the centreline via skeletonisation (Zhang–Suen / medial axis on a
high-res raster), or use MMAH/AnimCJK medians for CJK. 3. In a small in-app **reference editor** (Flutter, stylus), an
author traces each stroke *in the correct order and direction* over the font glyph. That gives timing too, usable
for demonstrations. 4. Store per style as JSON (`escriba-ref v1`), versioned and reviewed by a native teacher/calligrapher.
Arabic and Cyrillic cursive (propisi) need step 3 regardless, since connection rules and stroke order are pedagogical
choices.

### 5.2 Style fonts (exemplars, guide rendering)

All of these are on Google Fonts under the **SIL Open Font License 1.1** unless marked; confirm the bundled `OFL.txt`
when vendoring. OFL allows bundling in apps and requires keeping the licence and not selling the font by itself. Ship them
self-hosted for offline use.

| Script | Style | Font | License |
|---|---|---|---|
| Arabic | Naskh | **Amiri**, **Noto Naskh Arabic**, **Scheherazade New** | OFL |
| Arabic | Ruq'ah | **Aref Ruqaa** (+ Aref Ruqaa Ink colour variant) | OFL |
| Arabic | Kufi | **Noto Kufi Arabic**, **Reem Kufi** | OFL |
| Arabic | Nasta'liq (Persian/Urdu, optional) | Noto Nastaliq Urdu | OFL |
| Chinese SC/TC | Kaishu (regular script, the teaching standard) | **LXGW WenKai / WenKai TC** | OFL |
| Chinese TC | Kaishu, Taiwan MOE forms | **TW-Kai 全字庫正楷體** | Taiwan Open Government Data License v1 (≈CC BY 4.0; attribution required); some redistributions say OFL, so **verify** |
| Chinese SC | Brush/xingshu flavour | **Ma Shan Zheng**, Zhi Mang Xing, Liu Jian Mao Cao (cursive) | OFL |
| Chinese | Print reference | Noto Sans/Serif SC/TC | OFL |
| Cyrillic | Handwritten / school-like cursive | **Bad Script** (casual, partly school-cursive), **Marck Script** (limited Cyrillic), Caveat | OFL |
| Latin | School models | **Playwrite** families (TypeTogether, one per country's school model) | OFL |
| Latin/Cyrillic | Print | Noto Sans/Serif, PT Sans/Serif (ParaType Free Font License ≈ OFL-like) | OFL / PT FFL |

Gap: there is **no high-quality OFL Russian "propisi" (school cursive) font** that I could verify, so plan to author
Cyrillic cursive reference strokes directly.

---

## 6. Speed and fluency logging

Log per sample (raw, never smoothed): `t` (µs since attempt start, from `event.timeStamp`), `x, y` (CSS px in surface
coords plus the transform to the lesson frame), `p` (nullable), `altitude`, `azimuth`, `twist` (nullable), `buttons`, `coalesced` (bool).

Per stroke: `downT`, `upT`, `pointerKind`, `cancelled`, plus **hover samples** between strokes where available (in-air
trajectory is a strong fluency signal).

Per attempt: `startedAt` (wall clock), `presentedAt` (when the prompt appeared, for **latency to first ink** and planning time),
`firstInkT`, `lastInkT`, device capability snapshot (`sampleRateHz` estimated from inter-sample Δt, `hasPressure`,
`pressureVaries`, `hasTilt`, `hasCoalesced`, `devicePixelRatio`, surface size in CSS px, UA, renderer), lesson context
(target, style, assistance level: trace/copy/recall), and the grader version plus result.

Derived metrics (compute at analysis time, so they're never lost):
- total duration, **on-paper time vs in-air time** ratio, pause count and duration (|v| < ε for > 100–200 ms),
- mean/peak pen speed in *style units per second* (x-heights/s, nuqtas/s, cells/s) so devices are comparable,
- **NVP** (velocity peaks per stroke) and log-dimensionless jerk (automaticity),
- strokes per second and letters (or characters) per minute for word/sentence tasks,
- stroke-order correctness rate over time, and time to reach a quality threshold (learning curves).

Storage: IndexedDB (not `SharedPreferences`/localStorage, which has a ~5 MB cap and synchronous blocking). Store attempts as
compact columnar Float32/Int32 buffers or delta-encoded varints. One letter ≈ 200 samples × ~24 B ≈ 5 KB. Keep raw
data local by default, export on request (arabiya's privacy stance).

---

## 7. Proposed Dart data model

```dart
// lib/ink/model.dart
enum PointerKindX { pen, eraser, touch, mouse, synthetic }

/// One measured sample. Raw, never smoothed. Nullable fields = not reported by this device.
class InkSample {
  final double x, y;            // CSS px in surface coordinates
  final int tMicros;            // since attempt start, from PointerEvent.timeStamp
  final double? pressure;       // 0..1, null if device doesn't report real pressure
  final double? altitude;       // radians, 0 = parallel to surface, π/2 = perpendicular
  final double? azimuth;        // radians
  final double? twist;          // radians (barrel rotation)
  final double? contactW, contactH; // touch contact size (palm heuristics)
  final int buttons;            // raw DOM buttons bitmask (32 = eraser)
  final bool coalesced;         // came from getCoalescedEvents()
  const InkSample({required this.x, required this.y, required this.tMicros,
    this.pressure, this.altitude, this.azimuth, this.twist,
    this.contactW, this.contactH, this.buttons = 0, this.coalesced = false});
}

class InkStroke {
  final PointerKindX kind;
  final List<InkSample> samples;          // contact samples, in order
  final List<InkSample> hoverBefore;      // in-air samples preceding pen-down (may be empty)
  bool cancelled;                         // palm rejection / pointercancel
  int get downT => samples.first.tMicros;
  int get upT => samples.last.tMicros;
  InkStroke(this.kind, {List<InkSample>? samples, List<InkSample>? hoverBefore, this.cancelled = false})
      : samples = samples ?? [], hoverBefore = hoverBefore ?? [];
}

/// Mapping from surface CSS px to the lesson frame (glyph box / baseline / grid).
class LessonFrame {
  final Rect box;            // the guide box shown to the learner, in surface px
  final double baselineY;    // surface px
  final double unit;         // style unit in px: x-height, nuqta, or grid cell
  const LessonFrame(this.box, this.baselineY, this.unit);
}

class DeviceCaps {
  final double sampleRateHz;
  final bool hasPressure, pressureVaries, hasTilt, hasCoalesced, hasHover;
  final double devicePixelRatio;
  final String userAgent, renderer; // 'canvaskit' | 'skwasm'
  const DeviceCaps({required this.sampleRateHz, required this.hasPressure,
    required this.pressureVaries, required this.hasTilt, required this.hasCoalesced,
    required this.hasHover, required this.devicePixelRatio,
    required this.userAgent, required this.renderer});
}

enum Assistance { demo, trace, copy, recall, free }

class Attempt {
  static const schema = 1;
  final String id;
  final String script;        // 'arab' | 'hans' | 'hant' | 'cyrl' | 'latn'  (ISO 15924)
  final String targetId;      // e.g. 'arab:beh.initial', 'hans:永', 'cyrl:ж.cursive'
  final String styleId;       // e.g. 'naskh-amiri', 'kaishu-wenkai', 'propisi-v1'
  final Assistance assistance;
  final DateTime presentedAt; // prompt shown (wall clock)
  final LessonFrame frame;
  final DeviceCaps caps;
  final List<InkStroke> strokes;
  Assessment? assessment;
  int? userRating;            // +1 / -1 thumbs, for the preference model
  Attempt({required this.id, required this.script, required this.targetId,
    required this.styleId, required this.assistance, required this.presentedAt,
    required this.frame, required this.caps, List<InkStroke>? strokes})
      : strokes = strokes ?? [];
}

// lib/grading/reference.dart
class RefStroke {
  final List<Offset> median;          // in lesson units, ordered start→end
  final bool mayMergeWithNext;        // cursive/joined variants
  final String? component;            // 'dot', 'hamza', 'radical:氵', ...
  const RefStroke(this.median, {this.mayMergeWithNext = false, this.component});
}

class GlyphReference {
  final String targetId, styleId;
  final List<RefStroke> strokes;      // canonical order
  final List<List<int>> acceptedOrders; // alternative valid orders (e.g. Arabic delayed dots)
  final Map<String, double> metrics;  // 'heightUnits', 'baselineOffset', 'aspect', ...
  final String source, license;       // provenance, e.g. 'makemeahanzi', 'Arphic-PL'
  const GlyphReference({required this.targetId, required this.styleId, required this.strokes,
    this.acceptedOrders = const [], this.metrics = const {}, required this.source, required this.license});
}

// lib/grading/assessment.dart
class Assessment {
  final String graderVersion;              // e.g. 'geom-dtw-v1'
  final bool legible;                      // Stage-0 gate
  final Map<String, double> scores;        // 'shape','order','direction','proportion','baseline','smoothness',...
  final List<String> feedbackKeys;         // i18n keys, e.g. 'stroke.3.reversed', 'dots.missing'
  final List<int> strokeAssignment;        // user stroke i -> ref stroke j
  final double? beauty;                    // Stage-1 composite (only if legible)
  final double? personalised;              // Stage-2 preference-adjusted
  const Assessment({required this.graderVersion, required this.legible, required this.scores,
    required this.feedbackKeys, required this.strokeAssignment, this.beauty, this.personalised});
}
```

## 8. Proposed module layout

```
lib/
  ink/
    model.dart                 # InkSample, InkStroke, Attempt, DeviceCaps, LessonFrame
    input/
      ink_input_source.dart    # abstract stream of pointer samples (pen/touch/mouse, hover)
      flutter_listener_source.dart   # Listener-based (all platforms)
      web_enrichment.dart      # dart:js_interop side channel: coalesced, altitude/azimuth/twist, contact size, eraser bit
      web_enrichment_stub.dart # native/no-op (conditional import)
      palm_rejection.dart      # sticky pen mode, hover lockout, contact-size filter
      capability_probe.dart    # measures sampleRate, pressureVaries, tilt, coalesced
    render/
      filters.dart             # 1€ filter, EMA (display only)
      brushes.dart             # Brush interface: monoline, pressure (perfect_freehand), broadNib, pointedBrush
      broad_nib.dart           # swept-segment outline
      ink_painter.dart         # dry layer (Picture cache) + wet layer (active stroke)
      ink_surface.dart         # widget: guides + painter + input source
    replay.dart                # time-based playback, demonstrations
    codec.dart                 # compact binary/JSON (schema v1), export
  grading/
    geometry/
      resample.dart            # equidistant resampling, normalisation (lesson + shape frames)
      dtw.dart                 # DTW with Sakoe-Chiba band
      frechet.dart             # discrete Fréchet
      assignment.dart          # Hungarian
      point_cloud.dart         # $P / $Q recogniser
      distance_field.dart      # rasterise + chamfer/IoU vs font exemplar
    reference/
      glyph_reference.dart     # model + loader (assets/refs/<script>/<style>/*.json)
      mmah_import.dart         # Make Me a Hanzi / AnimCJK median conversion (offline tool too)
    stage0_verifier.dart       # stroke count/order/direction/shape/components -> legible gate + feedback
    stage1_quality.dart        # proportions, baseline, slant, smoothness (NVP, jerk), width rhythm
    stage2_preference.dart     # logistic/Bradley–Terry over features, prior-regularised, IndexedDB weights
    stage3_model.dart          # (later) pure-Dart or ORT/LiteRT inference adapter
    fluency.dart               # durations, pauses, in-air ratio, speed in style units
  storage/
    attempt_store.dart         # IndexedDB (package:web) with versioned schema
tool/                          # Lua (forge preference) or Dart CLI scripts
  skeletonize/ import_mmah/    # reference generation from fonts and datasets
assets/
  fonts/ (OFL + licence files) refs/ (reference strokes + LICENSES, ARPHICPL.TXT)
```

## 9. Staged plan (summary)

1. **v0.1 input + ink:** Listener source + web enrichment + palm rejection + capability probe; perfect_freehand
   pressure/simulated brush and broad-nib sweep; dry/wet caching; raw logging to IndexedDB; Scribble workaround.
   Measure on the real devices (iPad + Pencil, Surface/Yoga + Windows Chrome/Edge, Fedora Chrome + pen, Android S Pen).
2. **v0.2 Stage-0 grader:** port hanzi-writer matching, DTW + Hungarian stroke order/direction, component checks, and $Q
   for confusions. References: MMAH/AnimCJK for Chinese, hand-authored for Arabic/Cyrillic/Latin via a reference editor.
   Build an adversarial test set (tap, scribble, reversed strokes, wrong order, missing dots) as arabiya proposed.
3. **v0.3 Stage-1 quality:** exemplar features (proportion, baseline, smoothness/NVP, chamfer vs font) with per-style
   weights reviewed by teachers or calligraphers. Fluency dashboard.
4. **v0.4 Stage-2 preference:** thumbs up/down ⇒ prior-regularised linear model, gated by legibility.
5. **later Stage-3:** opt-in data collection ⇒ small per-script models (pure-Dart or LiteRT.js/ORT), mainly for free
   writing recognition; consider platform-view canvas (option C) only if latency measurements demand it.

## 10. Open risks

- **iPad Scribble dropping fast strokes** (flutter#172865, open). The workaround is community-sourced, so it must be validated on hardware.
- Flutter web drops tilt/azimuth/twist/eraser. Mitigated by the enrichment side channel, but timestamp joins must be
  validated per browser (coalesced events have their own timestamps; Flutter uses those same values).
- Latency of Flutter's frame pipeline for handwriting. Unknown until measured. Option C exists but costs a second renderer.
- **Licensing of training data:** nearly all online handwriting corpora are research-only, so a product model needs our own data.
- **Arabic and Cyrillic cursive have no open stroke-order data.** Authoring plus native-expert review is on the critical path.
- MMAH glyph forms follow PRC Kai conventions. Taiwan-standard traditional forms/orders need AnimCJK zh-Hant or our own data. Arphic
  PL obligations (ship licence; modified data stays APL).
- "Beauty" scores are style-specific and subjective. Without expert-reviewed weights they may teach the wrong
  aesthetics, and personalisation must not erode legibility.
- Pressure ranges and curves vary widely by device, so calibrate per session and never require pressure for progress.
- Browser storage eviction for a PWA: request `navigator.storage.persist()` and offer export.

---

## References

Sibling project (read locally): `scratchpad/arabiya/lib/src/ink/{ink_canvas,ink_model,ink_rubric,ink_evidence_store,ink_practice_card}.dart`,
`lib/src/widgets/stylus_playground.dart`, `plan/platform-architecture.md`, `plan/comic-writing-direction.md`. Upstream: https://github.com/8007342/arabiya

Flutter:
- Flutter web pointer binding source: https://github.com/flutter/flutter/blob/master/engine/src/flutter/lib/web_ui/lib/src/engine/pointer_binding.dart
- Full-page embedding `touch-action: none`: https://github.com/flutter/flutter/blob/master/engine/src/flutter/lib/web_ui/lib/src/engine/view_embedder/embedding_strategy/full_page_embedding_strategy.dart
- [Web] Apple Pencil skips strokes on iPad (Scribble): https://github.com/flutter/flutter/issues/172865 (WebKit bug https://bugs.webkit.org/show_bug.cgi?id=217430)
- Web stylus button / eraser misreported: https://github.com/flutter/flutter/issues/187532 (draft PR https://github.com/flutter/flutter/pull/189206)
- Stylus tap on TextField in Android browser: https://github.com/flutter/flutter/issues/197348
- MouseRegion not firing for stylus hover: https://github.com/flutter/flutter/issues/116638
- Apple Pencil hover reported as mouse (iOS): https://github.com/flutter/flutter/issues/195249
- macOS stylus/pressure: https://github.com/flutter/flutter/issues/146387
- skwasm multi-thread issue (latency data point): https://github.com/flutter/flutter/issues/193439
- Safari missing pointer events workaround: https://github.com/flutter/flutter/issues/70858
- App-level eraser workaround: https://github.com/abelnotes/abelnotes/pull/48

Web platform:
- Pointer Events (W3C): https://w3c.github.io/pointerevents/ and https://www.w3.org/TR/pointerevents3/
- MDN getPredictedEvents: https://developer.mozilla.org/en-US/docs/Web/API/PointerEvent/getPredictedEvents
- MDN PointerEvent: https://developer.mozilla.org/docs/Web/API/PointerEvent
- WebKit features in Safari 18.2 (coalesced/predicted, altitude/azimuth): https://webkit.org/blog/16301/webkit-features-in-safari-18-2/
- Apple Pencil pressure in the browser (practitioner notes): https://dev.to/sendotltd/reading-apple-pencil-pressure-in-the-browser-pointerevent-getcoalescedevents-and-the-2e23
- Ink API / Delegated Ink Trail: https://wicg.github.io/ink-enhancement/ , https://developer.mozilla.org/en-US/docs/Web/API/Ink_API , https://github.com/MicrosoftEdge/MSEdgeExplainers/blob/main/WebInkEnhancement/explainer.md
- Mixed real-world results for pointerrawupdate/desynchronized: https://news.ycombinator.com/item?id=40696125
- Firefox getCoalescedEvents: https://bugzilla.mozilla.org/show_bug.cgi?id=1303957

Ink rendering:
- perfect-freehand Dart (MIT): https://github.com/steveruizok/perfect-freehand-dart , https://pub.dev/packages/perfect_freehand
- freehand (tldraw fork port): https://pub.dev/documentation/freehand/latest/
- 1€ filter: Casiez, Roussel, Vogel, CHI 2012, https://gery.casiez.net/1euro/

Recognition and grading:
- $Q recogniser (MobileHCI 2018): https://dl.acm.org/doi/10.1145/3229434.3229465 , https://depts.washington.edu/acelab/proj/dollar/qdollar.html
- $P+ : https://depts.washington.edu/acelab/proj/dollar/pdollarplus.html
- hanzi-writer (MIT) stroke matching: https://github.com/chanind/hanzi-writer/blob/master/src/strokeMatches.ts
- hanzi-writer-data (Arphic PL): https://github.com/chanind/hanzi-writer-data
- Make Me a Hanzi: https://github.com/skishore/makemeahanzi
- AnimCJK: https://github.com/parsimonhi/animCJK
- Hershey fonts: https://web.mit.edu/ghostscript/www/Hershey.htm , https://solhsa.com/hershey/

Runtimes:
- ONNX Runtime Web: https://onnxruntime.ai/docs/get-started/with-javascript/web.html ; size discussion https://github.com/microsoft/onnxruntime/discussions/24161 ; dist sizes https://cdn.jsdelivr.net/npm/onnxruntime-web/dist/
- LiteRT.js: https://developers.googleblog.com/litertjs-googles-high-performance-web-ai-inference/ , https://www.npmjs.com/package/@litertjs/core

Datasets:
- CASIA-OLHWDB application form/terms: https://nlpr.ia.ac.cn/databases/download/CASIA-OLHWDB-Chinese.pdf
- Online-KHATT: http://www.ccse.kfupm.edu.sa/dbs/onlinekhatt/index.php
- AltecOnDB: https://arxiv.org/abs/1412.7626
- CHAKEL-DB: https://www.scitepress.org/Papers/2020/88043/88043.pdf
- OHASD: https://www.researchgate.net/publication/255687240
- Calliar (MIT): https://github.com/ARBML/Calliar
- HKR (CC BY-NC-ND 4.0): https://github.com/abdoelsayed2016/HKR_Dataset
- Cyrillic Handwriting Dataset (CC0): https://www.kaggle.com/datasets/constantinwerner/cyrillic-handwriting-dataset

Fonts:
- Google Fonts (OFL) pages for Amiri, Noto Naskh/Kufi Arabic, Scheherazade New, Aref Ruqaa, Reem Kufi, LXGW WenKai (TC), Ma Shan Zheng,
  Zhi Mang Xing, Liu Jian Mao Cao, Bad Script, Marck Script, Caveat, Playwrite: https://fonts.google.com
- Cyrillic scripts on Google Fonts overview: https://type.today/en/journal/scripts
- TW-Kai licence notes: https://en.wikipedia.org/wiki/List_of_CJK_fonts (official terms: https://data.gov.tw/license)
