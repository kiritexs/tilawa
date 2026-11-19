#!/bin/bash
# Checks "Keep the screen on while reciting" on macOS.
#
#   bash tool/keep_awake/check_macos.sh
#
# Walks through Tilawa's states and asks macOS (pmset) after each one
# whether Tilawa holds a display-sleep assertion. Prints PASS or FAIL
# for every step; the exit code is the number of failures.
set -u

NAME="Tilawa is reciting"
pass=0
fail=0

if ! command -v pmset >/dev/null 2>&1; then
  echo "pmset not found: run this on macOS."
  exit 2
fi

held() {
  pmset -g assertions | grep -q "$NAME"
}

ask() {
  printf '\n%s\nPress Enter when done. ' "$1"
  read -r _
  sleep 1 # Tilawa's request reaches macOS within a moment
}

expect() { # expect yes|no "what"
  local got=no
  held && got=yes
  if [ "$got" = "$1" ]; then
    echo "PASS: $2"
    pass=$((pass + 1))
  else
    echo "FAIL: $2 (assertion held: $got, expected: $1)"
    fail=$((fail + 1))
  fi
}

echo "Tilawa keep-awake check, macOS $(sw_vers -productVersion 2>/dev/null)"

ask "1. Open Tilawa. In Settings > Display, make sure \"Keep the screen on while reciting\" is on. Play a surah."
expect yes "reciting, window open: the display is kept on"
pmset -g assertions | grep -B2 -A2 "$NAME" || true

ask "2. Pause."
expect no "paused: the display may sleep"

ask "3. Play again, then close the window to the menu bar / tray (it keeps reciting)."
expect no "reciting from the tray only: the display may sleep"

ask "4. Open the window again, then switch on the floating lyrics (still reciting)."
expect yes "reciting, floating lyrics: the display is kept on"

ask "5. Switch the floating lyrics off. In Settings > Display, turn \"Keep the screen on while reciting\" off (still reciting)."
expect no "setting off: the display may sleep"

ask "6. Turn the setting back on (still reciting)."
expect yes "setting on again: the display is kept on"

ask "7. Quit Tilawa from the tray menu."
expect no "quit: nothing left behind"

echo
echo "Passed: $pass  Failed: $fail"
exit "$fail"
