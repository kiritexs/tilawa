# Shared by test_linux.sh and test_macos.sh (sourced, not run).
# Each system script defines: backup_real, restore_real, install_old,
# launch_app [args...], app_running, kill_app, installed_version,
# old_copy_left, log_file, updates_dir, and the release file for a version
# (release_file <version>) with its target (TARGET).

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="$HOME/tilawa-update-test"
ROOT="$REPO/tool/update_test/root"
PORT=8765
SERVER="http://127.0.0.1:$PORT"
REPORT="$WORK/report-$(uname -s | tr '[:upper:]' '[:lower:]')-$(date +%Y%m%d-%H%M).txt"
BACKED_UP=0
FAILS=0
SKIPS=0
COMPLETED=0
STARTED=""
# UPDATE_TEST_UNATTENDED=1 (GitHub's machines): no one to ask, so the
# cases that need a person are skipped and said so.
UNATTENDED="${UPDATE_TEST_UNATTENDED:-0}"

say() { printf '\n\033[1m== %s\033[0m\n' "$*"; }
note() { printf '%s\n' "$*" | tee -a "$REPORT"; }
pass() { note "PASS  $*"; }
fail() { note "FAIL  $*"; FAILS=$((FAILS + 1)); }
die() { printf '\nSTOPPED: %s\n' "$*" >&2; exit 1; }

skip() { note "SKIP  $*"; SKIPS=$((SKIPS + 1)); }

# Whether a person is there for a case that needs one; skipped if not.
person_for() {
  [ "$UNATTENDED" = 1 ] || return 0
  skip "$1: needs a person"
  return 1
}

# Asks a yes/no question; the answer goes to the report.
ask() {
  if [ "$UNATTENDED" = 1 ]; then skip "$1 (no one to ask)"; return 0; fi
  local answer
  while true; do
    read -r -p "$1 [y/n] " answer </dev/tty
    case "$answer" in
      y | Y) pass "$1 (yes)"; return 0 ;;
      n | N) fail "$1 (no)"; return 1 ;;
    esac
  done
}

pause_for() {
  [ "$UNATTENDED" = 1 ] && return 0
  read -r -p "$1 Then press Enter. " _ </dev/tty
}

# Waits up to $2 seconds for the update log to contain $1.
wait_log() {
  local pattern="$1" seconds="$2" i f
  for ((i = 0; i < seconds * 2; i++)); do
    f="$(log_file)"
    if [ -n "$f" ] && grep -q -- "$pattern" "$f" 2>/dev/null; then return 0; fi
    sleep 0.5
  done
  return 1
}

# Waits up to $1 seconds for Tilawa to have ended.
wait_gone() {
  local i
  for ((i = 0; i < $1 * 2; i++)); do
    app_running || return 0
    sleep 0.5
  done
  return 1
}

check_prerequisites() {
  say "Checking what's needed"
  command -v flutter >/dev/null || die "flutter isn't on PATH (documents/setup.md)."
  command -v dart >/dev/null || die "dart isn't on PATH (it comes with Flutter)."
  command -v curl >/dev/null || die "curl is needed."
  cd "$REPO"
  # The updater's code (1.1.0 on); a copy without git works.
  [ -f "$REPO/lib/core/platform/self_updater.dart" ] ||
    die "this tilawa folder has no self-updater: use branch main."
  mkdir -p "$WORK"
  : >"$REPORT"
  touch "$WORK/.started"
  STARTED="$(date '+%Y-%m-%d %H:%M:%S')"
  note "Tilawa update test on $(uname -sr), $(date)"
  flutter pub get >/dev/null || die "flutter pub get failed."
  # The app_self_update version pub resolved (pubspec.lock).
  note "tilawa $(git rev-parse --short HEAD 2>/dev/null || echo '(no git)'), app_self_update $(sed -n '/^  app_self_update:/,/^  [a-z]/s/^    version: "\(.*\)"$/\1/p' pubspec.lock)"
}

make_keys() {
  say "Making throwaway test keys"
  # A random passphrase for these test keys only, never asked for. A fixed
  # 16 bytes: `tr </dev/urandom | head` ends only when SIGPIPE stops tr,
  # and on GitHub's Mac this step ran until the job's 90-minute limit.
  APP_SELF_UPDATE_KEY_PASSPHRASE="$(od -An -tx1 -N16 /dev/urandom | tr -d ' \n')"
  export APP_SELF_UPDATE_KEY_PASSPHRASE
  rm -f "$WORK/main.key" "$WORK/other.key"
  dart run app_self_update:sign new-key --key "$WORK/main.key" </dev/null >/dev/null ||
    die "making the test key failed."
  dart run app_self_update:sign new-key --key "$WORK/other.key" </dev/null >/dev/null ||
    die "making the second test key failed."
  KEY="$(dart run app_self_update:sign public-key --key "$WORK/main.key" </dev/null | tail -1)"
  [ -n "$KEY" ] || die "reading the test public key failed."
  DEFINES=(--dart-define=TILAWA_UPDATE_TEST_SERVER="$SERVER" --dart-define=TILAWA_UPDATE_TEST_KEYS="$KEY")
}

