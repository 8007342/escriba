// Escriba browser TTS Web Worker (Piper ONNX/WASM + OPFS voice cache).
//
// Defaults to compact Piper `low` voices (<25 MiB) and supports direct client
// download of `medium` voices from Hugging Face (`rhasspy/piper-voices`) into
// OPFS so repeat pronunciation works 100% offline. When a voice is not yet
// cached or ONNX runtime is not loaded, replies `{ ok: false, fallback: true }`
// immediately so `WebSpeechService` uses the zero-download Web Speech API.

const HF_BASE = 'https://huggingface.co/rhasspy/piper-voices/resolve/main';

const VOICE_CATALOG = {
  'ar-SA': {
    low: 'ar/ar_JO/kareem/low/ar_JO-kareem-low.onnx',
    medium: 'ar/ar_JO/kareem/medium/ar_JO-kareem-medium.onnx',
  },
  'ru-RU': {
    low: 'ru/ru_RU/ruslan/medium/ru_RU-ruslan-medium.onnx',
    medium: 'ru/ru_RU/irina/medium/ru_RU-irina-medium.onnx',
  },
  'hi-IN': {
    low: 'hi/hi_IN/rohan/medium/hi_IN-rohan-medium.onnx',
    medium: 'hi/hi_IN/pratham/medium/hi_IN-pratham-medium.onnx',
  },
  'zh-CN': {
    low: 'zh/zh_CN/huayan/x_low/zh_CN-huayan-x_low.onnx',
    medium: 'zh/zh_CN/huayan/medium/zh_CN-huayan-medium.onnx',
  },
  'zh-TW': {
    low: 'zh/zh_CN/huayan/x_low/zh_CN-huayan-x_low.onnx',
    medium: 'zh/zh_CN/huayan/medium/zh_CN-huayan-medium.onnx',
  },
  'en-US': {
    low: 'en/en_US/lessac/low/en_US-lessac-low.onnx',
    medium: 'en/en_US/lessac/medium/en_US-lessac-medium.onnx',
  },
  'fr-FR': {
    low: 'fr/fr_FR/siwis/low/fr_FR-siwis-low.onnx',
    medium: 'fr/fr_FR/siwis/medium/fr_FR-siwis-medium.onnx',
  },
  'es-ES': {
    low: 'es/es_ES/davefx/medium/es_ES-davefx-medium.onnx',
    medium: 'es/es_ES/sharvard/medium/es_ES-sharvard-medium.onnx',
  },
};

const pcmCache = new Map();
const loadedSessions = new Map();

async function opfsDir() {
  if (!self.navigator || !self.navigator.storage || !self.navigator.storage.getDirectory) {
    return null;
  }
  const root = await self.navigator.storage.getDirectory();
  return root.getDirectoryHandle('escriba-voices', { create: true });
}

function voiceKey(locale, tier) {
  return `${locale}_${tier}`.replace(/[^a-zA-Z0-9_-]/g, '_');
}

async function hasCachedVoice(locale, tier) {
  try {
    const dir = await opfsDir();
    if (!dir) return false;
    await dir.getFileHandle(`${voiceKey(locale, tier)}.onnx`);
    return true;
  } catch (_) {
    return false;
  }
}

async function downloadVoiceFromHF(locale, tier) {
  const entry = VOICE_CATALOG[locale];
  const rel = entry && (entry[tier] || entry.low);
  if (!rel) return { ok: false, locale, tier, cached: false, error: 'no voice in catalog' };
  const dir = await opfsDir();
  if (!dir) return { ok: false, locale, tier, cached: false, error: 'OPFS unavailable' };

  const onnxUrl = `${HF_BASE}/${rel}`;
  const cfgUrl = `${onnxUrl}.json`;
  const [onnxRes, cfgRes] = await Promise.all([fetch(onnxUrl), fetch(cfgUrl)]);
  if (!onnxRes.ok || !cfgRes.ok) {
    return { ok: false, locale, tier, cached: false, error: `HTTP ${onnxRes.status}` };
  }
  const [onnxBuf, cfgBuf] = await Promise.all([onnxRes.arrayBuffer(), cfgRes.arrayBuffer()]);
  const k = voiceKey(locale, tier);

  const onnxHandle = await dir.getFileHandle(`${k}.onnx`, { create: true });
  const w1 = await onnxHandle.createWritable();
  await w1.write(onnxBuf);
  await w1.close();

  const cfgHandle = await dir.getFileHandle(`${k}.onnx.json`, { create: true });
  const w2 = await cfgHandle.createWritable();
  await w2.write(cfgBuf);
  await w2.close();

  return { ok: true, type: 'status', locale, tier, cached: true, ready: typeof self.ort !== 'undefined', model: rel };
}

