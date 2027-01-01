#!/usr/bin/env bash
# Builds Escriba for iPad on a Mac. See docs/ios-build.md.
#
#   tool/ios/build.sh check      compile for a device, unsigned: no account needed
#   tool/ios/build.sh simulator  build, install and start on an iPad simulator
#   tool/ios/build.sh install    sign, install and start on the connected iPad
#   tool/ios/build.sh export     sign and write an .ipa into build/ios/ipa
#
# Settings, all optional:
#   ESCRIBA_TEAM_ID    Apple team; otherwise read from the signing certificate
#   ESCRIBA_BUNDLE_ID  otherwise escriba.tlatoani.net.dev, so that a free team
#                      never claims the real identifier; "store" uses the real one
#   ESCRIBA_DEVICE     device identifier, when several iPads are connected
#   ESCRIBA_SIMULATOR  simulator name, otherwise "iPad (A16)"
#   ESCRIBA_EXPORT     "debugging" (default) or "store" (needs the paid
#                      membership; NOT yet tested)
#
# Nothing about the account is written into the repository.
set -euo pipefail

STORE_ID="escriba.tlatoani.net"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT="$ROOT/build/ios"
LOG="$OUT/build.log"
cd "$ROOT"

say() { printf '[ios] %s\n' "$*"; }
die() { printf '[ios] %s\n' "$*" >&2; exit 1; }

usage() { sed -n '2,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d; s/^# \{0,1\}//'; }

# Runs a long command with its output in the log; shows the reason if it fails.
logged() {
  if ! "$@" >>"$LOG" 2>&1; then
    grep -E 'error:|Error|FAILED' "$LOG" | tail -15 >&2 || true
    die "failed; the whole output is in $LOG"
  fi
}

# The same packages and version labels as the website (scripts/cf-build.sh).
prepare() {
  command -v flutter >/dev/null || die "Flutter is missing: brew install --cask flutter"
  xcodebuild -version >/dev/null 2>&1 || die "Xcode is missing, or not selected: see docs/ios-build.md"
  mkdir -p "$OUT"
  : >"$LOG"
  COMMIT="$(git rev-parse --short HEAD)"
  [ -z "$(git status --porcelain)" ] || COMMIT="$COMMIT with uncommitted changes"
  say "commit $COMMIT, $(flutter --version 2>/dev/null | grep -E '^Flutter ' | cut -d' ' -f1-2), $(xcodebuild -version | head -1)"
  logged flutter pub upgrade
  DEFINES=(--dart-define="BUILD_DATE=$(date -u +%F)" --dart-define="APP_VERSION=$(awk '/^version:/ {print $2}' pubspec.yaml)")
}

team() {
  if [ -n "${ESCRIBA_TEAM_ID:-}" ]; then printf '%s' "$ESCRIBA_TEAM_ID"; return; fi
  local ids
  ids="$(security find-certificate -a -c "Apple Development" -p 2>/dev/null |
    awk '/BEGIN CERT/{c=""} {c=c $0 "\n"} /END CERT/{printf "%s", c | "openssl x509 -noout -subject"; close("openssl x509 -noout -subject")}' |
    sed -nE 's/.*OU ?= ?([A-Z0-9]{10}).*/\1/p' | sort -u)"
  [ -n "$ids" ] || die "no Apple Development certificate: Xcode > Settings > Apple Accounts > your team > Manage Certificates > +"
  [ "$(printf '%s\n' "$ids" | wc -l)" -eq 1 ] || die "several teams have a certificate: set ESCRIBA_TEAM_ID"
  printf '%s' "$ids"
}

bundle_id() {
  case "${ESCRIBA_BUNDLE_ID:-}" in
    "") printf '%s.dev' "$STORE_ID" ;;
    store) printf '%s' "$STORE_ID" ;;
    *) printf '%s' "$ESCRIBA_BUNDLE_ID" ;;
  esac
}

