// Speaks with Piper voices, on the device: eSpeak NG writes the text in
// phonemes, ONNX Runtime turns them into sound. Voices come from Hugging Face
// in pieces and are kept in OPFS; which ones, the page says
// (lib/audio/piper_voices.dart). The text never leaves this worker.
//
// The runtime is put in ./voice/ by tool/tts/runtime.sh. Without it every
// answer is "no", and the page speaks with the browser's voices.

const HERE = new URL('./voice/', self.location.href).href;
const DIR = 'escriba-voices-2';
const PIECE = 4 << 20;

// ---------------------------------------------------------------- the files

async function folder() {
  const root = await self.navigator.storage.getDirectory();
  return root.getDirectoryHandle(DIR, { create: true });
}

async function sizeOf(dir, name) {
  try {
    return (await (await dir.getFileHandle(name)).getFile()).size;
  } catch (_) {
    return -1;
  }
}

// Sync handles: Safari had no other way to write for years.
async function write(dir, name, bytes, at) {
  const h = await (await dir.getFileHandle(name, { create: true })).createSyncAccessHandle();
  try {
    if (at === 0) h.truncate(0);
    // Another tab was here first: its piece is as good.
    else if (h.getSize() !== at) return false;
    h.write(bytes, { at });
    h.flush();
    return true;
  } finally {
    h.close();
  }
}

const drop = (dir, name) => dir.removeEntry(name).catch(() => {});

// What is here. `voices`: [{id, size}] known to the page; others are old.
async function probe(voices) {
  let runtime = null;
  try {
    const res = await fetch(HERE + 'voice.json');
    if (res.ok) runtime = JSON.parse(await res.text());
  } catch (_) { /* the start page, or no network */ }
  const dir = await folder();
  if (!self.FileSystemFileHandle || !('createSyncAccessHandle' in self.FileSystemFileHandle.prototype)) throw new Error('no storage');
  const have = {};
  for (const v of voices) {
    const done = (await sizeOf(dir, v.id + '.ok')) >= 0;
    have[v.id] = done ? v.size : Math.max(0, await sizeOf(dir, v.id + '.onnx'));
  }
  const known = new Set(voices.map((v) => v.id));
  for await (const name of dir.keys()) if (!known.has(name.replace(/\.(onnx|json|ok)$/, ''))) await drop(dir, name);
  const root = await self.navigator.storage.getDirectory();
  await root.removeEntry('escriba-voices', { recursive: true }).catch(() => {});
  let free = -1;
  try {
    const e = await self.navigator.storage.estimate();
    free = e.quota - e.usage;
  } catch (_) { /* not told */ }
  return { ok: true, runtime: !!runtime, free, have: JSON.stringify(have) };
}

// Fetches the next piece of a voice. `have`: how much is here now.
async function piece({ voice, url, size, sha256 }) {
  const dir = await folder();
  const file = voice + '.onnx';
  if ((await sizeOf(dir, voice + '.ok')) >= 0) return { ok: true, have: size };
  let have = Math.max(0, await sizeOf(dir, file));
  if (have > size) {
    await drop(dir, file);
    have = 0;
  }
  if (have < size) {
    const end = Math.min(size, have + PIECE);
    // Not kept twice: the browser's cache would hold every piece as well.
    const res = await fetch(url, { headers: { Range: `bytes=${have}-${end - 1}` }, cache: 'no-store' });
    if (res.status !== 206) {
      await res.body?.cancel();
      return { ok: false, have, error: `HTTP ${res.status}` };
    }
    const bytes = new Uint8Array(await res.arrayBuffer());
    if (bytes.length !== end - have) return { ok: false, have, error: 'short' };
    if (await write(dir, file, bytes, have)) have = end;
  }
  if (have < size) return { ok: true, have };
  const cfg = await fetch(url + '.json', { cache: 'no-store' });
  if (!cfg.ok) return { ok: false, have: size - 1, error: `HTTP ${cfg.status}` };
  const cfgText = await cfg.text();
  JSON.parse(cfgText);
  const model = await (await (await dir.getFileHandle(file)).getFile()).arrayBuffer();
  const sum = Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', model)), (b) => b.toString(16).padStart(2, '0')).join('');
  if (sum !== sha256) {
    await drop(dir, file);
    return { ok: false, have: 0, error: 'checksum' };
  }
  await write(dir, voice + '.json', new TextEncoder().encode(cfgText), 0);
  await write(dir, voice + '.ok', new Uint8Array([1]), 0);
  // The runtime now too, so that sw.js keeps it for use without a network.
  await Promise.all([ort(), espeak(JSON.parse(cfgText).espeak.voice)]).catch(() => {});
  return { ok: true, have: size };
}

// ----------------------------------------------------------- the two engines

