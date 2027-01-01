/*
  Escriba without a network.

  With a network nothing changes: every file is asked from the site first, so a
  new release is there on the next start; only the closed notebook's pictures
  come from here first, and are refreshed for the start after. Each answer is
  also kept, and used when the site cannot be reached or takes longer than
  PATIENCE (the page itself: PAGE_PATIENCE). After the first start the page asks for the rest (precache.json, written by
  tool/pwa/precache.sh: path -> checksum), so every script works offline and
  only changed files are fetched again.
*/
const CACHE = 'escriba-1';
const PATIENCE = 4000;
// The page itself is small, and until it is there nothing can be shown.
const PAGE_PATIENCE = 1500;
// The closed notebook's pictures, the first thing seen.
const COVER = new URL('assets/assets/cover/', self.registration.scope).href;
const LIST = new URL('precache.json', self.registration.scope).href;
let slowUntil = 0;

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil((async () => {
  for (const k of await caches.keys()) if (k.startsWith('escriba-') && k !== CACHE) await caches.delete(k);
  await self.clients.claim();
})()));

const keepable = (res) => res && res.status === 200 && res.type === 'basic' && !res.redirected;
// The site answers any unknown path with the start page; never keep that under
// the name of a script, a font or a lesson.
const isPage = (res) => (res.headers.get('content-type') || '').includes('text/html');

// Keeps a copy on the side: the page does not wait for it, and has its answer
// also when it cannot be written (a full disk, a store busy with the last start).
function keep(e, cache, res) {
  const page = e.request.mode === 'navigate';
  if (keepable(res) && isPage(res) === page) {
    e.waitUntil(cache.put(page ? self.registration.scope : e.request.url, res.clone()).catch(() => {}));
  }
  return res;
}

async function answer(e) {
  const req = e.request;
  const cache = await caches.open(CACHE);
  const page = req.mode === 'navigate';
  const kept = () => cache.match(page ? self.registration.scope : req.url);
  const cover = req.url.startsWith(COVER);
  if (Date.now() < slowUntil || cover) {
    const hit = await kept();
    if (hit) {
      if (cover) e.waitUntil(fetch(req).then((res) => keep(e, cache, res)).catch(() => {}));
      return hit;
    }
  }
  const net = fetch(req).then((res) => keep(e, cache, res));
  e.waitUntil(net.catch(() => {}));
  const late = new Promise((ok) => setTimeout(ok, page ? PAGE_PATIENCE : PATIENCE));
  let res;
  try {
    res = await Promise.race([net, late]);
  } catch (_) { /* no network */ }
  if (res && res.status < 500) return res;
  const hit = await kept();
  if (!hit) return net;
  slowUntil = Date.now() + 30000;
  return hit;
}

self.addEventListener('fetch', (e) => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== self.location.origin || e.request.headers.has('range')) return;
  if (url.href === LIST || url.pathname.endsWith('/sw.js')) return;
  e.respondWith(answer(e));
});

// The page tells what it loaded before this worker was there.
self.addEventListener('message', (e) => {
  if (e.data && e.data.fill) e.waitUntil(fill(e.data.loaded || []));
});

let filling = null;
function fill(loaded) {
  return filling ??= (async () => {
    const cache = await caches.open(CACHE);
    const scope = self.registration.scope;
    const get = async (url, init) => {
      const res = await fetch(url, init);
      if (keepable(res) && (isPage(res) === (url === scope))) {
        await cache.put(url, res);
        return true;
      }
      return false;
    };
    for (const url of [scope, ...loaded]) {
      if (url.startsWith(scope) && url !== LIST && !url.endsWith('/sw.js') && !(await cache.match(url))) await get(url).catch(() => {});
    }
    const res = await fetch(LIST, { cache: 'no-cache' });
    if (!keepable(res) || isPage(res)) return;
    const list = await res.json();
    // Files of one language: only those the app has asked for already.
    for (const files of Object.values(list.lang || {})) {
      for (const p of Object.keys(files)) if (await cache.match(new URL(p, scope).href)) list[p] = files[p];
    }
    delete list.lang;
    const old = await cache.match(LIST);
    const had = old ? await old.json() : {};
    const done = {};
    const todo = Object.keys(list);
    // A few at a time: the page goes on working meanwhile.
    await Promise.all(Array.from({ length: 4 }, async () => {
      for (let p; (p = todo.shift()) !== undefined;) {
        const url = new URL(p, scope).href;
        try {
          if (had[p] === list[p] && (await cache.match(url)) || await get(url, { cache: 'no-cache' })) done[p] = list[p];
        } catch (_) { /* next time */ }
      }
    }));
    for (const p of Object.keys(had)) if (!(p in list)) await cache.delete(new URL(p, scope).href);
    await cache.put(LIST, new Response(JSON.stringify(done), { headers: { 'content-type': 'application/json' } }));
  })().catch(() => {}).finally(() => { filling = null; });
}
