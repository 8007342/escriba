#!/usr/bin/env bash
# Puts what the Piper voices need beside web/workers/tts_worker.js, into
# build/web/workers/voice: ONNX Runtime Web (MIT) and eSpeak NG (GPL-3.0),
# which writes a text in the phonemes the voices read. Run after
# `flutter build web`; scripts/cf-build.sh does. Without it the app speaks
# with the browser's voices and offers no others.
#
# Pinned, unlike the rest of the build: eSpeak's loader is changed below, and
# the voices' files are read by exactly this runtime.
#   tool/tts/runtime.sh [build/web]
set -euo pipefail
OUT="$(cd "${1:-build/web}" && pwd)/workers/voice"
ORT=1.31.1 ORT_SHA=e46787f9b590f87c4cd74cfb7ab1a5b16aabcabc0c6d2be6ff5b6422c2934f8f20d1f235f555d5542e37e6de2ded5b0f75241e4bb366b993d7ad0ef793cd9447
ESPEAK=0.3.5 ESPEAK_SHA=2336e49bb35671cc1bfff44a80ea75ff4936d52b4a3750c5227f8aec65355cdee7ea99928b86ec93fd2d614b2041bcac0b8195cab5689a93662c89d4fc1144f8
# The licence texts of ONNX Runtime, which its package leaves out.
ORT_RAW="https://raw.githubusercontent.com/microsoft/onnxruntime/v$ORT"
ORT_LICENSE_SHA=2803e85846b04fb0b873c7f324df43113ad7a682bf58824d6f74d431db2242f375e986c6fe13c96a61964bb3724d0d87441a452e300af99c65f8951a8df10e11
ORT_NOTICES_SHA=9e67526f2e615397300e4d2b09f3e3eec70bd4d3193b38cffbb25ade558afa3419f38f973e7a9d16df7915b2a0daeba7c90a385b5695b12ba5cd0fb7d80edddc
# The dictionaries of the languages in lib/audio/piper_voices.dart.
DICTS="ar el en es fr hi it pt ro ru te"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fetch() { # url sha512 file
  curl -fsSL --retry 3 --retry-delay 5 -o "$3" "$1"
  echo "$2  $3" | sha512sum -c - >/dev/null || { echo "runtime.sh: wrong checksum: $1" >&2; exit 1; }
}
get() { # url sha512 dir
  fetch "$1" "$2" "$tmp/p.tgz"
  mkdir -p "$tmp/$3"
  tar -xzf "$tmp/p.tgz" -C "$tmp/$3" --strip-components=1
}
get "https://registry.npmjs.org/onnxruntime-web/-/onnxruntime-web-$ORT.tgz" "$ORT_SHA" ort
get "https://registry.npmjs.org/@echogarden/espeak-ng-emscripten/-/espeak-ng-emscripten-$ESPEAK.tgz" "$ESPEAK_SHA" espeak

rm -rf "$OUT"
mkdir -p "$OUT/dict"
cp "$tmp/ort/dist/ort-wasm-simd-threaded.wasm" "$OUT/"
# Not .mjs: some servers do not call that a script.
cp "$tmp/ort/dist/ort.wasm.bundle.min.mjs" "$OUT/ort.js"
cp "$tmp/espeak/COPYING" "$OUT/espeak-COPYING.txt"
fetch "$ORT_RAW/LICENSE" "$ORT_LICENSE_SHA" "$OUT/onnxruntime-LICENSE.txt"
fetch "$ORT_RAW/ThirdPartyNotices.txt" "$ORT_NOTICES_SHA" "$OUT/onnxruntime-ThirdPartyNotices.txt"
cat > "$OUT/NOTICE.txt" <<TXT
What runs Escriba's downloaded voices. Put together by tool/tts/runtime.sh in
https://github.com/8007342/escriba

ort.js, ort-wasm-simd-threaded.wasm
  ONNX Runtime Web $ORT, Copyright (c) Microsoft Corporation, MIT.
  Licence: onnxruntime-LICENSE.txt, onnxruntime-ThirdPartyNotices.txt
  Source: https://github.com/microsoft/onnxruntime/tree/v$ORT

espeak-ng.js, espeak-ng.data, dict/*
  eSpeak NG, GPL-3.0, from the npm package
  @echogarden/espeak-ng-emscripten $ESPEAK. Licence: espeak-COPYING.txt
  Changed by Escriba: the voices and the dictionaries of other languages were
  taken out of espeak-ng.data, the dictionaries kept became files of their own
  in dict/, and the list of files in espeak-ng.js was changed to match.
  Source: https://github.com/echogarden-project/espeak-ng (branch "fork")
  Package: https://github.com/echogarden-project/espeak-ng-emscripten
  Original: https://github.com/espeak-ng/espeak-ng
TXT

# eSpeak brings 24 MB of all its languages in one file. Kept: what every
# language needs; a dictionary is fetched when its language is first spoken.
node - "$tmp/espeak" "$OUT" $DICTS <<'JS'
const fs = require('fs'), [, , from, out, ...dicts] = process.argv;
const js = fs.readFileSync(`${from}/espeak-ng.js`, 'utf8'), data = fs.readFileSync(`${from}/espeak-ng.data`);
const m = /loadPackage\(\{files:(\[.*?\]),remote_package_size:\d+\}\)/s.exec(js);
if (!m) throw new Error('espeak-ng.js: file list not found');
const root = '/usr/share/espeak-ng-data/', base = [], bytes = [];
let at = 0;
for (const [, filename, start, end] of m[1].matchAll(/filename:"([^"]+)",start:(\d+),end:(\d+)/g)) {
  const name = filename.slice(root.length), piece = data.subarray(+start, +end);
  const dict = /^(\w+)_dict$/.exec(name);
  if (dict) {
    if (dicts.includes(dict[1])) fs.writeFileSync(`${out}/dict/${dict[1]}`, piece);
    continue;
  }
  if (name.startsWith('voices/')) continue;
  base.push({ filename, start: at, end: (at += piece.length) });
  bytes.push(piece);
}
for (const d of dicts) if (!fs.existsSync(`${out}/dict/${d}`)) throw new Error(`no dictionary: ${d}`);
fs.writeFileSync(`${out}/espeak-ng.data`, Buffer.concat(bytes));
fs.writeFileSync(`${out}/espeak-ng.js`, js.replace(m[0], () => `loadPackage(${JSON.stringify({ files: base, remote_package_size: at })})`));
fs.writeFileSync(`${out}/voice.json`, JSON.stringify({ dicts }));
JS
echo "voice runtime: $(du -sh "$OUT" | cut -f1) in $OUT"
