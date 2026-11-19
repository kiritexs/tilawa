#!/bin/bash
# Checks "Keep the screen on while reciting" on Linux.
#
#   bash tool/keep_awake/check_linux.sh
#
# Tilawa asks the desktop through org.freedesktop.ScreenSaver (Inhibit /
# UnInhibit on the session bus). This checks that the desktop offers that
# service, then walks through Tilawa's states and reads the desktop's list
# of inhibitors after each one: KDE's power management, GNOME's session
# manager, and systemd-logind, whichever exist. Prints PASS or FAIL for
# every step; the exit code is the number of failures.
set -u

pass=0
fail=0

if ! command -v dbus-send >/dev/null 2>&1; then
  echo "dbus-send not found (package: dbus / dbus-tools). Install it and run again."
  exit 2
fi

bus() { # bus <destination> <path> <interface.method> [args...]
  dbus-send --session --print-reply --dest="$1" "$2" "$3" "${@:4}" 2>/dev/null
}

echo "Tilawa keep-awake check, desktop: ${XDG_CURRENT_DESKTOP:-unknown}, session: ${XDG_SESSION_TYPE:-unknown}"

# 1. The service Tilawa calls.
if bus org.freedesktop.DBus /org/freedesktop/DBus \
  org.freedesktop.DBus.NameHasOwner string:org.freedesktop.ScreenSaver |
  grep -q "boolean true"; then
  echo "PASS: this desktop offers org.freedesktop.ScreenSaver"
  pass=$((pass + 1))
else
  echo "FAIL: this desktop doesn't offer org.freedesktop.ScreenSaver."
  echo "      Tilawa's request has nowhere to go here: the screen will sleep as"
  echo "      usual while reciting. Note the desktop above and report it."
  exit 1
fi

# Every inhibitor list this desktop lets us read, as text.
SOURCES=""
inhibitors() {
  local out="" s
  # KDE Plasma (PowerDevil).
  s=$(bus org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/PolicyAgent \
    org.kde.Solid.PowerManagement.PolicyAgent.ListInhibitions)
  if [ -n "$s" ]; then out="$out$s"$'\n'; SOURCES="KDE"; fi
  # GNOME session manager: each inhibitor's app id and reason.
  s=$(bus org.gnome.SessionManager /org/gnome/SessionManager \
    org.gnome.SessionManager.GetInhibitors)
  if [ -n "$s" ]; then
    SOURCES="${SOURCES:+$SOURCES, }GNOME"
    for p in $(echo "$s" | sed -n 's/.*object path "\(.*\)".*/\1/p'); do
      out="$out$(bus org.gnome.SessionManager "$p" org.gnome.SessionManager.Inhibitor.GetAppId)"$'\n'
      out="$out$(bus org.gnome.SessionManager "$p" org.gnome.SessionManager.Inhibitor.GetReason)"$'\n'
    done
  fi
  # systemd-logind.
  if command -v systemd-inhibit >/dev/null 2>&1; then
    s=$(systemd-inhibit --list --no-pager 2>/dev/null)
    if [ -n "$s" ]; then out="$out$s"$'\n'; SOURCES="${SOURCES:+$SOURCES, }logind"; fi
  fi
  printf '%s' "$out"
}

held() {
  inhibitors | grep -qi "tilawa\|reciting"
}

inhibitors >/dev/null
if [ -z "$SOURCES" ]; then
  echo
  echo "Can't read this desktop's inhibitor list, so this can't check by itself."
  echo "Check by hand instead:"
  echo "  1. Set the screen to blank after 1 minute (power / screen settings)."
  echo "  2. Play a surah with Tilawa's window open; don't touch anything for"
  echo "     2 minutes. The screen should stay on."
  echo "  3. Pause and wait again. The screen should blank after a minute."
  exit 0
fi
echo "Reading inhibitors from: $SOURCES"

ask() {
  printf '\n%s\nPress Enter when done. ' "$1"
  read -r _
  sleep 1
}

expect() { # expect yes|no "what"
  local got=no
  held && got=yes
  if [ "$got" = "$1" ]; then
    echo "PASS: $2"
    pass=$((pass + 1))
  else
    echo "FAIL: $2 (Tilawa listed: $got, expected: $1)"
    fail=$((fail + 1))
  fi
}

ask "1. Open Tilawa. In Settings > Display, make sure \"Keep the screen on while reciting\" is on. Play a surah."
expect yes "reciting, window open: the screen is kept on"
inhibitors | grep -i -B1 -A1 "tilawa\|reciting" || true

ask "2. Pause."
expect no "paused: the screen may sleep"

ask "3. Play again, then close the window to the tray (it keeps reciting)."
expect no "reciting from the tray only: the screen may sleep"

ask "4. Open the window again, then switch on the floating lyrics (still reciting)."
expect yes "reciting, floating lyrics: the screen is kept on"

ask "5. Switch the floating lyrics off. In Settings > Display, turn \"Keep the screen on while reciting\" off (still reciting)."
expect no "setting off: the screen may sleep"

ask "6. Turn the setting back on (still reciting)."
expect yes "setting on again: the screen is kept on"

ask "7. Quit Tilawa from the tray menu."
expect no "quit: nothing left behind"

echo
echo "Passed: $pass  Failed: $fail"
if [ "$fail" -gt 0 ] && [ "$pass" -le 1 ]; then
  echo "If every step failed although the screen really stays on, this desktop"
  echo "may keep the inhibitor in a list not read here: use the check by hand"
  echo "(blank after 1 minute, recite, wait 2 minutes)."
fi
exit "$fail"
