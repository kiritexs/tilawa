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

## Linux: the owner's CachyOS PC (not yet run)

Needs the build tools in [setup.md](setup.md#linux) and Dart (Flutter's).
The trial code isn't on GitHub: copy the `tilawa` repo (branch
`trial-app-self-update`), `app_self_update` and
`Spanime/packages/steadfast_downloader` from the Windows PC, keeping their
layout (`tilawa` and `app_self_update` side by side, `Spanime` beside them).
Run every command from the `tilawa` folder unless said.

1. **Back up** the real Tilawa (quit it from its tray icon first):
   ```bash
   mkdir -p ~/tilawa-backup
   cp -a ~/.local/share/tilawa ~/tilawa-backup/ 2>/dev/null
   cp -a ~/.local/share/com.kiritex.tilawa ~/tilawa-backup/ 2>/dev/null
   cp -a ~/.config/autostart/Tilawa.desktop ~/tilawa-backup/ 2>/dev/null
   cp -a ~/.local/share/applications/com.kiritex.tilawa.desktop ~/tilawa-backup/ 2>/dev/null
   ```
2. **Test keys**, kept outside the repo (a passphrase is asked for):
   ```bash
   mkdir -p ~/tilawa-update-test
   dart run app_self_update:sign new-key --key ~/tilawa-update-test/main.key
   dart run app_self_update:sign new-key --key ~/tilawa-update-test/other.key
   KEY="$(dart run app_self_update:sign public-key --key ~/tilawa-update-test/main.key | tail -1)"
   ```
3. **Build 1.1.0 and 1.1.1**:
   ```bash
   D="--dart-define=TILAWA_UPDATE_TEST_SERVER=http://127.0.0.1:8765 --dart-define=TILAWA_UPDATE_TEST_KEYS=$KEY"
   bash installer/build_linux.sh --build-name=1.1.0 --build-number=2 $D
   bash installer/build_linux.sh --build-name=1.1.1 --build-number=3 $D
   ```
4. **Install 1.1.0** for real, then turn on Settings → **Start at sign-in**:
   ```bash
   tar -xzf installer/Output/tilawa-1.1.0-linux-x64.tar.gz -C /tmp
   /tmp/tilawa-1.1.0-linux-x64/install.sh
   ```
5. **Start the server** in its own terminal:
   `cd tool/update_test && dart run bin/server.dart root 8765`
6. **Publish 1.1.1**:
   `bash tool/update_test/publish.sh 1.1.1 linux-x64=installer/Output/tilawa-1.1.1-linux-x64.tar.gz`
7. **Update through Tilawa**: open it from the applications menu, Settings
   → Updates → **Check now**, then **Update** on the notice. Expect: the
   download's progress, Tilawa closes, and reopens on its own.
8. **Check and note**:
   - Settings → Updates shows version 1.1.1;
   - the log says it landed:
     `cat "$(find ~/.local/share -name update-test-log.txt | head -1)"`
     (a line `start: 1.1.1 installed`);
   - no old copy left, a few seconds after it reopened:
     `ls -a ~/.local/share/tilawa` (no `.app.old`, no `.app.new`);
   - one Tilawa: `pgrep -a tilawa`;
   - the tray icon and its menu work; the shortcut Ctrl+Alt+Q hides and
     shows the window;
   - autostart still points at the same file:
     `cat ~/.config/autostart/Tilawa.desktop` (`Exec=` is
     `~/.local/share/tilawa/app/tilawa`); after signing out and in,
     Tilawa starts in the tray;
   - tray **Quit** really ends it: `pgrep -a tilawa` prints nothing.
9. **Refused cases** (reinstall 1.1.0 as in step 4 before each):
   - another key: `TEST_KEY=~/tilawa-update-test/other.key bash tool/update_test/publish.sh 1.1.1 linux-x64=installer/Output/tilawa-1.1.1-linux-x64.tar.gz`,
     then Update: "didn't pass its signature check", still 1.1.0;
   - a swapped file: `SERVE_INSTEAD=installer/Output/tilawa-1.1.0-linux-x64.tar.gz bash tool/update_test/publish.sh 1.1.1 linux-x64=installer/Output/tilawa-1.1.1-linux-x64.tar.gz`,
     then Update: the same message, still 1.1.0;
   - a copy that can't update itself: publish normally, run
     `build/linux/x64/release/bundle/tilawa` (the build folder), Update:
     the browser opens the release page, the log has `install unsupported`.
10. **Put back** (quit the test Tilawa first):
    ```bash
    pkill -x tilawa
    rm -rf ~/.local/share/tilawa ~/.local/share/com.kiritex.tilawa
    cp -a ~/tilawa-backup/tilawa ~/.local/share/ 2>/dev/null
    cp -a ~/tilawa-backup/com.kiritex.tilawa ~/.local/share/ 2>/dev/null
    cp -a ~/tilawa-backup/Tilawa.desktop ~/.config/autostart/ 2>/dev/null
    cp -a ~/tilawa-backup/com.kiritex.tilawa.desktop ~/.local/share/applications/ 2>/dev/null
    ```
    If autostart was off before, remove `~/.config/autostart/Tilawa.desktop`.

