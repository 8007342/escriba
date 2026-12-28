#!/bin/bash
# Lists what the installed app keeps for use without a network: every asset with
# its checksum. Run after `flutter build web`; scripts/cf-build.sh does.
#   tool/pwa/precache.sh [build/web]
set -euo pipefail
cd "${1:-build/web}"
{
  echo '{'
  find assets icons main.dart.js flutter.js manifest.json favicon.png -type f ! -name NOTICES ! -name '*.symbols' ! -name '*.map' -print0 |
    LC_ALL=C sort -z | xargs -0 md5sum | sed -E 's/^([0-9a-f]{16})[0-9a-f]* +(.*)$/"\2":"\1"/' | sed '$!s/$/,/'
  echo '}'
} > precache.json
echo "precache.json: $(grep -c ':' precache.json) files"
