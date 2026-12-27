// Synthetic pen input for driving escriba in a browser over CDP.
//
// Load the app with ?e2e=1 (semantics on, so controls are findable by
// their `flt-semantics-identifier`), evaluate this file once in the page
// (CDP Runtime.evaluate), then call the helpers with awaitPromise: true:
//
//   await escribaE2E.ids()                        // identifiers on screen
//   await escribaE2E.write('slot-calibration', 'o')
//   await escribaE2E.tap('calibration-done')
//   await escribaE2E.write('slot-target', 'cross')
//   await escribaE2E.waitForVerdict()             // checked automatically
//   await escribaE2E.tap('practice-check')        // or: check now
//
// Strokes are PointerEvents (pointerType 'pen', varying pressure and tilt,
// real time between samples, so the app measures a plausible pace)
// dispatched on the <flutter-view> element at the writing surface's
// position. Shapes are drawn inside the slot's square lesson box (the same
// geometry as slotFrame() in lib/notebook/pages/practice_page.dart).
(() => {
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

  // The app's `escriba:e2e` console lines, kept for waitForVerdict().
  const lines = window.__escribaE2ELines || (window.__escribaE2ELines = []);
  if (!window.__escribaE2EConsole) {
    const orig = console.log.bind(console);
    window.__escribaE2EConsole = orig;
    console.log = (...args) => {
      const s = args.map(String).join(' ');
      if (s.startsWith('escriba:e2e ')) lines.push(s);
      orig(...args);
    };
  }

  /** querySelector that also looks inside open shadow roots. */
  function deepQuery(selector, root = document) {
    const hit = root.querySelector(selector);
    if (hit) return hit;
    for (const el of root.querySelectorAll('*')) {
      if (el.shadowRoot) {
        const h = deepQuery(selector, el.shadowRoot);
        if (h) return h;
      }
    }
    return null;
  }

  function deepQueryAll(selector, root = document, out = []) {
    out.push(...root.querySelectorAll(selector));
    for (const el of root.querySelectorAll('*')) {
      if (el.shadowRoot) deepQueryAll(selector, el.shadowRoot, out);
    }
    return out;
  }

  /** The element Flutter listens on for pointer events. */
  function view() {
    const v = deepQuery('flutter-view') || deepQuery('flt-glass-pane');
    if (!v) throw new Error('no <flutter-view>: is the app loaded?');
    return v;
  }

  /** The semantics node for an identifier (exact, or a RegExp source). */
  function find(id) {
    const exact = deepQuery(`[flt-semantics-identifier="${id}"]`);
    if (exact) return exact;
    const re = new RegExp(id);
    const any = deepQueryAll('[flt-semantics-identifier]').find((e) => re.test(e.getAttribute('flt-semantics-identifier')));
    if (!any) throw new Error(`no semantics node "${id}" (load with ?e2e=1; see escribaE2E.ids())`);
    return any;
  }

  function rectOf(id) {
    const r = find(id).getBoundingClientRect();
    if (r.width === 0 || r.height === 0) throw new Error(`"${id}" has an empty rect`);
    return r;
  }

  /** The square lesson box inside a writing slot (client coordinates). */
  function lessonBox(id) {
    const r = rectOf(id);
    const pad = r.height * 0.05;
    // The automatic pen cell is 37.5 mm at 96 px per inch (writing_size.dart).
    const side = Math.max(1, Math.min(r.height - 2 * pad, r.width - 2 * pad, (37.5 * 96) / 25.4));
    const top = r.top + (r.height - side) / 2;
    // On the left for right-to-left scripts too.
    const left = r.left + pad * 2;
    return { left, top, side };
  }

  let nextPointerId = 10;

  function fire(type, x, y, init) {
    const ev = new PointerEvent(type, {
      bubbles: true,
      cancelable: true,
      composed: true,
      clientX: x,
      clientY: y,
      screenX: x,
      screenY: y,
      view: window,
      ...init,
    });
    view().dispatchEvent(ev);
  }

  /**
   * One stroke through `points` ([x, y] in client px), a sample every
   * `stepMs`. Pressure rises, holds and falls; tilt sways a little.
   */
  async function stroke(points, { stepMs = 16, pointerType = 'pen', hover = true } = {}) {
    const pointerId = nextPointerId++;
    const base = { pointerId, pointerType, isPrimary: true, width: 1, height: 1 };
    const n = points.length;
    const pressure = (i) => {
      const t = n < 2 ? 0.5 : i / (n - 1);
      return Math.max(0.05, Math.min(1, 0.25 + 0.6 * Math.sin(Math.PI * t) + 0.05 * Math.sin(i)));
    };
    const tilt = (i) => ({ tiltX: Math.round(20 + 5 * Math.sin(i / 3)), tiltY: Math.round(-10 + 4 * Math.cos(i / 4)) });
    const [x0, y0] = points[0];
    if (hover && pointerType === 'pen') {
      // A short in-air approach (the app records hover before pen-down).
      for (let k = 3; k > 0; k--) {
        fire('pointermove', x0 - k * 3, y0 - k * 3, { ...base, buttons: 0, button: -1, pressure: 0, ...tilt(0) });
        await sleep(stepMs);
      }
    }
    fire('pointerdown', x0, y0, { ...base, buttons: 1, button: 0, pressure: pressure(0), ...tilt(0) });
    for (let i = 1; i < n; i++) {
      await sleep(stepMs);
      const [x, y] = points[i];
      fire('pointermove', x, y, { ...base, buttons: 1, button: -1, pressure: pressure(i), ...tilt(i) });
    }
    await sleep(stepMs);
    const [xn, yn] = points[n - 1];
    fire('pointerup', xn, yn, { ...base, buttons: 0, button: 0, pressure: 0, ...tilt(n - 1) });
    await sleep(stepMs * 2);
  }

  /** Shapes in unit box coordinates (0..1, y down); each is a list of strokes. */
  function line(ax, ay, bx, by, k = 14) {
    return Array.from({ length: k + 1 }, (_, i) => [ax + ((bx - ax) * i) / k, ay + ((by - ay) * i) / k]);
  }
  function arc(cx, cy, rx, ry, a0, a1, k = 32) {
    return Array.from({ length: k + 1 }, (_, i) => {
      const a = a0 + ((a1 - a0) * i) / k;
      return [cx + rx * Math.cos(a), cy + ry * Math.sin(a)];
    });
  }
  const shapes = {
    // Small letters sit between the x-height and the baseline (~0.75 of the box).
    o: [arc(0.5, 0.58, 0.18, 0.17, -Math.PI / 2, (3 * Math.PI) / 2)],
    l: [line(0.5, 0.15, 0.5, 0.75)],
    i: [line(0.5, 0.42, 0.5, 0.75), line(0.5, 0.28, 0.5, 0.3, 2)],
    c: [arc(0.52, 0.58, 0.18, 0.17, -Math.PI / 4, (-7 * Math.PI) / 4)],
    n: [line(0.36, 0.42, 0.36, 0.75), [...arc(0.5, 0.52, 0.14, 0.1, Math.PI, 2 * Math.PI, 12), ...line(0.64, 0.52, 0.64, 0.75, 8)]],
    cross: [line(0.2, 0.5, 0.8, 0.5), line(0.5, 0.15, 0.5, 0.85)],
    one: [line(0.15, 0.5, 0.85, 0.5)],
    zigzag: [[[0.2, 0.4], [0.4, 0.7], [0.6, 0.4], [0.8, 0.7]].flatMap(([x, y], i, a) => (i ? line(a[i - 1][0], a[i - 1][1], x, y, 6).slice(1) : [[x, y]]))],
  };

  /** Writes `shape` (a name in `shapes`, or a list of strokes in unit box coordinates) in slot `id`. */
  async function write(id, shape = 'o', opts = {}) {
    const strokes = typeof shape === 'string' ? shapes[shape] : shape;
    if (!strokes) throw new Error(`unknown shape ${shape}; one of ${Object.keys(shapes)}`);
    const b = lessonBox(id);
    for (const s of strokes) {
      await stroke(s.map(([u, v]) => [b.left + u * b.side, b.top + v * b.side]), opts);
      await sleep(opts.gapMs ?? 250);
    }
    return { id, strokes: strokes.length, box: b };
  }

  /** Taps the centre of a control with a mouse click (down + up). */
  async function tap(id) {
    const r = rectOf(id);
    const x = r.left + r.width / 2;
    const y = r.top + r.height / 2;
    const base = { pointerId: 1, pointerType: 'mouse', isPrimary: true };
    fire('pointerdown', x, y, { ...base, buttons: 1, button: 0, pressure: 0.5 });
    await sleep(60);
    fire('pointerup', x, y, { ...base, buttons: 0, button: 0, pressure: 0 });
    await sleep(100);
    return { id, x, y };
  }

  /** Identifiers currently in the semantics tree. */
  function ids() {
    return deepQueryAll('[flt-semantics-identifier]').map((e) => e.getAttribute('flt-semantics-identifier'));
  }

  /**
   * Waits for the next `attempt graded` line after this call (the automatic
   * check fires after a wait that depends on how finished the glyph looks:
   * about 0.3–0.9 s when complete, up to 8 s when it looks unfinished).
   * Resolves with the line; rejects after `timeoutMs`.
   */
  async function waitForVerdict({ timeoutMs = 12000, since = lines.length } = {}) {
    const t0 = Date.now();
    while (Date.now() - t0 < timeoutMs) {
      const hit = lines.slice(since).find((l) => l.startsWith('escriba:e2e attempt graded '));
      if (hit) return hit;
      await sleep(100);
    }
    throw new Error(`no verdict within ${timeoutMs} ms (last line: ${lines[lines.length - 1]})`);
  }

  window.escribaE2E = { ids, find, rectOf, lessonBox, stroke, write, tap, shapes, sleep, waitForVerdict, lines };
  return Object.keys(window.escribaE2E);
})();
