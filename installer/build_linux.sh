#!/usr/bin/env bash
# Builds Tilawa for Linux and packs it as a tarball with an installer
# script.
#   bash installer/build_linux.sh
# Build needs:
#   Arch / CachyOS:  sudo pacman -S clang cmake ninja pkgconf gtk3 mpv \
#                      libayatana-appindicator libkeybinder3
#   Debian / Ubuntu: sudo apt install clang cmake ninja-build pkg-config \
#                      libgtk-3-dev libmpv-dev libayatana-appindicator3-dev \
#                      libkeybinder-3.0-dev
# Output: installer/Output/tilawa-<version>-linux-<x64|arm64>.tar.gz
set -euo pipefail
cd "$(dirname "$0")/.."

# Extra arguments go to flutter build (a test build's --build-name and
# --dart-define, documents/setup.md, "Testing an update").
flutter build linux --release "$@"

# Flutter's name for this machine's architecture (its build folder).
case "$(uname -m)" in
  aarch64 | arm64) arch=arm64 ;;
  *) arch=x64 ;;
esac
version="$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')"
for arg in "$@"; do
  case "$arg" in --build-name=*) version="${arg#--build-name=}" ;; esac
done
name="tilawa-$version-linux-$arch"
stage="$(mktemp -d)/$name"
mkdir -p "$stage"
cp -R "build/linux/$arch/release/bundle/." "$stage/"
cp installer/linux/tilawa.desktop "$stage/"
cp installer/linux/install.sh "$stage/"
cp LICENSE THIRD_PARTY_NOTICES.md "$stage/"
# Where the notices' links point.
mkdir -p "$stage/assets/fonts"
cp assets/fonts/*.txt "$stage/assets/fonts/"
chmod +x "$stage/install.sh" "$stage/tilawa"

mkdir -p installer/Output
out="installer/Output/$name.tar.gz"
tar -C "$(dirname "$stage")" -czf "$out" "$name"
rm -rf "$(dirname "$stage")"
echo "$out"
