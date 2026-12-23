#!/usr/bin/env bash
# Tests Tilawa's self-update on this Mac, end to end, against a local
# stand-in for GitHub (nothing is published). From the tilawa repo, on
# branch main (1.1.0 on):
#   bash tool/update_test/test_macos.sh
#   bash tool/update_test/test_macos.sh --restore   (after a run that
#     didn't finish: puts your real Tilawa back from its backup)
# It backs up your installed Tilawa and its settings first, and puts them
# back at the end, even if stopped with Ctrl+C. It asks a few yes/no
# questions only where a script can't see (the menu bar, macOS prompts).
# The report it writes in ~/tilawa-update-test is what to send back.
set -uo pipefail
source "$(dirname "$0")/common.sh"

APP_PROC=Tilawa
TARGET=macos-universal
APP=/Applications/Tilawa.app
SUPPORT="$HOME/Library/Application Support/com.kiritex.tilawa"
PREFS="$HOME/Library/Preferences/com.kiritex.tilawa.plist"
AGENT="$HOME/Library/LaunchAgents/com.kiritex.tilawa.plist"
BACKUP="$WORK/backup"
TRANSLOCATE_DIR="$HOME/Downloads/tilawa-update-test"

release_file() { echo "$REPO/installer/Output/Tilawa-$1.dmg"; }

log_file() { [ -f "$SUPPORT/update-test-log.txt" ] && echo "$SUPPORT/update-test-log.txt"; true; }

updates_dir() { [ -d "$SUPPORT/updates" ] && echo "$SUPPORT/updates"; true; }

installed_version() {
  /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist" 2>/dev/null
}

old_copy_left() { ls -A /Applications 2>/dev/null | grep -Eq '^\.Tilawa\.app\.(old|new)'; }

