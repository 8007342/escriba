#!/usr/bin/env bash
# Runs causes_test.dart for all scripts side by side: causes.sh <folder> <first seed> <seeds> [groups]
set -u
cd "$(dirname "$0")/../.."
out=$1 seed=$2 seeds=$3; shift 3
groups=("$@"); [ ${#groups[@]} -gt 0 ] || groups=(arab hebr,grek cyrl deva,hang jpan,hans latn-es,latn-fr)
mkdir -p "$out"
for g in "${groups[@]}"; do
  flutter test --no-pub tool/feedback/causes_test.dart --dart-define=SCRIPTS="$g" --dart-define=SEED="$seed" \
    --dart-define=SEEDS="$seeds" --dart-define=OUT="$out/$g.tsv" > "$out/$g.log" 2>&1 &
  sleep 8 # the compiler's turn
done
wait
tail -qn1 "$out"/*.log