start_server() {
  stop_server
  mkdir -p "$ROOT"
  (cd "$REPO/tool/update_test" && dart pub get >/dev/null && exec dart run bin/server.dart root "$PORT") \
    >"$WORK/server.out" 2>&1 &
  # Up to a minute: the first start compiles the server.
  local i
  for ((i = 0; i < 120; i++)); do
    curl -s -o /dev/null "$SERVER/api.github.com/repos/kiritexs/tilawa/releases" && return 0
    sleep 0.5
  done
  die "the local server didn't start (see $WORK/server.out)."
}

stop_server() {
  pkill -f "bin/server.dart root $PORT" 2>/dev/null || true
  sleep 0.5
  # Whatever still holds the port (dart run may start the script in a
  # process of its own).
  if curl -s -m 2 -o /dev/null "$SERVER/api.github.com/repos/kiritexs/tilawa/releases"; then
    if command -v lsof >/dev/null; then
      lsof -ti "tcp:$PORT" -sTCP:LISTEN 2>/dev/null | xargs kill 2>/dev/null
    elif command -v fuser >/dev/null; then
      fuser -k "$PORT/tcp" >/dev/null 2>&1
    fi
    sleep 0.5
  fi
  if curl -s -m 2 -o /dev/null "$SERVER/api.github.com/repos/kiritexs/tilawa/releases"; then
    echo "warning: something still answers on port $PORT" >&2
  fi
  true
}

# publish <version> [key name] [file to serve instead]
publish() {
  local version="$1" key="${2:-main}" instead="${3:-}"
  (cd "$REPO" && TEST_KEY="$WORK/$key.key" SERVE_INSTEAD="$instead" \
    bash tool/update_test/publish.sh "$version" "$TARGET=$(release_file "$version")") \
    >>"$WORK/publish.out" 2>&1 || die "publishing $version failed (see $WORK/publish.out)."
}

# Ends every Tilawa before a launch: one still running would take the
# launch over (single instance) and the new copy would quit at once. A
# Tilawa that won't end is noted, with what state it's in.
stop_app() {
  app_running || return 0
  kill_app
  wait_gone 15 && return 0
  note "  a Tilawa was still running 15 s after SIGTERM: $(ps_tilawa)"
  kill_app_hard
  # A process the system is still writing a crash dump of ends only then.
  wait_gone 180 && return 0
  note "  and 3 minutes after SIGKILL: $(ps_tilawa)"
  die "a Tilawa process won't end, so the next case can't start cleanly."
}

# Tilawa's processes: pid, state, age, command (for the report).
ps_tilawa() {
  local pids
  pids="$(pgrep -x "$APP_PROC" | paste -sd, -)"
  [ -n "$pids" ] && ps -o pid=,stat=,etime=,command= -p "$pids" 2>/dev/null | tr -s ' ' | paste -sd ';' -
}

# Once the update has started, how long the old Tilawa takes to end (the
# helper reopens Tilawa only after that). Its state is noted if it lingers.
time_old_quit() {
  wait_log "installing" 180 || return 0
  local pids start=$SECONDS i p alive noted=0
  pids="$(pgrep -x "$APP_PROC" | tr '\n' ' ')"
  for ((i = 0; i < 400; i++)); do
    alive=0
    for p in $pids; do kill -0 "$p" 2>/dev/null && alive=1; done
    [ "$alive" = 0 ] && break
    if [ "$noted" = 0 ] && [ $((SECONDS - start)) -ge 5 ]; then
      note "  the old Tilawa, 5 s after the install started: $(ps_tilawa)"
      noted=1
    fi
    sleep 0.5
  done
  if [ "$alive" = 0 ]; then
    note "  the old Tilawa ended $((SECONDS - start)) s after the install started"
  else
    note "  the old Tilawa was still running $((SECONDS - start)) s after the install started"
  fi
}

# Asks the next start of a test build to check and update at once: a file
# in Tilawa's support folder, which the build takes away. Not only the
# --update-test-now argument: macOS drops a launch's arguments when it
# opens an app itself (after "Open Anyway").
request_update() {
  mkdir -p "$SUPPORT"
  touch "$SUPPORT/update-test-now"
}

# Before a case: no Tilawa running, an empty log, no leftover download, no
# update asked for.
fresh_case() {
  stop_app
  rm -f "$SUPPORT/update-test-now"
  local f
  f="$(log_file)"
  [ -n "$f" ] && rm -f "$f"
  rm -f "$ROOT/server.log" "$ROOT/throttle.txt"
  local u
  u="$(updates_dir)"
  [ -n "$u" ] && rm -rf "$u"
}