## macOS: the owner's Mac (not yet run)

Needs Xcode and CocoaPods ([setup.md](setup.md#macos)) and the same three
folders as on Linux.

1. **Back up** the real Tilawa (quit it from its menu bar icon first):
   ```bash
   mkdir -p ~/tilawa-backup
   ditto /Applications/Tilawa.app ~/tilawa-backup/Tilawa.app
   cp -a ~/Library/Application\ Support/com.kiritex.tilawa ~/tilawa-backup/support 2>/dev/null
   cp ~/Library/Preferences/com.kiritex.tilawa.plist ~/tilawa-backup/prefs.plist 2>/dev/null
   cp ~/Library/LaunchAgents/com.kiritex.tilawa.plist ~/tilawa-backup/agent.plist 2>/dev/null
   ```
2. **Test keys**: as on Linux, step 2.
3. **Build 1.1.0 and 1.1.1**: as on Linux, step 3, with
   `bash installer/build_macos.sh` (output `installer/Output/Tilawa-1.1.0.dmg`
   and `Tilawa-1.1.1.dmg`).
4. **Install 1.1.0** in Applications, then turn on Settings → **Start at
   sign-in**:
   ```bash
   hdiutil attach installer/Output/Tilawa-1.1.0.dmg
   rm -rf /Applications/Tilawa.app && ditto /Volumes/Tilawa/Tilawa.app /Applications/Tilawa.app
   hdiutil detach /Volumes/Tilawa
   ```
5. **Start the server**: as on Linux, step 5.
6. **Publish 1.1.1**:
   `bash tool/update_test/publish.sh 1.1.1 macos-universal=installer/Output/Tilawa-1.1.1.dmg`
7. **Update through Tilawa**: open it from Applications, Settings →
   Updates → **Check now**, then **Update**. Expect: Tilawa closes and
   reopens on its own.
8. **Check and note**:
   - Settings → Updates shows version 1.1.1;
   - the log: `cat ~/Library/Application\ Support/com.kiritex.tilawa/update-test-log.txt`
     (`start: 1.1.1 installed`);
   - no old copy: `ls -a /Applications | grep -i tilawa` (only
     `Tilawa.app`, a few seconds after it reopened);
   - no quarantine on the swapped app:
     `xattr -lr /Applications/Tilawa.app | grep -c quarantine` (0);
   - Gatekeeper: note what `spctl -a -vv /Applications/Tilawa.app` says,
     and whether macOS showed any warning when it reopened;
   - whether macOS asked for any permission again, or showed a "background
     item" notice;
   - the menu bar icon, its menu and the global shortcuts work;
   - the LaunchAgent still points at the app:
     `plutil -p ~/Library/LaunchAgents/com.kiritex.tilawa.plist`; after
     signing out and in, Tilawa starts in the menu bar;
   - menu bar **Quit** really ends it: `pgrep -x Tilawa` prints nothing.
9. **The download itself**: reinstall 1.1.0 (step 4), slow the server
   (`echo 200000 > tool/update_test/root/throttle.txt`), Update, and while
   it downloads run
   `xattr -l ~/Library/Application\ Support/com.kiritex.tilawa/updates/Tilawa-1.1.1.dmg.part`
   (no `com.apple.quarantine`). Then `rm tool/update_test/root/throttle.txt`.
10. **Refused cases** (reinstall 1.1.0 before each):
    - another key and a swapped file: as on Linux, step 9, with
      `macos-universal=installer/Output/Tilawa-1.1.1.dmg`;
    - run from the disk image: `hdiutil attach installer/Output/Tilawa-1.1.0.dmg`,
      open Tilawa from the mounted disk (not Applications), Update: the
      release page opens, the log has `install unsupported`;
    - opened from Downloads without moving it (translocated): copy the app
      and mark it as downloaded,
      `ditto /Applications/Tilawa.app ~/Downloads/Tilawa.app && xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");Safari;" ~/Downloads/Tilawa.app`,
      open it from Finder in Downloads (macOS refuses it first: System
      Settings → Privacy & Security → Open Anyway), Update: the release
      page opens, the log has `install unsupported`. Delete
      `~/Downloads/Tilawa.app` after.
11. **Put back** (quit the test Tilawa first):
    ```bash
    pkill -x Tilawa
    rm -rf /Applications/Tilawa.app && ditto ~/tilawa-backup/Tilawa.app /Applications/Tilawa.app
    rm -rf ~/Library/Application\ Support/com.kiritex.tilawa
    cp -a ~/tilawa-backup/support ~/Library/Application\ Support/com.kiritex.tilawa 2>/dev/null
    cp ~/tilawa-backup/prefs.plist ~/Library/Preferences/com.kiritex.tilawa.plist 2>/dev/null
    cp ~/tilawa-backup/agent.plist ~/Library/LaunchAgents/com.kiritex.tilawa.plist 2>/dev/null
    killall cfprefsd
    ```
    If start at sign-in was off before, remove
    `~/Library/LaunchAgents/com.kiritex.tilawa.plist`.
