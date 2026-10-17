#!/usr/bin/env bash
# Installs Tilawa for the current user (no root):
#   ./install.sh            install or update
#   ./install.sh --remove   uninstall
# Files go to ~/.local/share/tilawa/app, the launcher to
# ~/.local/share/applications. Runtime needs (Debian/Ubuntu names):
#   sudo apt install libmpv2 libayatana-appindicator3-1 libkeybinder-3.0-0
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
dest="$data/tilawa/app"
desktop="$data/applications/tilawa.desktop"

if [ "${1:-}" = "--remove" ]; then
  rm -rf "$dest" "$desktop" "$HOME/.config/autostart/Tilawa.desktop"
  echo "Tilawa removed. Your settings and timings stay in $data/tilawa."
  exit 0
fi

mkdir -p "$dest" "$data/applications"
cp -R "$here/." "$dest/"
sed "s|@APP@|$dest|g" "$here/tilawa.desktop" > "$desktop"
chmod +x "$dest/tilawa"
command -v update-desktop-database >/dev/null && \
  update-desktop-database "$data/applications" || true
echo "Tilawa installed: find it in your applications menu."
