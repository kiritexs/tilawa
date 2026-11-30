# Setup: building, installing and shipping Tilawa

Everything needed to build Tilawa from source, make the installers, and
install them, on Windows, macOS and Linux. What the app then does
differently on each system is in [platforms.md](platforms.md). The STT
timing tool has its own setup: [tool/stt/README.md](../tool/stt/README.md).

## On every machine

- **Flutter 3.50.0**, the same release everywhere (3.47 at least: since
  then the widgets come from the standalone `material_ui` package).
  `pubspec.lock` records packages that come with the SDK (`meta`,
  `test_api`, `vector_math`…), so a different Flutter on another machine
  rewrites them. With a git checkout of Flutter:
  `cd <flutter> && git checkout 3.50.0`.
  - **A machine still on an older Flutter** (the project used 3.44.8
    until 2026-11-14) stops at `flutter pub get` with "The current Dart
    SDK version is 3.11… version solving failed": `material_ui` needs
    Dart 3.13. Update Flutter, then run `flutter pub get` again.
- After cloning or pulling:
  ```bash
  flutter pub get
  ```
  It also regenerates the interface strings (`flutter gen-l10n`, from
  `lib/presentation/l10n/app_*.arb`). There is no other code generation.
- Before committing:
  ```bash
  flutter analyze
  flutter test
  ```
  `flutter test` includes `test/architecture_test.dart`, which checks the
  layer rules.
- **Version:** `version:` in `pubspec.yaml`. Every installer takes its
  version from there.
- **Output:** every installer lands in `installer/Output/` (git-ignored).

| System | Command | Output |
|---|---|---|
| Windows | `powershell -ExecutionPolicy Bypass -File installer\build.ps1` | `Tilawa-Setup-<version>.exe` |
| macOS | `bash installer/build_macos.sh` | `Tilawa-<version>.dmg` |
| Linux | `bash installer/build_linux.sh` | `tilawa-<version>-linux-<x64\|arm64>.tar.gz` |

Each system's installer is built on that system, by hand or by the
release workflow below.

## Releases (GitHub Actions)

`.github/workflows/release.yml` builds the installers for a release. It
runs only when started by hand, for the systems ticked; pushing a tag
starts nothing.

1. Set `version:` in `pubspec.yaml` (e.g. `1.0.1+2`), commit, push.
2. Tag and push the tag:
   ```bash
   git tag v1.0.1
   git push origin v1.0.1
   ```
3. On GitHub: Actions → Release → **Run workflow**. Type the tag and tick
   Windows, macOS and/or Linux (all three are ticked by default).
4. The workflow checks that the tag exists and matches pubspec's version
   (otherwise it stops), then on GitHub's machines for the ticked systems
   runs `flutter analyze`, `flutter test` and each system's build script
   above.
5. It creates a **draft** GitHub Release with the installers built and
   `SHA256SUMS.txt`. Check it.
6. Sign the draft on the owner's computer (the private key never goes to
   CI). In this repo, with the GitHub CLI signed in, for the files the
   draft has:
   ```powershell
   dart run app_self_update:sign sign-github --key <path to main.key> `
     --app tilawa --repo kiritexs/tilawa --tag v1.0.1 `
     --file windows-x64=Tilawa-Setup-1.0.1.2.exe `
     --file macos-universal=Tilawa-1.0.1.dmg `
     --file linux-x64=tilawa-1.0.1-linux-x64.tar.gz
   ```
   It asks for the key's passphrase, signs each file and uploads
   `release.json` to the draft; it refuses a release already published.
   (Not yet run against GitHub: the 2026-11-30 trial signed with `sign`
   and served the release locally.)
