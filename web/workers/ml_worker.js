// Escriba client-side ONNX handwriting recognition Web Worker.
//
// Runs quantized INT8 per-script models (`assets/models/<script>.onnx`) via
// `onnxruntime-web` with automatic WebGPU -> WebNN -> WASM SIMD execution
// provider selection and OPFS caching so inference stays 100% offline and
// never blocks the UI thread.

const MODEL_BASE = '../assets/assets/models';
let manifestCache = null;
const sessions = new Map();
let chosenEp = 'wasm';

async function detectBackend() {
  if (typeof navigator !== 'undefined' && navigator.gpu) {
    try {
      const adapter = await navigator.gpu.requestAdapter();
      if (adapter) return 'webgpu';
    } catch (_) {}
  }
  if (typeof navigator !== 'undefined' && navigator.ml) {
    return 'webnn';
  }
  return 'wasm';
}

async function opfsModelDir() {
  if (!self.navigator || !self.navigator.storage || !self.navigator.storage.getDirectory) {
    return null;
  }
  const root = await self.navigator.storage.getDirectory();
  return root.getDirectoryHandle('escriba-models', { create: true });
}

async function loadManifest() {
  if (manifestCache) return manifestCache;
  const res = await fetch(`${MODEL_BASE}/manifest.json`);
  if (!res.ok) return null;
  manifestCache = await res.json();
  return manifestCache;
}

async function fetchModelBytes(file) {
  const dir = await opfsModelDir();
  if (dir) {
    try {
      const fh = await dir.getFileHandle(file);
      const f = await fh.getFile();
      return await f.arrayBuffer();
    } catch (_) {}
  }
  const res = await fetch(`${MODEL_BASE}/${file}`);
  if (!res.ok) throw new Error(`HTTP ${res.status} for ${file}`);
  const buf = await res.arrayBuffer();
  if (dir) {
    try {
      const fh = await dir.getFileHandle(file, { create: true });
      const w = await fh.createWritable();
      await w.write(buf);
      await w.close();
    } catch (_) {}
  }
  return buf;
}

async function getSession(script) {
  if (sessions.has(script)) return sessions.get(script);
  if (typeof self.ort === 'undefined') return null;
  const manifest = await loadManifest();
  const entry = manifest && manifest.models && manifest.models[script];
  if (!entry) return null;
  const bytes = await fetchModelBytes(entry.file);
  chosenEp = await detectBackend();
  const eps = chosenEp === 'webgpu'
    ? ['webgpu', 'wasm']
    : (chosenEp === 'webnn' ? ['webnn', 'wasm'] : ['wasm']);
  const session = await self.ort.InferenceSession.create(bytes, { executionProviders: eps });
  const loaded = { session, classes: entry.classes };
  sessions.set(script, loaded);
  return loaded;
}

self.onmessage = async (event) => {
  const msg = event.data || {};
  const id = msg.id;
  try {
    if (msg.type === 'warmUp') {
      const s = await getSession(msg.script);
      self.postMessage({ id, ok: !!s, backend: chosenEp });
      return;
    }
    if (msg.type === 'classify') {
      const t0 = performance.now();
      const loaded = await getSession(msg.script);
      if (!loaded) {
        self.postMessage({ id, ok: false, fallback: true });
        return;
      }
      const feat = new Float32Array(msg.features || []);
      const tensor = new self.ort.Tensor('float32', feat, [1, feat.length]);
      const out = await loaded.session.run({ input: tensor });
      const logits = out.logits && out.logits.data ? out.logits.data : [];
      const pairs = [];
      for (let i = 0; i < loaded.classes.length && i < logits.length; i++) {
        const conf = Math.max(0, Math.min(1, (logits[i] + 1.0) * 0.5));
        pairs.push([loaded.classes[i], conf]);
      }
      pairs.sort((a, b) => b[1] - a[1]);
      const top = pairs.slice(0, 5);
      self.postMessage({
        id,
        ok: true,
        backend: chosenEp,
        glyphs: top.map((p) => p[0]),
        scores: top.map((p) => p[1]),
        latencyMs: Math.round(performance.now() - t0),
      });
      return;
    }
    self.postMessage({ id, ok: false });
  } catch (err) {
    self.postMessage({ id, ok: false, fallback: true, error: String(err) });
  }
};
