#!/bin/bash
# Lists what the installed app keeps for use without a network: every asset with
# its checksum. Run after `flutter build web`; scripts/cf-build.sh does.
# The sentences of one language are apart, under "lang": sw.js keeps them only
# for the languages this device has used.
#   tool/pwa/precache.sh [build/web]
set -euo pipefail
cd "${1:-build/web}"
list() { sed -E 's/^([0-9a-f]{16})[0-9a-f]* +(.*)$/"\2":"\1"/' | sed '$!s/$/,/'; }
# Every .json beside these three is a language, named by its tag (ko, zh-Hans).
dir=assets/assets/scribbles
shared=(art.json index.json templates.json)
own() { ls "$dir"/*.json 2>/dev/null | grep -vxF "$(printf "$dir/%s\n" "${shared[@]}")" || true; }
skip=()
for f in $(own); do skip+=(! -path "$f"); done
{
  echo '{'
  find assets icons main.dart.js flutter.js manifest.json favicon.png -type f ! -name NOTICES ! -name '*.symbols' ! -name '*.map' "${skip[@]}" -print0 |
    LC_ALL=C sort -z | xargs -0 md5sum | list
  echo ',"lang":{'
  comma=
  for f in $(own); do
    l="${f##*/}"
    echo "$comma\"${l%.json}\":{$(md5sum "$f" | list)}"
    comma=,
  done
  echo '}'
  echo '}'
} > precache.json
echo "precache.json: $(grep -c ':' precache.json) files"