7. Publish the draft on GitHub by hand. The app's updater
   ([ui/02-features.md](ui/02-features.md#updates)) offers a release only
   on the systems its `release.json` has a signed file for; a release
   without `release.json` is offered nowhere.

A fix for one system can be released for that system alone: Windows and
macOS users are not offered a Linux-only release.

### Signing keys

- Tilawa trusts the public keys (base64) listed in
  `lib/core/platform/release_keys.dart`: a main key and a backup. The
  list is empty until the owner makes them; with no key, no update is
  offered.
- Making one: `dart run app_self_update:sign new-key --key <file>` (asks
  for a passphrase, twice; writes the key encrypted with it), then
  `dart run app_self_update:sign public-key --key <file>` prints the
  public key for `release_keys.dart`. A key file is useless without its
  passphrase; neither belongs in this repository or in CI.
- Where there's no terminal, the passphrase is read from
  `APP_SELF_UPDATE_KEY_PASSPHRASE`.

### Testing an update

A test build points the updater at a local server instead of GitHub and
trusts an extra key, so a real install can update without publishing
anything (as on 2026-11-30, [ui/02-features.md](ui/02-features.md#updates)):

- Build with `flutter build windows --release --build-name=<v>
  --build-number=<n> --dart-define=TILAWA_UPDATE_TEST_SERVER=http://127.0.0.1:<port>
  --dart-define=TILAWA_UPDATE_TEST_KEYS=<public key>`, then the installer
  as in "Build the installer". Every updater request then goes to the
  server with the host as the first path segment:
  `/api.github.com/repos/kiritexs/tilawa/releases` (GitHub's release list
  JSON) and `/github.com/kiritexs/tilawa/releases/download/<tag>/<file>`
  (the installer and `release.json`, made with
  `dart run app_self_update:sign sign`). Downloads resume only if the
  server answers HTTP Range requests.
- Such a build writes `update-test-log.txt` to `%APPDATA%\Kiritex\Tilawa`,
  and started with `--update-test-now` it checks and updates at once, with
  no clicks. A release build has neither: both depend on the server
  define.
- The trial install replaces the installed Tilawa and uses its settings
  folder: back both up first and put them back after.

- The macOS `.dmg` is unsigned, as on the owner's Mac (see "Free or
  signed" below).
- The Windows build is obfuscated; its symbols are the workflow artifact
  `symbols-windows-<version>`, kept 90 days and never part of the
  release. Download them from the run and keep them with the version:
  in this repo, `release-symbols/v<version>/` (git-ignored). Then delete
  the artifact from the run: the repository is public, so anyone signed
  in to GitHub can download a run's artifacts.
- Flutter's version is pinned in the workflow (`FLUTTER_VERSION`); keep
  it in step with the version the project uses.

## Windows

### Tools, once

- **Flutter**, with Visual Studio's "Desktop development with C++"
  workload.
- **Rust:** the media-controls package (`smtc_windows`) compiles Rust
  during the build and puts its DLL next to `tilawa.exe`. Nothing is done
  by hand, but the toolchain must be there:
  ```powershell
  winget install Rustlang.Rustup
  rustup default stable
  ```
  Open a new terminal afterwards so `cargo` is on the PATH. The first
  build after a clean takes a few extra minutes for the Rust part.
- **Inno Setup 6**, for the installer only:
  ```powershell
  winget install JRSoftware.InnoSetup
  ```

### Run from source

```powershell
flutter run -d windows
```

### Build the installer

```powershell
powershell -ExecutionPolicy Bypass -File installer\build.ps1
```

It builds the release app obfuscated (`--obfuscate`) and runs Inno Setup
on `installer\tilawa.iss`.

Obfuscation replaces the class and function names in the compiled Dart
code (`data\app.so`); it leaves assets and strings as they are. The map
back to the real names goes to
`installer\Output\symbols-<version>\app.windows-x64.symbols`, which is not
in the installer. Stack traces from an obfuscated build are unreadable
without the symbols of that exact build:

```powershell
flutter symbolize -i trace.txt -d installer\Output\symbols-<version>\app.windows-x64.symbols
```

Keep the symbols folder of every version handed out. Settings are stored
by enum value names, which obfuscation keeps (checked in a 1.0.0+1
build).

The installer:
- installs per user only, with no admin prompt, to
  `%LOCALAPPDATA%\Programs\Tilawa` (the updater updates only such an
  install);
- has an English or Arabic wizard, with the licence page;
- adds a Start-menu entry; a desktop icon and "Start with Windows" are
  optional;
- before upgrading a running Tilawa:
  - with its wizard, asks the person to quit Tilawa from its tray icon,
    with OK (asked again while Tilawa still runs) or Cancel (the setup
    ends, nothing changed). Tilawa's close button only hides it to the
    tray, so Windows can't close it;
  - silent (`/VERYSILENT`), Windows closes it: tested 2026-11-30 with
    Tilawa in the tray, the setup took 35 s (its wait, then Tilawa was
    ended) and finished;
  - with `/UPDATE` (the updater), waits up to 30 s for Tilawa to quit by
    itself, then reopens it when done, unless `/NORELAUNCH` is given;
- stops Tilawa before uninstalling, and removes the startup entry.

The installer script is saved as UTF-8 with a byte-order mark, for its
Arabic message (tested: it shows correctly).

The `AppId` GUID in `tilawa.iss` must never change, or Windows treats a
new version as a different app.

## macOS

Mac builds are made on the owner's Mac (macOS 15 Sequoia), or, for a
release, by the release workflow on GitHub's macOS 15 machines (unsigned;
owner's decision, 2026-11-28). Nothing else runs on a remote machine
without asking first.

### Tools, once

- **Xcode** (from the App Store), opened once to accept its licence.
- **CocoaPods:** `brew install cocoapods` (or `sudo gem install
  cocoapods`).
- **Flutter 3.50.0.** Rust isn't needed: the media-controls package is
  Windows-only.

### Run from source

```bash
flutter run -d macos
```

### Build the .dmg

```bash
git pull && flutter pub get && bash installer/build_macos.sh
```

The .dmg runs on both Apple Silicon and Intel. Release builds use the
hardened runtime with audio input off, so macOS doesn't ask for the
microphone (`macos/Runner/Release.entitlements` says why).

### Free (the current choice) or signed

| | Free (ad-hoc signed) | Signed + notarized |
|---|---|---|
| Cost | nothing | Apple Developer Program, $99/year |
| First open on macOS 15+ | blocked: the dialog offers only "Move to Trash" / "Done", and the user must click **Open Anyway** in System Settings → Privacy & Security within about an hour. Right-click → Open no longer works (removed in macOS 15). | opens normally |
| Homebrew | not accepted in `homebrew/cask` (unsigned casks were disabled on 2026-09-01); only a personal tap | accepted once the app is notable enough, if the download URL is public |

**Decision (owner, 2026-10-25): free.** Without signing settings the
script leaves the app ad-hoc signed and puts `How to open Tilawa.txt`
(English and Arabic, from `installer/macos/`) next to it in the .dmg.
The README has the same steps; put them on the download page too, since
"Move to Trash" otherwise looks like a broken app.

### Signing and notarizing (the paid route, ready but unused)

Once, with a paid Apple Developer account:

1. **Certificate.** Xcode → Settings → Accounts: sign in, then Manage
   Certificates → **+** → *Developer ID Application*. It lands in the
   login keychain. `security find-identity -v -p codesigning` shows its
   full name: `Developer ID Application: <Name> (<TEAMID>)`.
2. **Notarization credentials**, stored in the keychain as a profile.
   Use an app-specific password from appleid.apple.com:
   ```bash
   xcrun notarytool store-credentials tilawa --apple-id <email> --team-id <TEAMID>
   ```

Then each release:

```bash
MACOS_SIGN_IDENTITY="Developer ID Application: <Name> (<TEAMID>)" NOTARY_PROFILE=tilawa bash installer/build_macos.sh
```

The script then signs the bundled frameworks inside-out and then the
app (hardened runtime, secure timestamp, never `--deep`), signs the
.dmg, notarizes it and staples the ticket. An App Store Connect API key
works instead of a profile (`NOTARY_KEY_PATH`, `NOTARY_KEY_ID`,
`NOTARY_ISSUER`; see the script's header).

If notarization is rejected, `xcrun notarytool log <submission id>
--keychain-profile tilawa` says why; usually a library left unsigned.
`Release.entitlements` turns library validation off for the free
(ad-hoc) builds; once every release is signed with our identity, that
can go.

### Installing (what users do)

1. Open the .dmg, drag Tilawa to Applications and open it. macOS refuses,
   offering "Move to Trash" or "Done": choose **Done**.
2. System Settings → Privacy & Security, scroll to Security, click
   **Open Anyway** next to Tilawa, and enter the password.

Start at login only works from Applications, not from the disk image.

### When testing a new build

- **The Dock still shows an old icon:** macOS caches it.
  ```bash
  killall Dock
  ```
- **See the microphone prompt again** (to check it's gone): reset the
  earlier answer.
  ```bash
  tccutil reset Microphone com.kiritex.tilawa
  ```

## Linux

First run on CachyOS (KDE Plasma, Wayland).

### Tools, once

To build:

```bash
# Arch / CachyOS
sudo pacman -S clang cmake ninja pkgconf gtk3 mpv libayatana-appindicator libkeybinder3
# Debian / Ubuntu
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev libmpv-dev libayatana-appindicator3-dev libkeybinder-3.0-dev
```

To run an installed Tilawa (what users need):

```bash
# Arch / CachyOS
sudo pacman -S mpv libayatana-appindicator libkeybinder3
# Debian / Ubuntu
sudo apt install libmpv2 libayatana-appindicator3-1 libkeybinder-3.0-0
# Fedora
sudo dnf install mpv-libs libayatana-appindicator-gtk3 keybinder3
```

Stock GNOME also needs the "AppIndicator and KStatusNotifierItem Support"
extension for the tray icon.

### Run from source

```bash
flutter run -d linux
```

Debug builds aren't single-instance, so this works while an installed
Tilawa sits in the tray.

### Build the tarball

```bash
bash installer/build_linux.sh
```

The tarball holds the app, `install.sh`, the launcher, the licence and
the third-party notices.

### Installing (what users do)

```bash
tar xf tilawa-<version>-linux-x64.tar.gz
cd tilawa-<version>-linux-x64
./install.sh
```

- Installs for the current user, with no root, to
  `~/.local/share/tilawa/app`, plus a `com.kiritex.tilawa.desktop`
  launcher.
- Safe while Tilawa runs: it installs beside the old copy and swaps.
- Warns about missing runtime libraries.
- `./install.sh --remove` uninstalls; settings and timings stay in
  `~/.local/share/tilawa`.