device() {
  if [ -n "${ESCRIBA_DEVICE:-}" ]; then printf '%s' "$ESCRIBA_DEVICE"; return; fi
  local json ids
  json="$(mktemp -t escriba-devices)"
  xcrun devicectl list devices --json-output "$json" >/dev/null 2>&1 || true
  ids="$(python3 -I -c '
import json, sys
for d in json.load(open(sys.argv[1]))["result"]["devices"]:
    h, c = d.get("hardwareProperties", {}), d.get("connectionProperties", {})
    if h.get("deviceType") == "iPad" and h.get("reality") == "physical" and c.get("pairingState") == "paired" and c.get("tunnelState") != "unavailable":
        print(h["udid"])' "$json")"
  rm -f "$json"
  [ -n "$ids" ] || die "no iPad found: connect it by cable, unlock it and tap Trust"
  [ "$(printf '%s\n' "$ids" | wc -l)" -eq 1 ] || die "several iPads found: set ESCRIBA_DEVICE"
  printf '%s' "$ids"
}

# CloudKit ends an app that asks for a container it has no entitlement for,
# and nothing in the app can catch that.
has_icloud() {
  codesign -d --entitlements - --xml "$1" 2>/dev/null | grep -q 'iCloud\.escriba\.tlatoani\.net' \
    || die "no iCloud entitlement in $1: the app would end at its start once sharing is on"
}

signed_xcodebuild() {
  logged xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Release \
    -derivedDataPath "$OUT/derived" -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
    CODE_SIGN_STYLE=Automatic DEVELOPMENT_TEAM="$TEAM" PRODUCT_BUNDLE_IDENTIFIER="$ID" "$@"
}

case "${1:-}" in
  check)
    prepare
    logged flutter build ios --release --no-codesign "${DEFINES[@]}"
    say "ok: it compiles, $(du -sh "$OUT/iphoneos/Runner.app" | cut -f1)"
    ;;
  simulator)
    prepare
    name="${ESCRIBA_SIMULATOR:-iPad (A16)}"
    udid="$(xcrun simctl list devices available | grep -F "    $name (" | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}' | head -1 || true)"
    [ -n "$udid" ] || die "no simulator called $name: xcodebuild -downloadPlatform iOS"
    logged flutter build ios --simulator --debug "${DEFINES[@]}"
    xcrun simctl boot "$udid" 2>/dev/null || true
    logged xcrun simctl bootstatus "$udid" -b
    logged xcrun simctl install "$udid" "$OUT/iphonesimulator/Runner.app"
    logged xcrun simctl launch --terminate-running-process "$udid" "$STORE_ID"
    say "ok: running on $name; to see it: open -a Simulator"
    ;;
  install)
    DEVICE="$(device)"; TEAM="$(team)"; ID="$(bundle_id)"
    prepare
    logged flutter build ios --release --config-only --no-codesign "${DEFINES[@]}"
    signed_xcodebuild -destination "id=$DEVICE" build
    logged xcrun devicectl device install app --device "$DEVICE" "$OUT/derived/Build/Products/Release-iphoneos/Runner.app"
    say "installed $ID"
    if xcrun devicectl device process launch --terminate-existing --device "$DEVICE" "$ID" >>"$LOG" 2>&1; then
      say "ok: running on the iPad"
    else
      die "installed, but it did not open. Unlock the iPad; the first time, also trust the developer: Settings > General > VPN & Device Management"
    fi
    ;;
  export)
    method="debugging"
    if [ "${ESCRIBA_EXPORT:-debugging}" = store ]; then
      method="app-store-connect"
      ESCRIBA_BUNDLE_ID=store
    fi
    TEAM="$(team)"; ID="$(bundle_id)"
    prepare
    logged flutter build ios --release --config-only --no-codesign "${DEFINES[@]}"
    signed_xcodebuild -destination "generic/platform=iOS" -archivePath "$OUT/Escriba.xcarchive" archive
    has_icloud "$OUT/Escriba.xcarchive/Products/Applications/Runner.app"
    plist="$OUT/export.plist"
    rm -f "$plist"
    /usr/libexec/PlistBuddy -c "Add :method string $method" -c "Add :teamID string $TEAM" \
      -c "Add :signingStyle string automatic" -c "Add :destination string export" "$plist" >/dev/null
    logged xcodebuild -exportArchive -archivePath "$OUT/Escriba.xcarchive" -exportOptionsPlist "$plist" \
      -exportPath "$OUT/ipa" -allowProvisioningUpdates
    say "ok: $(ls "$OUT"/ipa/*.ipa) ($method, $ID)"
    ;;
  -h | --help | help) usage ;;
  *) usage >&2; exit 2 ;;
esac