async function synthesizePiper(text, locale, rate) {
  const cacheKey = `${locale}|${Number(rate || 1).toFixed(2)}|${text}`;
  if (pcmCache.has(cacheKey)) {
    return pcmCache.get(cacheKey);
  }
  // Check OPFS for cached Piper voice (prefer medium if user downloaded it, else low).
  const hasMedium = await hasCachedVoice(locale, 'medium');
  const hasLow = hasMedium || (await hasCachedVoice(locale, 'low'));
  if (!hasLow || typeof self.ort === 'undefined') {
    return { ok: false, fallback: true };
  }
  const tier = hasMedium ? 'medium' : 'low';
  const k = voiceKey(locale, tier);
  try {
    let entry = loadedSessions.get(k);
    if (!entry) {
      const dir = await opfsDir();
      const onnxFile = await (await dir.getFileHandle(`${k}.onnx`)).getFile();
      const cfgFile = await (await dir.getFileHandle(`${k}.onnx.json`)).getFile();
      const cfg = JSON.parse(await cfgFile.text());
      const session = await self.ort.InferenceSession.create(await onnxFile.arrayBuffer(), {
        executionProviders: ['wasm'],
      });
      entry = { session, cfg };
      loadedSessions.set(k, entry);
    }
    const { session, cfg } = entry;
    const idMap = cfg.phoneme_id_map || {};
    const ids = [BigInt(1)];
    for (const ch of text) {
      const mapped = idMap[ch];
      if (Array.isArray(mapped)) {
        for (const m of mapped) ids.push(BigInt(m), BigInt(0));
      }
    }
    ids.push(BigInt(2));
    const input = new self.ort.Tensor('int64', BigInt64Array.from(ids), [1, ids.length]);
    const lengths = new self.ort.Tensor('int64', BigInt64Array.from([BigInt(ids.length)]), [1]);
    const lengthScale = 1.0 / Math.max(0.65, Math.min(1.35, Number(rate || 1.0)));
    const scales = new self.ort.Tensor('float32', Float32Array.from([0.667, lengthScale, 0.8]), [3]);
    const out = await session.run({ input, input_lengths: lengths, scales });
    const firstKey = Object.keys(out)[0];
    const pcm = out[firstKey] && out[firstKey].data ? new Float32Array(out[firstKey].data) : null;
    const sampleRate = (cfg.audio && cfg.audio.sample_rate) || 22050;
    if (!pcm || pcm.length === 0) return { ok: false, fallback: true };
    const result = { ok: true, pcm, sampleRate };
    pcmCache.set(cacheKey, result);
    if (pcmCache.size > 32) {
      pcmCache.delete(pcmCache.keys().next().value);
    }
    return result;
  } catch (_) {
    return { ok: false, fallback: true };
  }
}

self.onmessage = async (event) => {
  const msg = event.data || {};
  const id = msg.id;
  try {
    if (msg.type === 'download') {
      const res = await downloadVoiceFromHF(msg.locale, msg.tier || 'medium');
      self.postMessage({ id, ...res });
      return;
    }
    if (msg.type === 'status') {
      const cached = (await hasCachedVoice(msg.locale, 'medium')) || (await hasCachedVoice(msg.locale, 'low'));
      // ready: downloaded, and the runtime that speaks it is loaded.
      self.postMessage({ id, type: 'status', locale: msg.locale, cached, ready: cached && typeof self.ort !== 'undefined' });
      return;
    }
    if (msg.type === 'prefetch') {
      const res = await synthesizePiper(msg.text || '', msg.locale || 'en-US', msg.rate || 1.0);
      self.postMessage({ id, ok: !!res.ok });
      return;
    }
    if (msg.type === 'synthesize') {
      const res = await synthesizePiper(msg.text || '', msg.locale || 'en-US', msg.rate || 1.0);
      self.postMessage({ id, ...res });
      return;
    }
    self.postMessage({ id, ok: false });
  } catch (err) {
    self.postMessage({ id, ok: false, fallback: true, error: String(err) });
  }
};