let ortReady = null;
function ort() {
  return ortReady ??= (async () => {
    const o = await import(HERE + 'ort.wasm.bundle.min.mjs');
    o.env.wasm.numThreads = 1;
    o.env.wasm.wasmPaths = { wasm: HERE + 'ort-wasm-simd-threaded.wasm' };
    o.env.logLevel = 'error';
    // Fetched now, not when the first voice is opened.
    await fetch(HERE + 'ort-wasm-simd-threaded.wasm').then((r) => r.arrayBuffer()).then((b) => { o.env.wasm.wasmBinary = b; });
    return o;
  })().catch((e) => { ortReady = null; throw e; });
}

let espeakReady = null;
const dictionaries = new Map();
async function espeak(voice) {
  espeakReady ??= (async () => {
    const module = await (await import(HERE + 'espeak-ng.js')).default();
    return { module, worker: new module.eSpeakNGWorker() };
  })().catch((e) => { espeakReady = null; throw e; });
  const e = await espeakReady;
  const lang = voice.split('-')[0];
  if (!dictionaries.has(lang)) {
    dictionaries.set(lang, fetch(HERE + 'dict/' + lang).then(async (r) => {
      if (!r.ok) throw new Error('no dictionary');
      e.module.FS.writeFile(`/usr/share/espeak-ng-data/${lang}_dict`, new Uint8Array(await r.arrayBuffer()));
    }).catch((x) => { dictionaries.delete(lang); throw x; }));
  }
  await dictionaries.get(lang);
  if (e.worker.set_voice(voice) !== 0) throw new Error('no such language');
  return e;
}

// The model's durations are inside it, not among its outputs. A protobuf
// message may be continued: a second `graph` holding one more output is
// joined with the first.
function withDurations(model) {
  const name = new TextEncoder().encode('/Ceil_output_0');
  const value = [0x0a, name.length, ...name];
  const output = [0x62, value.length, ...value];
  const more = [0x3a, output.length, ...output];
  const all = new Uint8Array(model.byteLength + more.length);
  all.set(new Uint8Array(model));
  all.set(more, model.byteLength);
  return all;
}

// Two voices at most: each takes some 100 MB.
const open = new Map();
async function session(voice) {
  let v = open.get(voice);
  if (v) {
    open.delete(voice);
    open.set(voice, v);
    return v;
  }
  const o = await ort(), dir = await folder();
  if ((await sizeOf(dir, voice + '.ok')) < 0) throw new Error('not here');
  const file = async (n) => (await dir.getFileHandle(n)).getFile();
  const cfg = JSON.parse(await (await file(voice + '.json')).text());
  const model = await (await file(voice + '.onnx')).arrayBuffer();
  const options = { executionProviders: ['wasm'] };
  let s;
  try {
    s = await o.InferenceSession.create(withDurations(model), options);
  } catch (_) {
    s = await o.InferenceSession.create(new Uint8Array(model), options);
  }
  v = { o, s, cfg };
  open.set(voice, v);
  if (open.size > 2) {
    const [old, x] = open.entries().next().value;
    open.delete(old);
    await x.s.release();
  }
  return v;
}

// ------------------------------------------------------------- the phonemes

const MARKS = /([.!?…。！？؟।]+|[,;:،؛、，；：]+)["'”’»)\]]*(?=\s|$)/gu;
const SAID = { '.': '.', '…': '.', '。': '.', '।': '.', '!': '!', '！': '!', '?': '?', '？': '?', '؟': '?', ',': ',', '،': ',', '、': ',', '，': ',', ';': ';', '؛': ';', '；': ';', ':': ':', '：': ':' };

function clauses(text) {
  const out = [];
  let at = 0;
  for (const m of text.matchAll(MARKS)) {
    out.push({ at, text: text.slice(at, m.index), mark: SAID[m[1][0]] });
    at = m.index + m[0].length;
  }
  if (text.slice(at).trim()) out.push({ at, text: text.slice(at), mark: '.' });
  return out.filter((c) => /[\p{L}\p{N}]/u.test(c.text));
}

function cString(heap, p) {
  let e = p;
  while (heap[e]) e++;
  return new TextDecoder().decode(heap.subarray(p, e));
}

// The words of a clause in phonemes: [{at: offset in the clause, ipa}].
function phonemes({ module, worker }, text) {
  const clean = (s) => s.replace(/\([^)]*\)|[_\u200d\n]/g, '');
  const groups = clean(cString(module.HEAPU8, worker.convert_to_phonemes(text, true).ptr)).split(' ').filter(Boolean);
  // eSpeak counts letters; the page counts UTF-16.
  const offsets = [];
  let u = 0;
  for (const c of text) {
    offsets.push(u);
    u += c.length;
  }
  const words = [];
  worker.synthesize(text, (_, events) => {
    for (const e of events) {
      if (e.type === 'word') words.push({ at: offsets[Math.max(0, e.text_position - 1)] ?? 0, ipa: '' });
      else if (e.type === 'phoneme' && words.length) words[words.length - 1].ipa += clean(e.id || '');
    }
  });
  const said = words.filter((w) => w.ipa).sort((a, b) => a.at - b.at);
  if (!groups.length) return said;
  return groups.map((ipa, i) => ({
    at: said.length === groups.length ? said[i].at : (said[Math.floor((i * said.length) / groups.length)]?.at ?? 0),
    ipa,
  }));
}

