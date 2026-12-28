#!/bin/bash
# Subsets the OFL script fonts to the app's code points.
#   tool/fonts/subset.sh <dir with the downloaded fonts>
# Needs lua (lfs) and fonttools (pyftsubset; fonttools varLib.instancer).
# Sources and versions: assets/fonts/script/SOURCES.txt.
set -euo pipefail
SRC="$1"
OUT=assets/fonts/script
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
lua tool/fonts/glyphs.lua > "$TMP/unicodes.txt"
mkdir -p "$OUT"

sub() { # in out [layout features]  (all features for complex scripts;
          # fonttools' default set for CJK, whose alternates would pull in
          # thousands of extra glyphs)
  local feat=(--layout-features='*')
  [ "${3:-all}" = default ] && feat=()
  pyftsubset "$1" --unicodes-file="$TMP/unicodes.txt" "${feat[@]}" --no-hinting \
    --desubroutinize --name-IDs='*' --output-file="$2"
}
inst() { # variable font -> static Regular, default width
  fonttools varLib.instancer "$1" wght=400 wdth=100 -q -o "$2"
}

inst "$SRC/NotoSans-VF.ttf" "$TMP/NotoSans.ttf"
inst "$SRC/NotoSansHebrew-VF.ttf" "$TMP/NotoSansHebrew.ttf"
inst "$SRC/NotoSansDevanagari-VF.ttf" "$TMP/NotoSansDevanagari.ttf"
sub "$TMP/NotoSans.ttf" "$OUT/NotoSans-Regular.ttf"
sub "$TMP/NotoSansHebrew.ttf" "$OUT/NotoSansHebrew-Regular.ttf"
sub "$TMP/NotoSansDevanagari.ttf" "$OUT/NotoSansDevanagari-Regular.ttf"
sub "$SRC/Amiri-Regular.ttf" "$OUT/Amiri-Regular.ttf"
sub "$SRC/LXGWWenKai-Regular.ttf" "$OUT/LXGWWenKai-Regular.ttf" default
sub "$SRC/LXGWWenKaiTC-Regular.ttf" "$OUT/LXGWWenKaiTC-Regular.ttf" default
sub "$SRC/KleeOne-Regular.ttf" "$OUT/KleeOne-Regular.ttf" default
sub "$SRC/GowunDodum-Regular.ttf" "$OUT/GowunDodum-Regular.ttf" default
inst "$SRC/NotoSansTelugu-VF.ttf" "$TMP/NotoSansTelugu.ttf"
sub "$TMP/NotoSansTelugu.ttf" "$OUT/NotoSansTelugu-Regular.ttf"
for f in NotoSans NotoSansHebrew NotoSansDevanagari Amiri LXGWWenKai LXGWWenKaiTC KleeOne GowunDodum NotoSansTelugu; do
  cp "$SRC/OFL-$f.txt" "$OUT/OFL-$f.txt"
done
ls -l "$OUT"
