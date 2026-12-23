#!/usr/bin/env bash
# Builds Tilawa for macOS and packs it into a drag-to-Applications .dmg,
# signed and notarized when the credentials below are set.
#   bash installer/build_macos.sh
# Needs a Mac with Xcode and CocoaPods. Rust isn't needed: the media-keys
# package is Windows-only.
# Output: installer/Output/Tilawa-<version>.dmg (arm64 + x86_64)
#
# To ship it (Apple Developer Program, $99/year; see
# documents/setup.md):
#   MACOS_SIGN_IDENTITY  "Developer ID Application: Name (TEAMID)", in the
#                        keychain. Without it the build stays ad-hoc signed,
#                        and on macOS 15+ a downloaded copy only opens via
#                        System Settings > Privacy & Security > Open Anyway.
#   Notarization (needs MACOS_SIGN_IDENTITY), either an App Store Connect
#   API key:
#     NOTARY_KEY_PATH  path to AuthKey_XXXX.p8
#     NOTARY_KEY_ID    its key id
#     NOTARY_ISSUER    the issuer id
#   or a stored notarytool profile:
#     NOTARY_PROFILE   name given to `xcrun notarytool store-credentials`
set -euo pipefail
cd "$(dirname "$0")/.."

identity="${MACOS_SIGN_IDENTITY:-}"

# Extra arguments go to flutter build (a test build's --build-name and
# --dart-define, documents/setup.md, "Testing an update").
flutter build macos --release "$@"

app="build/macos/Build/Products/Release/Tilawa.app"
version="$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')"
for arg in "$@"; do
  case "$arg" in --build-name=*) version="${arg#--build-name=}" ;; esac
done

if [ -n "$identity" ]; then
  # Inside out, never --deep (Apple's advice): loose libraries first, then
  # each framework bundle (deepest first), then the app with its
  # entitlements. Hardened runtime and a secure timestamp: notarization
  # requires both.
  sign() { codesign --force --options runtime --timestamp --sign "$identity" "$@"; }
  find "$app/Contents/Frameworks" -type f -name '*.dylib' -print0 |
    while IFS= read -r -d '' lib; do sign "$lib"; done
  find "$app/Contents/Frameworks" -depth -type d -name '*.framework' -print0 |
    while IFS= read -r -d '' fw; do sign "$fw"; done
  sign --entitlements macos/Runner/Release.entitlements "$app"
  codesign --verify --deep --strict --verbose=2 "$app"
fi

stage="$(mktemp -d)"
ditto "$app" "$stage/Tilawa.app"
ln -s /Applications "$stage/Applications"
# Unsigned, macOS 15+ only opens it through Privacy & Security → Open
# Anyway: say so next to the app (English and Arabic).
if [ -z "$identity" ]; then
  cp "installer/macos/How to open Tilawa.txt" "$stage/"
fi

# The licence and the notices, as in the other systems' packages (the
# player bundles LGPL libmpv and FFmpeg), with the fonts' own licences
# where the notices' links point.
mkdir -p "$stage/Licences/assets/fonts"
cp LICENSE THIRD_PARTY_NOTICES.md "$stage/Licences/"
cp assets/fonts/*.txt "$stage/Licences/assets/fonts/"

mkdir -p installer/Output
out="installer/Output/Tilawa-$version.dmg"
rm -f "$out"
# hdiutil failed with "Resource busy" on GitHub's Mac for the v1.1.0
# build (2026-12-05), and rerunning the job built it: try a few times.
for attempt in 1 2 3 4 5; do
  hdiutil create -volname "Tilawa" -srcfolder "$stage" -ov -format UDZO "$out" && break
  [ "$attempt" = 5 ] && exit 1
  echo "hdiutil failed (attempt $attempt), trying again in 10 s" >&2
  sleep 10
done
rm -rf "$stage"

if [ -n "$identity" ]; then
  codesign --force --timestamp --sign "$identity" "$out"
  if [ -n "${NOTARY_KEY_PATH:-}" ]; then
    auth=(--key "$NOTARY_KEY_PATH" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")
  elif [ -n "${NOTARY_PROFILE:-}" ]; then
    auth=(--keychain-profile "$NOTARY_PROFILE")
  else
    auth=()
  fi
  if [ ${#auth[@]} -gt 0 ]; then
    # On a rejection: xcrun notarytool log <submission id> "${auth[@]}"
    xcrun notarytool submit "$out" "${auth[@]}" --wait
    xcrun stapler staple "$out"
    spctl --assess --type open --context context:primary-signature -v "$out"
  else
    echo "Signed but not notarized: set NOTARY_KEY_PATH/… or NOTARY_PROFILE." >&2
  fi
fi
echo "$out"
