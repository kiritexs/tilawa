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

## Linux and macOS: the owner's scripts

One script per system runs every check, from the `tilawa` folder:

```bash
bash tool/update_test/test_linux.sh    # on the CachyOS PC
bash tool/update_test/test_macos.sh    # on the Mac
```

**Before:** the trial code isn't on GitHub. Copy three folders from the
Windows PC, keeping their layout: `tilawa` (on branch
`trial-app-self-update`), `app_self_update` beside it, and
`Spanime/packages/steadfast_downloader` (in a `Spanime` folder beside them).
Flutter on `PATH`; on Linux the build packages in
[setup.md](setup.md#linux), on the Mac Xcode and CocoaPods
([setup.md](setup.md#macos)). The script checks all of this first and says
what's missing.

**What it does:**
1. Backs up the installed Tilawa and its settings (Linux:
   `~/.local/share/tilawa`, `~/.local/share/com.kiritex.tilawa`, the
   autostart and menu entries; Mac: `/Applications/Tilawa.app`, its support
   folder, preferences and LaunchAgent). It puts them back at the end, also
   after Ctrl+C or a failure.
2. Makes two throwaway test keys (a random passphrase, never asked for),
   builds 1.1.1 and 1.1.0 as test builds (several minutes each), and
   starts the local server.
3. Runs the cases, each from a fresh 1.1.0 installed for real; most run
   without clicks (`--update-test-now`):
   1. a silent update to 1.1.1: reopens, the old copy gone;
   2. the tray's Quit ends the process (you click Quit);
   3. an update from the notice (you click Check now, then Update);
   4. a release signed by another key: refused, still 1.1.0;
   5. a swapped file: refused, still 1.1.0;
   6. a download killed halfway: resumes (HTTP Range) and lands;
   7. the server down: reported, not "up to date";
   8. Linux: the build folder's copy is refused (the release page opens
      instead). Mac: no quarantine on the download or the swapped app,
      what `codesign` and Gatekeeper say, any permission prompt;
   9. Mac: a copy run from the disk image, and one opened from Downloads
      without being moved (translocated; you click Open Anyway once), are
      refused;
   10. start at sign-in still points at the app after an update (you turn
       it on in Settings).
4. Asks yes/no where a script can't see (the tray, macOS prompts).
5. Writes `~/tilawa-update-test/report-<system>-<date>.txt`: each check
   as PASS or FAIL, with Tilawa's update log and the server's log for
   each case. That report is what to send back.

**On GitHub's machines:** `.github/workflows/update-test.yml` runs both
scripts with `UPDATE_TEST_UNATTENDED=1` on Ubuntu 24.04 (under Xvfb, with
a session bus) and macOS 15, checking out `kiritexs/app_self_update` and
`kiritexs/steadfast_downloader` beside Tilawa. With no one to ask, the cases
that need a person are reported as SKIP; on Linux, crash dumps are kept and
read with `gdb`. It runs on a push to `trial-app-self-update` whose commit
message holds `[update-test]`, or by hand once it's on the default branch;
each system's report is an artifact of the run.

The steps underneath, by hand: build with `--build-name`, `--build-number`
and the two defines (the build scripts pass extra arguments to
`flutter build`), install the older version for real, `dart run
bin/server.dart root 8765` in `tool/update_test`, `bash
tool/update_test/publish.sh <version> <target>=<file>`, then Settings →
Updates → Check now.