# Keeps the evidence of a case in the report: Tilawa's update log, the
# swap helper's log (Linux, macOS) and the server's log.
keep_logs() {
  local f u
  f="$(log_file)"
  u="$(updates_dir)"
  {
    echo "  --- Tilawa's update log ($1)"
    [ -n "$f" ] && sed 's/^/  /' "$f"
    if [ -n "$u" ] && [ -f "$u/swap-update.log" ]; then
      echo "  --- the swap helper's log"
      sed 's/^/  /' "$u/swap-update.log"
    fi
    echo "  --- server log"
    [ -f "$ROOT/server.log" ] && sed 's/^/  /' "$ROOT/server.log"
  } >>"$REPORT"
}

# A backup from a run that never put it back (the machine stopped, say)
# holds the real Tilawa: a new run would back up the test version over it.
guard_backup() {
  if [ -d "$BACKUP" ] && [ ! -f "$WORK/.restored" ]; then
    die "a backup of your real Tilawa from an earlier run is still in $BACKUP.
  If that run's report ends with 'restored the real Tilawa', it's already back: remove $BACKUP and run again.
  If not (the run stopped halfway), put it back first: bash $0 --restore"
  fi
}

# The backup's files, listed when it was made and checked before it's used:
# a cleaner can empty folders and leave them standing.
list_backup() { (cd "$BACKUP" && find . -type f | LC_ALL=C sort) >"$WORK/backup.files"; }

backup_intact() {
  [ -f "$WORK/backup.files" ] || return 0 # made before there was a list
  local gone
  gone="$(comm -23 "$WORK/backup.files" <(cd "$BACKUP" && find . -type f | LC_ALL=C sort) | wc -l | tr -d ' ')"
  [ "$gone" = 0 ] && return 0
  note "  The backup has lost $gone of its files. Nothing was put back or removed."
  return 1
}

# Puts one backed-up file or folder back at $2: copied beside it, compared
# with the backup, and only then swapped in, so a full disk or an emptied
# backup can't cost the live copy. $3 is the backup's note that there was
# nothing there to back up.
put_back() {
  local from="$1" to="$2" none="$3" new="$2.restoring"
  if [ ! -e "$from" ]; then
    [ -e "$none" ] && { rm -rf "$to"; return; }
    note "  MISSING from the backup: $from. $to is left as it is."
    return 1
  fi
  rm -rf "$new"
  mkdir -p "$(dirname "$to")"
  if ! cp -a "$from" "$new" || ! diff -rq "$from" "$new" >/dev/null; then
    rm -rf "$new"
    note "  COULD NOT copy $from back. $to is left as it is."
    return 1
  fi
  rm -rf "$to" && mv "$new" "$to"
}

# Puts the backup back without running anything (bash <script> --restore).
restore_only() {
  [ -d "$BACKUP" ] || die "there's no backup in $BACKUP."
  say "Putting your real Tilawa back from $BACKUP"
  if restore_real; then
    touch "$WORK/.restored"
    echo "Done: your real Tilawa is back."
  else
    die "some of it isn't back: see above. The backup stays in $BACKUP."
  fi
}

finish() {
  local status=$?
  set +e
  kill_app 2>/dev/null
  stop_server
  say "Looking for Tilawa crash reports from this run"
  crash_reports
  if [ "$BACKED_UP" = 1 ]; then
    say "Putting your real Tilawa back"
    if restore_real; then
      touch "$WORK/.restored"
      note "restored the real Tilawa"
    else
      note "RESTORE PROBLEM: see above; the backup stays in $BACKUP"
    fi
  fi
  rm -f "$WORK/main.key" "$WORK/other.key"
  rm -rf "$ROOT"
  echo
  if [ "$COMPLETED" = 1 ]; then
    note "Done: $FAILS failed, $SKIPS skipped."
  else
    note "The test stopped early."
  fi
  echo "Report: $REPORT (send it back)"
  # A failed check or an early stop fails the run.
  [ "$COMPLETED" = 1 ] && [ "$FAILS" = 0 ] && exit 0
  exit 1
}

app_running() { pgrep -x "$APP_PROC" >/dev/null 2>&1; }
kill_app() { pkill -x "$APP_PROC" 2>/dev/null || true; }
kill_app_hard() { pkill -9 -x "$APP_PROC" 2>/dev/null || true; }

# The size of the download in progress (its .part), 0 when there's none.
part_size() {
  local u f
  u="$(updates_dir)"
  [ -n "$u" ] || { echo 0; return; }
  f="$(find "$u" -name '*.part' 2>/dev/null | head -1)"
  [ -n "$f" ] && wc -c <"$f" | tr -d ' ' || echo 0
}

