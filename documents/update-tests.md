# Testing an update

A real install of Tilawa can be updated to a test build without publishing
anything: the test build asks a local server instead of GitHub, and trusts
a test key. How the updater behaves: [ui/02-features.md](ui/02-features.md#updates).

## How it works

- **A test build** is a normal release build with two extra defines:
  - `TILAWA_UPDATE_TEST_SERVER=http://127.0.0.1:8765`: every updater
    request goes there, the host becoming the first path segment
    (`/api.github.com/repos/kiritexs/tilawa/releases`,
    `/github.com/kiritexs/tilawa/releases/download/<tag>/<file>`);
  - `TILAWA_UPDATE_TEST_KEYS=<public key>`: a key trusted besides the ones
    in `release_keys.dart`.

  Such a build also writes `update-test-log.txt` in Tilawa's support folder,
  and started with `--update-test-now` it checks and updates at once, with
  no clicks. A release build has none of this: all of it depends on the
  server define.
- **The server**, `tool/update_test`: `dart run bin/server.dart root 8765`
  in that folder answers GitHub's release list and serves the files from
  `root/` with HTTP Range (so downloads resume), logging every request to
  `root/server.log`. `root/throttle.txt` holding a number slows downloads
  to that many bytes a second.
- **A release on it**: `bash tool/update_test/publish.sh <version>
  <target>=<file> ...` (from the repo root) copies the files, signs them
  into `release.json` with the test key (`TEST_KEY`, by default
  `~/tilawa-update-test/main.key`) and writes the release list.
  `SERVE_INSTEAD=<file>` then serves another file under the first file's
  name (the "swapped file" case).
- **Test builds replace the installed Tilawa and use its settings**: back
  up first, put everything back after (each system's steps below).

## Windows (tested)

Windows 11, 2026-11-30 to 2026-12-04, trial builds 1.1.0 and 1.1.1
(`flutter build windows` with the defines, then Inno Setup), the
installed Tilawa backed up first and restored after, file by file:

| Case | Result |
|---|---|
| Silent update, 1.1.0 → 1.1.1 | reopened on 1.1.1 in about 11 s; the start check confirmed it; the download removed (2026-11-30). On 2026-12-04 the same took 25–35 s: Tilawa crashed on quit and Windows Error Reporting kept it alive about 12 s (fixed that day, [platforms.md](platforms.md#windows-notes)) |
| A different file under the installer's name | refused at its size, nothing ran |
| Same size, one byte changed | refused at its SHA-256 |
| Signed by an untrusted key | refused before any download |
| Download killed at 3,080,192 bytes | resumed from there (`Range`), update landed |
| Check now with the server down | "Couldn't reach GitHub", kept after the daily check failed too |
| Setup run by hand, Tilawa in the tray | asks to quit Tilawa (OK asks again while it runs; Cancel ends the setup); silent: closed after about 30 s |
| `publish.sh` (Git Bash) and the server from `tool/update_test` | worked (2026-12-04) |

## Linux (first run)

CachyOS (kernel 7.3.7), 2026-12-04, `test_linux.sh` at 7151622: 1.1.0 and
1.1.1 built, installed with `install.sh`, the real install put back after.

| Case | Result |
|---|---|
| Silent update | landed; the new version started 1.4 s after the install began; the old folder gone |
| Quit from the tray, the tray menu, Ctrl+Alt+Q after an update | worked |
| Update from the notice | landed, but the new version started 96 s after the install began |
| Swapped file | refused at its size, still 1.1.0 |
| Download killed at 1,678,400 bytes | resumed from there (`Range`), landed 26 s after the install began |
| Server down | "could not be reached" |
| Start at sign-in | the update landed (28 s); no autostart file existed after it |
| Untrusted key, build-folder copy | no result: that copy of Tilawa wrote nothing to its log, so its check never ran |

Open, cause not yet known: why the new version sometimes starts tens of
seconds after the install begins (the helper waits for the old Tilawa to
end), and why two copies didn't run their check. The script now records
how long the old Tilawa lives after an update starts and in what state,
stops any Tilawa before each launch (one still running takes a launch
over), and adds Tilawa's crash dumps from the run to the report.

## Linux (2026-12-05)

Same PC, two runs through `run-test.sh` from a USB stick.

- **At 0822654:** stopped by hand at case 9. Tilawa crashed 17 times
  (SIGSEGV in mpv's Lua thread, [platforms.md](platforms.md#linux-notes)),
  so copies didn't open, didn't come back after an update, or wrote nothing
  to their log; the owner opened them by hand.
- **At 8c54a37, with libgcc_s linked first:** the build check passed, and
  every case passed (20 checks, 6 minutes including both builds):

| Case | Result |
|---|---|
| Silent update | landed; the old Tilawa ended 1 s after the install began, the new one started 1.5 s after it; the old folder gone |
| Quit from the tray, the tray menu, Ctrl+Alt+Q after an update | worked |
| Update from the notice | landed; Tilawa closed and came back on 1.1.1 by itself |
| Untrusted key | refused at the signature, before any download; still 1.1.0 |
| Swapped file | refused at its size; still 1.1.0 |
| Download killed at 1,678,400 bytes | resumed from there (`Range`, HTTP 206), landed |
| Server down | "could not be reached" |
| Build-folder copy | refused; the release page opened |
| Start at sign-in | the autostart entry written, and still opening the updated Tilawa after the update |

The run failed on crashes alone: no SIGSEGV, but 3 SIGABRT while an old
Tilawa was quitting (two of them quitting for an update, which still
landed). Each aborted in `g_mutex_clear` called from
`libflutter_linux_gtk.so` while GTK disposed the window, the abort
Flutter reports as flutter/flutter#196679. Quit on Linux now ends the
process without closing the window
([platforms.md](platforms.md#linux-notes)); not run on CachyOS since.

`install.sh` warned that libmpv, libayatana-appindicator and libkeybinder
were missing though all three were installed: piped into `grep -q`,
`ldconfig -p` was cut off at the first match and `pipefail` counted that
as a failure (reproduced, fixed in `install.sh`).

## macOS (2026-12-05)

macOS 15 (Darwin 24.6.0), `test_macos.sh` at 0822654 through `run-test.sh`.
Every case passed but one, and no crash reports:

| Case | Result |
|---|---|
| Silent update | landed; the old Tilawa ended 4 s after the install began; the old copy gone |
| Quit, the menu bar icon, Control+Option+Q after an update | worked |
| Update from the notice | landed; Tilawa came back on 1.1.1 by itself |
| Untrusted key, swapped file | refused; still 1.1.0 |
| Download killed halfway | resumed (`Range`), landed |
| Server down | reported, not "up to date" |
| Quarantine | none on the download in progress nor on the swapped app; reopened with no warning, no permission asked again, no background-item notice |
| Run from the disk image | refused |
| Start at sign-in | the LaunchAgent written, and still opening `/Applications/Tilawa.app` after the update |
| Opened from Downloads (translocated) | not refused: after Open Anyway, macOS started Tilawa without the `--update-test-now` argument, so no check ran |

Since then, a test build also starts an update when it finds the file
`update-test-now` in its support folder (the scripts create it before
launching); the translocated case hasn't been run again.

## app_self_update 0.2.1 (2026-12-07)

0.2.x checks each release's signature when it looks for updates, so a
release no trusted key verifies is never offered.

**Windows 11**, trial builds 1.1.0 and 1.1.1 at 5f15ec1 (the defines,
then Inno Setup), the installed Tilawa backed up first and restored after
(every file, the startup entry and the uninstall entry the same):

| Case | Result |
|---|---|
| Silent update | the setup reopened 1.1.1 12 s after the install began; its start check confirmed it |
| Signed by an untrusted key | passed over at the check ("passed over 1.1.1: not verified"); only `release.json` downloaded; still 1.1.0 |
| The same, in Settings (Arabic) | "This copy found a newer release it can't verify…" under the version, nothing offered; **Releases page** opened `https://github.com/kiritexs/tilawa/releases` in the default browser |
| A different file under the setup's name | refused at its size; still 1.1.0 |
| Download killed after 7 s (throttled) | 2,097,152 bytes in the `.part`, `committed_offset` 0 in its `.part.json`: the next start downloaded it all again, and the update landed |
| Download killed after 16 s (throttled) | 8,192,000 bytes in the `.part`, 6,094,848 committed: the next start resumed from there (`Range`, HTTP 206), and the update landed |
| Server down | "could not be reached" |

The downloader (`steadfast_downloader` 0.1.1) records what's safely on
disk every 8 MiB or 5 s, counted from the response headers, and cuts a
`.part` back to that record before resuming; the 7-second kill came before
the first record.

**GitHub's machines**, 5f15ec1: Ubuntu 24.04 and macOS 15 passed every
case but one (3 and 6 skipped for a person; no crash dumps; the Mac job
took 9 minutes). The one was the untrusted-key case, which still expected
the old refusal at download ("failed at signature"); the log shows the
release passed over at the check, and only `release.json` downloaded. The
case now expects that, and passed on both at 8f8cef1 (0 failed). macOS refused the disk-image copy with its reason
("run from a disk image: move it to Applications first").

## Linux and macOS: the owner's scripts

One script per system runs every check. Nothing is published, no real
signing key is involved, and your installed Tilawa is put back at the end.

### 1. Get the code onto the machine

Tilawa's repository, branch `main`; `flutter pub get` fetches the
packages (`app_self_update`, `steadfast_downloader`) from pub.dev:

```bash
git clone https://github.com/kiritexs/tilawa.git ~/tilawa-trial/tilawa
cd ~/tilawa-trial/tilawa && flutter pub get
```

Copying the folder by hand works too (the script needs no git).
A folder shared by Windows and Linux needs `flutter pub get` again on each
system before building there.

Needed besides: Flutter 3.50 on `PATH`; on Linux the build packages in
[setup.md](setup.md#linux); on the Mac Xcode and CocoaPods
([setup.md](setup.md#macos)). The script checks these first and says what's
missing.

### 2. Run it

From the `tilawa` folder, with Tilawa quit (the script asks if it's
running):

```bash
bash tool/update_test/test_linux.sh    # on the CachyOS PC
bash tool/update_test/test_macos.sh    # on the Mac
```

The first Linux run took 11 minutes, most of it building. It asks a few yes/no
questions and twice asks you to click something in Tilawa (Quit from the
tray; Check now, then Update), plus on the Mac "Open Anyway" once, and
turning on Start at sign-in once.

**What it does by itself:**
- **Backup and restore:** first copies your installed Tilawa and its
  settings to `~/tilawa-update-test/backup` (Linux:
  `~/.local/share/tilawa`, `~/.local/share/com.kiritex.tilawa`, the
  autostart and menu entries; Mac: `/Applications/Tilawa.app`,
  `~/Library/Application Support/com.kiritex.tilawa`, its preferences and
  LaunchAgent). At the end, also after Ctrl+C or a failure, it puts them
  back. The backup stays in that folder. Each part is copied beside its
  place and compared with the backup before it replaces anything, and a
  backup that has lost files is refused; the script then says what isn't
  back (tested in a sandbox 2026-12-23: a whole, an incomplete and an
  emptied backup, and a failing copy).
- **Test keys:** makes two throwaway Ed25519 keys in `~/tilawa-update-test`
  (a random passphrase it never shows or asks for) and deletes them at the
  end. The test builds trust only the first one; `release_keys.dart` holds
  no key, so no real key exists or is needed.
- **Test builds:** builds 1.1.1, then 1.1.0, with the test server and the
  test key compiled in (`--dart-define`s); the build folder keeps 1.1.0.
- **The local server:** starts `tool/update_test/bin/server.dart` on
  `127.0.0.1:8765`, where those builds look instead of GitHub, and stops it
  at the end. Every release in the cases is put there by
  `tool/update_test/publish.sh`.
- **The cases**, each from 1.1.0 installed for real:
  1. a silent update to 1.1.1: it reopens, and the old copy is gone
     (Linux `~/.local/share/tilawa/.app.old`, Mac
     `/Applications/.Tilawa.app.old`), and how long the old Tilawa took to
     end;
  2. the tray's Quit ends the process;
  3. an update from the notice;
  4. a release signed by another key: refused, still 1.1.0;
  5. a swapped file: refused, still 1.1.0;
  6. a download killed halfway: resumes (HTTP Range) and lands;
  7. the server down: reported, not "up to date";
  8. Linux: the build folder's copy is refused (the release page opens).
     Mac: no quarantine on the download or the swapped app, what
     `codesign` and Gatekeeper say, any permission prompt;
  9. Mac: a copy run from the disk image, and one opened from Downloads
     without moving it (translocated), are refused;
  10. start at sign-in still points at the app after an update.
- **The report:** `~/tilawa-update-test/report-<system>-<date>.txt`, each
  check PASS, FAIL or SKIP, with Tilawa's update log, the swap helper's
  log (`swap-update.log` in Tilawa's updates folder) and the server's log
  for each case, and any crash dumps of Tilawa from the run. Send it back.

### 3. When something fails

- **Don't run it again to see if it passes.** Send the report and the whole
  `~/tilawa-update-test` folder (its `build-*.log`, `publish.out` and
  `server.out` too). A failed check doesn't stop the run: the script
  finishes the other cases. A broken step (a build that fails, say) stops
  it with a message saying which; either way it puts your Tilawa back.
- **If the script stopped halfway** (the machine shut down, say), your
  real Tilawa may still be the test version. Put it back:
  `bash tool/update_test/test_linux.sh --restore` (or `test_macos.sh`).
  A new run refuses to start until then, so the backup is never
  overwritten. If the earlier run's report ends with "restored the real
  Tilawa", it's already back: remove `~/tilawa-update-test/backup` instead.

### 4. What passing doesn't prove

- **The real release path:** GitHub's API and its download redirects, its
  rate limit, a published release, and `sign-github` on a real draft are
  stood in for by the local server.
- **Real keys:** the test builds trust a throwaway key.
  `test/core/release_key_signature_test.dart` checks the real ones.
- **A first install from a browser download** (Gatekeeper's first-open
  warning on the Mac); only updates are tested.
- **Other machines:** other distributions and desktops (GNOME, a
  Wayland-only session), other Macs (the other processor, older macOS),
  and other users' setups.
- **Rare moments:** a sign-out or shutdown in the middle of a swap, a full
  disk, a crash right after the swap, an update skipping many versions.
- **Test builds aren't release builds** in two ways: the test server and
  the test key compiled in.

**On GitHub's machines:** `.github/workflows/update-test.yml` runs both
scripts with `UPDATE_TEST_UNATTENDED=1` on Ubuntu 24.04 (under Xvfb, with
a session bus) and macOS 15, checking out `kiritexs/app_self_update` and
`kiritexs/steadfast_downloader` beside Tilawa. With no one to ask, the cases
that need a person are reported as SKIP; on Linux, crash dumps are kept and
read with `gdb`. It runs only by hand (Actions → Update test → Run
workflow); each system's report is an artifact of the run.

First run, 2026-12-05 at c61be49:
- **Ubuntu 24.04:** 0 failed, 3 skipped (the tray, the notice, start at
  sign-in), no crash dumps, 5 minutes in all. Every update quit Tilawa
  through Linux's `_exit` and the new version started.
- **macOS 15:** cancelled at the job's 90-minute limit, still on "Making
  throwaway test keys", before any case ran. That step read
  `/dev/urandom` through `tr` into `head`, which ends only when SIGPIPE
  stops `tr`; it now reads a fixed 16 bytes with `od`. Not run since.

The steps underneath, by hand: build with `--build-name`, `--build-number`
and the two defines (the build scripts pass extra arguments to
`flutter build`), install the older version for real, `dart run
bin/server.dart root 8765` in `tool/update_test`, `bash
tool/update_test/publish.sh <version> <target>=<file>`, then Settings →
Updates → Check now.
