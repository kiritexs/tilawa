#!/usr/bin/env bash
# Installs Tilawa for the current user (no root):
#   ./install.sh            install or update (also while Tilawa runs)
#   ./install.sh --remove   uninstall
# Files go to $XDG_DATA_HOME/tilawa/app (~/.local/share/...), the launcher
# to $XDG_DATA_HOME/applications. Runtime libraries:
#   Arch / CachyOS:  sudo pacman -S mpv libayatana-appindicator libkeybinder3
#   Debian / Ubuntu: sudo apt install libmpv2 libayatana-appindicator3-1 libkeybinder-3.0-0
#   Fedora:          sudo dnf install mpv-libs libayatana-appindicator-gtk3 keybinder3
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
data="${XDG_DATA_HOME:-}"
[ -n "$data" ] || data="$HOME/.local/share"
config="${XDG_CONFIG_HOME:-}"
[ -n "$config" ] || config="$HOME/.config"
dest="$data/tilawa/app"
# Named after the app id (linux/CMakeLists.txt), which is what KDE and
# the desktop portals look a running window up by.
desktop="$data/applications/com.kiritex.tilawa.desktop"
old_desktop="$data/applications/tilawa.desktop"

refresh_menu() {
  if command -v update-desktop-database >/dev/null; then
    update-desktop-database "$data/applications" || true
  fi
}

if [ "${1:-}" = "--remove" ]; then
  rm -rf "$dest" "$desktop" "$old_desktop" "$config/autostart/Tilawa.desktop"
  refresh_menu
  echo "Tilawa removed. Settings and timings stay in $data/tilawa"
  echo "(older runs may also have used $data/com.kiritex.tilawa)."
  exit 0
fi

if [ "$here" = "$dest" ]; then
  echo "Run install.sh from the extracted download, not the installed copy." >&2
  exit 1
fi

# Copy beside the old install, then swap. A running Tilawa keeps using the
# old files (removing them doesn't touch what it has open), where copying
# over them in place would crash it and could leave a half-updated mix.
mkdir -p "$data/tilawa" "$data/applications"
staged="$dest.new"
rm -rf "$staged"
cp -R "$here/." "$staged/"
chmod +x "$staged/tilawa"
rm -rf "$dest"
mv "$staged" "$dest"

# Desktop entries quote Exec arguments with "..." and escape \ " ` $ in
# them; the sed replacement escapes \ & and its | delimiter.
exec_path="$(printf '%s' "$dest/tilawa" | sed 's/[\\"`$]/\\&/g')"
sed_escape() { printf '%s' "$1" | sed 's/[\\&|]/\\&/g'; }
sed -e "s|@EXEC@|\"$(sed_escape "$exec_path")\"|g" \
    -e "s|@APP@|$(sed_escape "$dest")|g" \
    "$here/tilawa.desktop" > "$desktop"
rm -f "$old_desktop"
refresh_menu

# The libraries Tilawa loads from the system. The cache is read once into a
# variable: piped into `grep -q`, ldconfig is cut off at the first match
# (SIGPIPE), which pipefail counts as a failure, so every library was
# reported missing.
missing=""
if command -v ldconfig >/dev/null; then
  cache="$(ldconfig -p 2>/dev/null || true)"
  for lib in libmpv.so.2 libayatana-appindicator3.so.1 libkeybinder-3.0.so.0; do
    grep -qF "$lib" <<<"$cache" || missing="$missing $lib"
  done
fi
if [ -n "$missing" ]; then
  echo "Warning: missing libraries:$missing (see the top of this script)." >&2
fi
echo "Tilawa installed: find it in your applications menu."