run_common_cases() {
  say "1. A silent update, 1.1.0 to 1.1.1, with no clicks"
  fresh_case
  install_old
  publish 1.1.1
  launch_app --update-test-now
  time_old_quit
  if wait_log "start: 1.1.1 installed" 180; then
    pass "1.1.0 updated itself to 1.1.1 and reopened"
  else
    fail "the update didn't land within 3 minutes"
  fi
  [ "$(installed_version)" = "1.1.1" ] && pass "the installed version is 1.1.1" ||
    fail "the installed version is $(installed_version), not 1.1.1"
  sleep 6
  if old_copy_left; then fail "the old copy is still there after the new one started"; else pass "the old copy is gone"; fi
  app_running && pass "Tilawa is running again" || fail "Tilawa isn't running after the update"
  keep_logs "silent update"

  say "2. Quit really ends Tilawa"
  if person_for "Quit from the tray"; then
    pause_for "Tilawa 1.1.1 is open. Open its tray icon (menu bar on a Mac), check the menu works, and choose Quit."
    local quit_at=$SECONDS
    if wait_gone 15; then
      pass "Quit ended the process ($((SECONDS - quit_at)) s after you pressed Enter)"
    else
      fail "Tilawa was still running 15 s after Quit: $(ps_tilawa)"
      stop_app
    fi
    ask "Did the tray (menu bar) icon and its menu work after the update?"
  fi

  say "3. An update through Tilawa's own screens"
  if person_for "an update from the notice"; then
    fresh_case
    install_old
    publish 1.1.1
    launch_app
    pause_for "In Tilawa 1.1.0: Settings > Updates > Check now, then press Update on the notice."
    if wait_log "start: 1.1.1 installed" 240; then
      pass "updating from the notice landed on 1.1.1"
    else
      fail "updating from the notice didn't land within 4 minutes"
    fi
    ask "Did Tilawa close and come back by itself on 1.1.1 (Settings > Updates shows 1.1.1)?"
    ask "Do the global shortcuts still work (Ctrl+Alt+Q, on a Mac Control+Option+Q, hides and shows the window)?"
    keep_logs "update from the notice"
  fi

  say "4. A release signed by a key Tilawa doesn't trust"
  fresh_case
  install_old
  publish 1.1.1 other
  launch_app --update-test-now
  # app_self_update 0.2: the check passes over a release no trusted key
  # verifies, so nothing is offered or downloaded.
  wait_log "passed over 1.1.1: not verified" 90 && pass "passed over at the check (not verified)" || fail "not passed over at the check"
  if grep 'releases/download/v1.1.1/' "$ROOT/server.log" 2>/dev/null | grep -vq 'release.json'; then
    fail "a file of the untrusted release was downloaded"
  else
    pass "nothing of the untrusted release was downloaded"
  fi
  [ "$(installed_version)" = "1.1.0" ] && pass "still 1.1.0" || fail "the version changed to $(installed_version)"
  keep_logs "untrusted key"

  say "5. A different file under the release's file name"
  fresh_case
  install_old
  publish 1.1.1 main "$(release_file 1.1.0)"
  launch_app --update-test-now
  if wait_log "failed at size" 90 || wait_log "failed at sha256" 1; then
    pass "the swapped file was refused"
  else
    fail "the swapped file wasn't refused"
  fi
  [ "$(installed_version)" = "1.1.0" ] && pass "still 1.1.0" || fail "the version changed to $(installed_version)"
  keep_logs "swapped file"

  say "6. A download killed halfway resumes"
  fresh_case
  install_old
  publish 1.1.1
  echo 400000 >"$ROOT/throttle.txt"
  launch_app --update-test-now
  local i got=0
  for ((i = 0; i < 120; i++)); do
    got="$(part_size)"
    [ "${got:-0}" -gt 1500000 ] && break
    sleep 0.5
  done
  kill_app_hard
  stop_app
  rm -f "$ROOT/throttle.txt"
  note "  killed with ${got:-0} bytes downloaded"
  launch_app --update-test-now
  time_old_quit
  if wait_log "start: 1.1.1 installed" 180; then pass "the update landed after the kill"; else fail "the update didn't land after the kill"; fi
  grep -q 'range=bytes=[1-9]' "$ROOT/server.log" 2>/dev/null &&
    pass "the download continued where it stopped (HTTP Range)" ||
    fail "the download started over instead of resuming"
  keep_logs "resume after a kill"

  say "7. Check now with the server down"
  fresh_case
  install_old
  stop_server
  launch_app --update-test-now
  wait_log "check failed" 60 && pass "an unreachable server is reported, not 'up to date'" ||
    fail "the failed check wasn't reported"
  stop_app
  start_server
  keep_logs "offline"
}