// Sentences as the model reads them, each with the words that begin in it.
function sentences(engine, cfg, text) {
  const map = cfg.phoneme_id_map, joined = new Set((cfg.vowel_clusters || []).map((c) => c.join('')));
  const fresh = () => ({ ids: [1, 0], words: [] });
  const out = [];
  let s = fresh();
  const say = (chars) => {
    for (let i = 0; i < chars.length; i++) {
      let p = chars[i];
      if (i + 1 < chars.length && joined.has(p + chars[i + 1]) && map[p + chars[i + 1]]) p += chars[++i];
      for (const id of map[p] || []) s.ids.push(id, 0);
    }
  };
  const close = () => {
    if (s.words.length) {
      s.ids.push(2);
      out.push(s);
    }
    s = fresh();
  };
  for (const c of clauses(text)) {
    phonemes(engine, c.text).forEach((w, i) => {
      if (i > 0) say([' ']);
      s.words.push({ at: c.at + w.at, id: s.ids.length });
      say([...w.ipa.normalize('NFD')]);
    });
    say([c.mark]);
    if (/[.!?]/.test(c.mark) || s.ids.length > 700) close();
    else say([' ']);
  }
  close();
  return out;
}

// ---------------------------------------------------------------- the sound

const GAP = 0.22;
const cache = new Map();

// {pcm, sampleRate, exact, words: Float64Array [offset, second, ...]}
async function synthesize({ voice, text, rate }) {
  const key = `${voice}|${Number(rate).toFixed(2)}|${text}`;
  const hit = cache.get(key);
  if (hit) return hit;
  const { o, s, cfg } = await session(voice);
  const engine = await espeak(cfg.espeak.voice);
  const { noise_scale: noise, length_scale: length, noise_w: noiseW } = cfg.inference;
  const sampleRate = cfg.audio.sample_rate, hop = cfg.hop_length || 256;
  const parts = [], words = [];
  let samples = 0, exact = true;
  for (const line of sentences(engine, cfg, text)) {
    if (parts.length) {
      const gap = new Float32Array(Math.round(GAP * sampleRate));
      parts.push(gap);
      samples += gap.length;
    }
    const n = line.ids.length;
    const out = await s.run({
      input: new o.Tensor('int64', BigInt64Array.from(line.ids, BigInt), [1, n]),
      input_lengths: new o.Tensor('int64', BigInt64Array.from([BigInt(n)]), [1]),
      scales: new o.Tensor('float32', Float32Array.from([noise, length / rate, noiseW]), [3]),
    });
    const pcm = out[s.outputNames[0]].data;
    const frames = out['/Ceil_output_0']?.data;
    if (!frames || frames.length !== n) exact = false;
    let at = 0, id = 0;
    for (const w of line.words) {
      for (; id < w.id; id++) at += exact ? frames[id] * hop : pcm.length / n;
      words.push(w.at, (samples + at) / sampleRate);
    }
    parts.push(pcm);
    samples += pcm.length;
  }
  if (!samples) throw new Error('nothing to say');
  const all = new Float32Array(samples);
  let at = 0, loud = 0.01;
  for (const p of parts) {
    all.set(p, at);
    at += p.length;
  }
  for (const x of all) loud = Math.max(loud, Math.abs(x));
  for (let i = 0; i < all.length; i++) all[i] *= 0.9 / loud;
  const res = { ok: true, pcm: all, sampleRate, exact, words: Float64Array.from(words) };
  cache.set(key, res);
  if (cache.size > 32) cache.delete(cache.keys().next().value);
  return res;
}

// One at a time: neither engine can do two things at once.
let line = Promise.resolve();
const inTurn = (f) => (line = line.then(f, f));
let wanted = 0;

async function answer(msg) {
  switch (msg.type) {
    case 'probe':
      return probe(JSON.parse(msg.voices));
    case 'piece':
      return piece(msg);
    case 'synthesize':
      wanted = msg.id;
      // Overtaken while it waited: nobody listens any more.
      return inTurn(() => (wanted === msg.id ? synthesize(msg) : { ok: false }));
    case 'prefetch':
      await inTurn(() => synthesize(msg));
      return { ok: true };
  }
  return { ok: false };
}

self.onmessage = async ({ data }) => {
  let res;
  try {
    res = await answer(data);
  } catch (e) {
    res = { ok: false, error: String(e) };
  }
  self.postMessage({ ...res, id: data.id });
};
