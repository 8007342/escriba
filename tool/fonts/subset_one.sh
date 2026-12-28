#!/bin/bash
# Subsets single fonts again, after content was added.
#   tool/fonts/subset_one.sh <dir with the downloaded fonts> NotoSans Mandali ...
# Names as in subset.sh; variable fonts are <Name>-VF.ttf there. fonttools comes
# through uv. Refuses a font that lost a character the bundled one has.
set -euo pipefail
SRC="$1"; shift
OUT=assets/fonts/script
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
ft() { uv tool run --from fonttools "$@"; }
lua tool/fonts/glyphs.lua > "$TMP/unicodes.txt"
for f in "$@"; do
  in="$SRC/$f-Regular.ttf"
  if [ -f "$SRC/$f-VF.ttf" ]; then
    in="$TMP/$f.ttf"
    ft fonttools varLib.instancer "$SRC/$f-VF.ttf" wght=400 wdth=100 -q -o "$in"
  fi
  feat=(--layout-features='*')
  case "$f" in LXGW*|KleeOne|GowunDodum) feat=();; esac
  ft pyftsubset "$in" --unicodes-file="$TMP/unicodes.txt" "${feat[@]}" --no-hinting --desubroutinize \
    --name-IDs='*' --output-file="$TMP/$f-out.ttf"
  if [ -f "$OUT/$f-Regular.ttf" ]; then
    uv run -q --no-project --with fonttools python -I - "$OUT/$f-Regular.ttf" "$TMP/$f-out.ttf" <<'PY'
import sys
from fontTools.ttLib import TTFont
old, new = (set(TTFont(p).getBestCmap()) for p in sys.argv[1:])
if old - new:
    sys.exit('lost: ' + ' '.join(hex(c) for c in sorted(old - new)))
print(len(old), '->', len(new), 'characters')
PY
  fi
  cp "$TMP/$f-out.ttf" "$OUT/$f-Regular.ttf"
  [ -f "$SRC/OFL-$f.txt" ] && cp "$SRC/OFL-$f.txt" "$OUT/OFL-$f.txt"
  ls -l "$OUT/$f-Regular.ttf"
done
