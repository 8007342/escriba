#!/usr/bin/env bash
# Reads recordings of the pen bench with the grader as it is now and prints a
# table. Without arguments: every recording in recordings/ (ignored by git).
#   tool/bench/replay.sh [file.json ...]
set -euo pipefail
files=()
for f in "$@"; do files+=("$(realpath "$f")"); done
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
if [ ${#files[@]} -eq 0 ]; then
  shopt -s nullglob
  files=("$PWD"/recordings/*.json)
fi
[ ${#files[@]} -gt 0 ] || { echo "no recordings: put them in recordings/ or name them" >&2; exit 1; }
# Inside the project: the flutter command may run in a container of its own.
mkdir -p build
out="$(mktemp -p "$PWD/build")"
trap 'rm -f "$out"' EXIT
flutter test --no-pub --reporter failures-only --dart-define="PEN_OUT=$out" --dart-define="PEN_FILES=$(IFS=:; echo "${files[*]}")" tool/bench/replay_test.dart >&2
cat "$out"
