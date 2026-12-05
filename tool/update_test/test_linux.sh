#!/usr/bin/env bash
# Tests Tilawa's self-update on this Linux PC, end to end, against a local
# stand-in for GitHub (nothing is published). From the tilawa repo, on
# branch trial-app-self-update:
#   bash tool/update_test/test_linux.sh
#   bash tool/update_test/test_linux.sh --restore   (after a run that
#     didn't finish: puts your real Tilawa back from its backup)
# It backs up your installed Tilawa and its settings first, and puts them
# back at the end, even if stopped with Ctrl+C. It asks a few yes/no
# questions only where a script can't see (the tray). The report it writes
# in ~/tilawa-update-test is what to send back.
set -uo pipefail
source "$(dirname "$0")/common.sh"

APP_PROC=tilawa
TARGET=linux-x64
case "$(uname -m)" in aarch64 | arm64) ARCH=arm64; TARGET=linux-arm64 ;; *) ARCH=x64 ;; esac
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
APP_DIR="$DATA/tilawa/app"
# Tilawa's support folder (settings, the updates folder, the test log).
SUPPORT="$DATA/com.kiritex.tilawa"
BACKUP="$WORK/backup"

release_file() { echo "$REPO/installer/Output/tilawa-$1-linux-$ARCH.tar.gz"; }

log_file() { [ -f "$SUPPORT/update-test-log.txt" ] && echo "$SUPPORT/update-test-log.txt"; true; }

updates_dir() { [ -d "$SUPPORT/updates" ] && echo "$SUPPORT/updates"; true; }

# Flutter's version.json beside the app (what package_info_plus reads).
installed_version() {
  grep -o '"version": *"[^"]*"' "$APP_DIR/data/flutter_assets/version.json" 2>/dev/null |
    sed 's/.*"\([^"]*\)"$/\1/'
}

old_copy_left() { ls -A "$DATA/tilawa" 2>/dev/null | grep -Eq '^\.app\.(old|new)'; }

launch_app() {
  [ "${1:-}" = "--update-test-now" ] && request_update
  setsid "$APP_DIR/tilawa" "$@" >/dev/null 2>&1 </dev/null &
  disown 2>/dev/null || true
}

install_old() {
  stop_app
  # What an earlier case's update may have left beside the app.
  rm -rf "$DATA/tilawa/.app.old" "$DATA/tilawa/.app.new" "$DATA/tilawa/.app.new.unpack" "$DATA/tilawa/.app.swap-lock"
  rm -rf "$WORK/unpacked"
  mkdir -p "$WORK/unpacked"
  tar -xzf "$(release_file 1.1.0)" -C "$WORK/unpacked"
  bash "$WORK/unpacked/tilawa-1.1.0-linux-$ARCH/install.sh" >/dev/null ||
    die "installing 1.1.0 failed."
  [ "$(installed_version)" = "1.1.0" ] || die "1.1.0 didn't install (found $(installed_version))."
}

backup_real() {
  say "Backing up your installed Tilawa and its settings"
  if app_running; then
    pause_for "Tilawa is running: quit it from its tray icon."
    wait_gone 15 || die "Tilawa is still running."
  fi
  guard_backup
  rm -rf "$BACKUP"
  mkdir -p "$BACKUP"
  rm -f "$WORK/.restored"
  for d in tilawa com.kiritex.tilawa; do
    if [ -e "$DATA/$d" ]; then cp -a "$DATA/$d" "$BACKUP/$d" || die "backing up $DATA/$d failed."; else touch "$BACKUP/no-$d"; fi
  done
  if [ -e "$CONFIG/autostart/Tilawa.desktop" ]; then cp -a "$CONFIG/autostart/Tilawa.desktop" "$BACKUP/"; else touch "$BACKUP/no-autostart"; fi
  if [ -e "$DATA/applications/com.kiritex.tilawa.desktop" ]; then cp -a "$DATA/applications/com.kiritex.tilawa.desktop" "$BACKUP/"; else touch "$BACKUP/no-menu-entry"; fi
  BACKED_UP=1
  note "backed up: $(ls "$BACKUP" | tr '\n' ' ')"
}

restore_real() {
  kill_app
  wait_gone 15 || kill_app_hard
  wait_gone 60 || true
  for d in tilawa com.kiritex.tilawa; do
    rm -rf "${DATA:?}/$d"
    [ -e "$BACKUP/$d" ] && cp -a "$BACKUP/$d" "$DATA/$d"
  done
  rm -f "$CONFIG/autostart/Tilawa.desktop" "$DATA/applications/com.kiritex.tilawa.desktop"
  [ -e "$BACKUP/Tilawa.desktop" ] && mkdir -p "$CONFIG/autostart" && cp -a "$BACKUP/Tilawa.desktop" "$CONFIG/autostart/"
  [ -e "$BACKUP/com.kiritex.tilawa.desktop" ] && cp -a "$BACKUP/com.kiritex.tilawa.desktop" "$DATA/applications/"
  command -v update-desktop-database >/dev/null && update-desktop-database "$DATA/applications" 2>/dev/null
  true
}