launch_app() {
  [ "${1:-}" = "--update-test-now" ] && request_update
  if [ $# -gt 0 ]; then open "$APP" --args "$@"; else open "$APP"; fi
}

# Mounts a dmg read-only and prints where.
attach_dmg() {
  hdiutil attach -nobrowse -readonly "$1" | awk -F'\t' '/\/Volumes\// {print $NF}' | tail -1
}

install_old() {
  stop_app
  # What an earlier case's update may have left beside the app.
  rm -rf /Applications/.Tilawa.app.old /Applications/.Tilawa.app.new /Applications/.Tilawa.app.swap-lock
  local vol
  vol="$(attach_dmg "$(release_file 1.1.0)")"
  [ -d "$vol/Tilawa.app" ] || die "Tilawa.app isn't in the 1.1.0 dmg."
  rm -rf "$APP"
  ditto "$vol/Tilawa.app" "$APP" || die "copying 1.1.0 to Applications failed."
  hdiutil detach "$vol" -quiet || true
  [ "$(installed_version)" = "1.1.0" ] || die "1.1.0 didn't install (found $(installed_version))."
}

backup_real() {
  say "Backing up your installed Tilawa and its settings"
  [ -w /Applications ] || die "this user can't write to /Applications."
  if app_running; then
    pause_for "Tilawa is running: quit it from its menu bar icon."
    wait_gone 15 || die "Tilawa is still running."
  fi
  guard_backup
  rm -rf "$BACKUP"
  mkdir -p "$BACKUP"
  rm -f "$WORK/.restored"
  if [ -d "$APP" ]; then ditto "$APP" "$BACKUP/Tilawa.app" || die "backing up the app failed."; else touch "$BACKUP/no-app"; fi
  if [ -d "$SUPPORT" ]; then cp -a "$SUPPORT" "$BACKUP/support" || die "backing up the support folder failed."; else touch "$BACKUP/no-support"; fi
  # Through defaults, not the file: macOS caches preferences (cfprefsd).
  if defaults read com.kiritex.tilawa >/dev/null 2>&1; then
    defaults export com.kiritex.tilawa "$BACKUP/prefs.plist" || die "backing up the preferences failed."
  else
    touch "$BACKUP/no-prefs"
  fi
  if [ -f "$AGENT" ]; then cp -a "$AGENT" "$BACKUP/agent.plist"; else touch "$BACKUP/no-agent"; fi
  list_backup
  BACKED_UP=1
  note "backed up: $(ls "$BACKUP" | tr '\n' ' ')"
}

restore_real() {
  kill_app
  wait_gone 15 || kill_app_hard
  wait_gone 60 || true
  backup_intact || return 1
  local ok=0
  rm -rf /Applications/.Tilawa.app.old /Applications/.Tilawa.app.new "$TRANSLOCATE_DIR"
  put_back "$BACKUP/Tilawa.app" "$APP" "$BACKUP/no-app" || ok=1
  put_back "$BACKUP/support" "$SUPPORT" "$BACKUP/no-support" || ok=1
  put_back "$BACKUP/agent.plist" "$AGENT" "$BACKUP/no-agent" || ok=1
  # Through defaults, so macOS's preferences cache (cfprefsd) agrees.
  if [ -f "$BACKUP/prefs.plist" ]; then
    defaults import com.kiritex.tilawa "$BACKUP/prefs.plist" || ok=1
  elif [ -e "$BACKUP/no-prefs" ]; then
    defaults delete com.kiritex.tilawa 2>/dev/null
  else
    note "  MISSING from the backup: prefs.plist. The preferences are left as they are."
    ok=1
  fi
  return "$ok"
}

build_versions() {
  say "Building the test versions (several minutes)"
  command -v xcodebuild >/dev/null || die "Xcode is needed (documents/setup.md, macOS)."
  command -v pod >/dev/null || die "CocoaPods is needed: brew install cocoapods"
  for v in 1.1.1:3 1.1.0:2; do
    bash "$REPO/installer/build_macos.sh" "--build-name=${v%%:*}" "--build-number=${v##*:}" "${DEFINES[@]}" \
      >"$WORK/build-${v%%:*}.log" 2>&1 || die "building ${v%%:*} failed (see $WORK/build-${v%%:*}.log)."
    [ -f "$(release_file "${v%%:*}")" ] || die "no dmg for ${v%%:*}."
  done
  note "built 1.1.0 and 1.1.1 ($TARGET)"
}

# Tilawa's crash reports since the run started, with the newest one's
# start: they explain an old Tilawa that lingers after Quit.
crash_reports() {
  local reports
  reports="$(find "$HOME/Library/Logs/DiagnosticReports" -name 'Tilawa*' -newer "$WORK/.started" 2>/dev/null)"
  if [ -z "$reports" ]; then
    note "crash reports of Tilawa during the test: none"
    return
  fi
  fail "Tilawa crashed $(echo "$reports" | wc -l | tr -d ' ') times during the test"
  echo "$reports" | sed 's/^/  /' >>"$REPORT"
  echo "  --- the newest one" >>"$REPORT"
  sed -n '1,90p' "$(ls -t $reports | head -1)" | sed 's/^/  /' >>"$REPORT"
}

mac_cases() {
  say "8. No quarantine, Gatekeeper and permissions"
  fresh_case
  install_old
  publish 1.1.1
  echo 3000000 >"$ROOT/throttle.txt"
  launch_app --update-test-now
  local i part=""
  for ((i = 0; i < 120; i++)); do
    part="$(find "$SUPPORT/updates" -name '*.part' 2>/dev/null | head -1)"
    [ -n "$part" ] && break
    sleep 0.5
  done
  if [ -n "$part" ]; then
    if xattr -l "$part" 2>/dev/null | grep -q com.apple.quarantine; then
      fail "the download in progress carries com.apple.quarantine"
    else
      pass "the download in progress carries no quarantine"
    fi
  else
    fail "couldn't see the download in progress"
  fi
  rm -f "$ROOT/throttle.txt"
  time_old_quit
  wait_log "start: 1.1.1 installed" 240 && pass "updated to 1.1.1" || fail "the update didn't land"
  if xattr -lr "$APP" 2>/dev/null | grep -q com.apple.quarantine; then
    fail "the swapped app carries com.apple.quarantine"
  else
    pass "the swapped app carries no quarantine"
  fi
  note "  codesign: $(codesign --verify --deep --strict "$APP" 2>&1 && echo 'verifies' || true)"
  note "  spctl: $(spctl -a -vv "$APP" 2>&1 | tr '\n' ' ')"
  ask "Did Tilawa reopen on 1.1.1 with no macOS warning?"
  ask "Did macOS NOT ask for any permission again, nor show a 'background item' notice?"
  keep_logs "quarantine"

  say "9. Run from the disk image: can't update itself"
  fresh_case
  publish 1.1.1
  local vol
  vol="$(attach_dmg "$(release_file 1.1.0)")"
  request_update
  open "$vol/Tilawa.app" --args --update-test-now
  if wait_log "install unsupported" 90; then pass "the disk image copy was refused"; else fail "the disk image copy wasn't refused"; fi
  echo "  (a browser tab may have opened a GitHub page that doesn't exist: close it)"
  stop_app
  hdiutil detach "$vol" -quiet || true
  keep_logs "disk image"

  say "10. Opened from Downloads without moving it (translocated)"
  if person_for "a translocated copy (Open Anyway)"; then
    fresh_case
    publish 1.1.1
    rm -rf "$TRANSLOCATE_DIR"
    mkdir -p "$TRANSLOCATE_DIR"
    vol="$(attach_dmg "$(release_file 1.1.0)")"
    ditto "$vol/Tilawa.app" "$TRANSLOCATE_DIR/Tilawa.app"
    hdiutil detach "$vol" -quiet || true
    # Marked as a browser download, as Safari would.
    xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");Safari;" "$TRANSLOCATE_DIR/Tilawa.app"
    # Whichever start comes first (this one, or the one macOS makes after
    # "Open Anyway", without arguments) takes the update request.
    request_update
    open "$TRANSLOCATE_DIR/Tilawa.app"
    sleep 6
    if ! app_running; then
      pause_for "macOS blocked it, as expected for a download. Open System Settings > Privacy & Security, click 'Open Anyway' for Tilawa, confirm, and let it open."
      sleep 3
      app_running || open "$TRANSLOCATE_DIR/Tilawa.app"
    fi
    if ps -axo comm= | grep -q '/AppTranslocation/.*Tilawa'; then
      pass "macOS ran it translocated"
    else
      note "  note: it didn't run from an AppTranslocation path"
    fi
    if wait_log "install unsupported" 90; then pass "the translocated copy was refused"; else fail "the translocated copy wasn't refused"; fi
    stop_app
    rm -rf "$TRANSLOCATE_DIR"
    keep_logs "translocated"
  fi

  say "11. Start at sign-in after an update"
  person_for "Start at sign-in" || return 0
  fresh_case
  install_old
  publish 1.1.1
  launch_app
  pause_for "In Tilawa 1.1.0: Settings > turn on 'Start at sign-in'."
  if [ -f "$AGENT" ]; then
    pass "turning on Start at sign-in wrote the LaunchAgent"
  else
    fail "turning on Start at sign-in wrote no $AGENT"
  fi
  stop_app
  launch_app --update-test-now
  time_old_quit
  wait_log "start: 1.1.1 installed" 240 || fail "the update didn't land"
  local bundle
  bundle="$(plutil -extract ProgramArguments.2 raw -o - "$AGENT" 2>/dev/null)"
  if [ "$bundle" = "$APP" ] && [ -d "$bundle" ]; then
    pass "the LaunchAgent still opens $APP"
  else
    fail "the LaunchAgent points at '$bundle'"
  fi
  keep_logs "LaunchAgent"
}

if [ "${1:-}" = "--restore" ]; then
  restore_only
  exit
fi
trap finish EXIT
check_prerequisites
backup_real
make_keys
build_versions
start_server
run_common_cases
mac_cases
COMPLETED=1
