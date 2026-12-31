#!/usr/bin/env bash
# Build Escriba's Flutter web release for Cloudflare Workers Builds.
#
# Nothing is pinned: the build takes the current stable Flutter and the
# latest packages. Cloudflare's build image has no Flutter SDK, so this
# script downloads the stable release into a cache directory (reused while it
# is still the current one), then runs `flutter build web --release` into
# build/web. Works locally too: an up-to-date `flutter` on PATH is used as is.
# FLUTTER_VERSION=x.y.z builds with that release instead (to look into a
# regression).
set -euo pipefail

FLUTTER_CHANNEL="stable"
RELEASES="https://storage.googleapis.com/flutter_infra_release/releases"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE_DIR="${FLUTTER_CACHE_DIR:-$ROOT/.cache/flutter-sdk}"

log() { printf '[cf-build] %s\n' "$*"; }

# "<version> <sha256>" of the current stable release (or of $1).
release() {
  curl -fsSL --retry 3 --retry-delay 5 "$RELEASES/releases_linux.json" | node -e '
    let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => {
      const j = JSON.parse(s), want = process.argv[1];
      const r = j.releases.find((r) => r.channel === "stable" && (want ? r.version === want : r.hash === j.current_release.stable));
      if (!r) { console.error("no such stable Flutter release: " + want); process.exit(1); }
      console.log(r.version + " " + r.sha256);
    });' "${1:-}"
}

read -r VERSION SHA256 <<<"$(release "${FLUTTER_VERSION:-}")"
[ -n "$VERSION" ] && [ -n "$SHA256" ] || { log "could not find the Flutter release" >&2; exit 1; }
SDK_DIR="$CACHE_DIR/flutter-$VERSION"

if command -v flutter >/dev/null 2>&1 && flutter --version 2>/dev/null | grep -q "^Flutter $VERSION "; then
  log "Using Flutter $VERSION from PATH: $(command -v flutter)"
else
  if [ ! -x "$SDK_DIR/bin/flutter" ]; then
    archive="flutter_linux_${VERSION}-${FLUTTER_CHANNEL}.tar.xz"
    url="$RELEASES/$FLUTTER_CHANNEL/linux/$archive"
    log "Downloading Flutter $VERSION ($url)"
    mkdir -p "$CACHE_DIR"
    tmp="$(mktemp -d "$CACHE_DIR/dl.XXXXXX")"
    trap 'rm -rf "$tmp"' EXIT
    curl -fSL --retry 3 --retry-delay 5 -o "$tmp/$archive" "$url"
    echo "$SHA256  $tmp/$archive" | sha256sum -c - >/dev/null
    tar -xJf "$tmp/$archive" -C "$tmp"
    mv "$tmp/flutter" "$SDK_DIR"
    rm -rf "$tmp"
    trap - EXIT
  else
    log "Using cached Flutter SDK at $SDK_DIR"
  fi
  export PATH="$SDK_DIR/bin:$PATH"
  # The SDK tarball is a git checkout owned by another uid in some CI images.
  git config --global --add safe.directory "$SDK_DIR" >/dev/null 2>&1 || true
fi

export FLUTTER_SUPPRESS_ANALYTICS=true
export CI=true
flutter config --no-analytics >/dev/null 2>&1 || true
flutter --version

cd "$ROOT"
flutter pub upgrade
flutter build web --release \
  --dart-define="BUILD_DATE=$(date -u +%F)" \
  --dart-define="APP_VERSION=$(awk '/^version:/ {print $2}' pubspec.yaml)"

if [ ! -f build/web/index.html ]; then
  log "build/web/index.html is missing: build failed" >&2
  exit 1
fi
# What the downloaded voices need (web/workers/tts_worker.js).
tool/tts/runtime.sh build/web
# What the installed app keeps for use without a network (web/sw.js).
tool/pwa/precache.sh build/web
if grep -qE 'serviceWorkerVersion: *"[0-9]' build/web/flutter_bootstrap.js; then
  log "flutter_bootstrap.js registers Flutter's own worker: it would remove sw.js" >&2
  exit 1
fi
log "Built $(du -sh build/web | cut -f1) into build/web"