build_versions() {
  say "Building the test versions (several minutes)"
  if command -v pkg-config >/dev/null; then
    for lib in gtk+-3.0 mpv ayatana-appindicator3-0.1 keybinder-3.0; do
      pkg-config --exists "$lib" || die "missing $lib: sudo pacman -S gtk3 mpv libayatana-appindicator libkeybinder3 clang cmake ninja pkgconf"
    done
  fi
  # 1.1.0 last, so the build folder holds 1.1.0 for the "build folder" case.
  for v in 1.1.1:3 1.1.0:2; do
    bash "$REPO/installer/build_linux.sh" "--build-name=${v%%:*}" "--build-number=${v##*:}" "${DEFINES[@]}" \
      >"$WORK/build-${v%%:*}.log" 2>&1 || die "building ${v%%:*} failed (see $WORK/build-${v%%:*}.log)."
    [ -f "$(release_file "${v%%:*}")" ] || die "no tarball for ${v%%:*}."
  done
  note "built 1.1.0 and 1.1.1 ($TARGET)"
  # libgcc_s must come before the Flutter engine (linux/runner/CMakeLists.txt,
  # flutter/flutter#196402), or LuaJIT in libmpv crashes Tilawa.
  if command -v readelf >/dev/null; then
    local needed
    needed="$(readelf -d "$REPO/build/linux/$ARCH/release/bundle/tilawa" 2>/dev/null |
      sed -n 's/.*Shared library: \[\(.*\)\]/\1/p')"
    note "  linked libraries, in order: $(echo "$needed" | tr '\n' ' ')"
    if echo "$needed" | awk '/^libgcc_s/ { g = NR } /^libflutter_linux_gtk/ { f = NR } END { exit !(g && f && g < f) }'; then
      pass "libgcc_s is linked before the Flutter engine"
    else
      fail "libgcc_s isn't linked before the Flutter engine"
    fi
  else
    note "  (readelf isn't installed: the link order wasn't checked)"
  fi
}

# Crash dumps of Tilawa since the run started (systemd-coredump), with the
# newest one's details: they explain an old Tilawa that lingers after Quit.
crash_reports() {
  # GitHub's machines: core files in UPDATE_TEST_CORE_DIR, read with gdb.
  local dir="${UPDATE_TEST_CORE_DIR:-}"
  if [ -n "$dir" ]; then
    local cores
    cores="$(find "$dir" -maxdepth 1 -name 'core*tilawa*' 2>/dev/null)"
    local count
    count="$(echo "$cores" | grep -c .)"
    if [ "$count" = 0 ]; then note "crash dumps of Tilawa during the test: none"; else fail "Tilawa crashed $count times during the test"; fi
    local c
    for c in $cores; do
      echo "  --- $c" >>"$REPORT"
      command -v gdb >/dev/null &&
        gdb -batch -ex 'thread apply all bt 12' "$REPO/build/linux/$ARCH/release/bundle/tilawa" "$c" 2>/dev/null |
        sed -n '1,120p' | sed 's/^/  /' >>"$REPORT"
    done
    return
  fi
  if ! command -v coredumpctl >/dev/null; then
    note "crash dumps: coredumpctl isn't installed"
    return
  fi
  local list
  [ -n "$STARTED" ] || return 0
  list="$(coredumpctl list --no-pager --since "$STARTED" 2>/dev/null | grep -i tilawa)"
  if [ -z "$list" ]; then
    note "crash dumps of Tilawa during the test: none"
    return
  fi
  fail "Tilawa crashed $(echo "$list" | wc -l) times during the test"
  echo "$list" | sed 's/^/  /' >>"$REPORT"
  echo "  --- the newest one" >>"$REPORT"
  coredumpctl info --no-pager "$(echo "$list" | tail -1 | awk '{print $5}')" 2>/dev/null |
    sed -n '1,90p' | sed 's/^/  /' >>"$REPORT"
}

linux_cases() {
  say "8. A copy run from the build folder can't update itself"
  fresh_case
  publish 1.1.1
  request_update
  setsid "$REPO/build/linux/$ARCH/release/bundle/tilawa" --update-test-now >/dev/null 2>&1 </dev/null &
  if wait_log "install unsupported" 90; then
    pass "the build folder copy was refused (it opens the release page instead)"
  else
    fail "the build folder copy wasn't refused"
  fi
  echo "  (a browser tab may have opened a GitHub page that doesn't exist: close it)"
  keep_logs "build folder"
  stop_app

  say "9. Start at sign-in after an update"
  person_for "Start at sign-in" || return 0
  fresh_case
  install_old
  publish 1.1.1
  launch_app
  pause_for "In Tilawa 1.1.0: Settings > turn on 'Start at sign-in'."
  if [ -f "$CONFIG/autostart/Tilawa.desktop" ]; then
    pass "turning on Start at sign-in wrote the autostart entry"
  else
    fail "turning on Start at sign-in wrote no $CONFIG/autostart/Tilawa.desktop"
  fi
  stop_app
  launch_app --update-test-now
  time_old_quit
  wait_log "start: 1.1.1 installed" 180 || fail "the update didn't land"
  local exec_line
  exec_line="$(sed -n 's/^Exec=//p' "$CONFIG/autostart/Tilawa.desktop" 2>/dev/null)"
  if [ -n "$exec_line" ] && grep -q "$APP_DIR/tilawa" <<<"$exec_line" && [ -x "$APP_DIR/tilawa" ]; then
    pass "the autostart entry still points at the updated Tilawa"
  else
    fail "the autostart entry doesn't point at $APP_DIR/tilawa: $exec_line"
  fi
  keep_logs "autostart"
}

if [ "${1:-}" = "--restore" ]; then
  restore_only
  exit
fi
trap finish EXIT
# Crash dumps where the system allows them (GitHub's machines).
[ "$UNATTENDED" = 1 ] && ulimit -c unlimited 2>/dev/null
check_prerequisites
backup_real
make_keys
build_versions
start_server
run_common_cases
linux_cases
COMPLETED=1
