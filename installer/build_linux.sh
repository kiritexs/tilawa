#!/usr/bin/env bash
# Builds Tilawa for Linux and packs it as a tarball with an installer
# script.
#   bash installer/build_linux.sh
# Build needs (Debian/Ubuntu names):
#   sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev \
#     libmpv-dev libayatana-appindicator3-dev libkeybinder-3.0-dev
# Output: installer/Output/tilawa-<version>-linux-x64.tar.gz
set -euo pipefail
cd "$(dirname "$0")/.."

flutter build linux --release

version="$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')"
name="tilawa-$version-linux-x64"
stage="$(mktemp -d)/$name"
mkdir -p "$stage"
cp -R build/linux/x64/release/bundle/. "$stage/"
cp assets/icon.png "$stage/tilawa.png"
cp installer/linux/tilawa.desktop "$stage/"
cp installer/linux/install.sh "$stage/"
cp LICENSE THIRD_PARTY_NOTICES.md "$stage/"
chmod +x "$stage/install.sh" "$stage/tilawa"

mkdir -p installer/Output
out="installer/Output/$name.tar.gz"
tar -C "$(dirname "$stage")" -czf "$out" "$name"
rm -rf "$(dirname "$stage")"
echo "$out"
