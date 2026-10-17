#!/usr/bin/env bash
# Builds Tilawa for macOS and packs it into a drag-to-Applications .dmg.
#   bash installer/build_macos.sh
# Needs a Mac with Xcode and CocoaPods (sudo gem install cocoapods). Rust
# isn't needed: the media-keys package is Windows-only and isn't built here.
# Output: installer/Output/Tilawa-<version>.dmg
#
# The result is unsigned: other Macs will warn on first open (right-click →
# Open). To ship it, sign with a Developer ID and notarize:
#   codesign --deep --force --options runtime --sign "Developer ID Application: …" Tilawa.app
#   xcrun notarytool submit Tilawa-<version>.dmg --keychain-profile … --wait
#   xcrun stapler staple Tilawa-<version>.dmg
set -euo pipefail
cd "$(dirname "$0")/.."

flutter build macos --release

app="build/macos/Build/Products/Release/Tilawa.app"
version="$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')"
stage="$(mktemp -d)"
cp -R "$app" "$stage/"
ln -s /Applications "$stage/Applications"

mkdir -p installer/Output
out="installer/Output/Tilawa-$version.dmg"
rm -f "$out"
hdiutil create -volname "Tilawa" -srcfolder "$stage" -ov -format UDZO "$out"
rm -rf "$stage"
echo "$out"
