# Shipping Tilawa for macOS

Written 2026-10-25 from Apple's and Homebrew's documentation. Mac builds
are made and tested by the owner on their own Mac (a Hackintosh). The app
was first run there on 2026-10-26 (macOS 15 Sequoia).

## The two ways to ship

| | Free (ad-hoc signed) | Signed + notarized |
|---|---|---|
| Cost | nothing | Apple Developer Program, $99/year |
| First open on macOS 15+ | blocked. The dialog offers only "Move to Trash" / "Done". The user must go to System Settings → Privacy & Security → **Open Anyway** within about an hour, then enter their password. Right-click → Open no longer works (removed in macOS 15). | opens normally |
| Homebrew | not accepted in `homebrew/cask` (unsigned casks were disabled on 2026-09-01); only a personal tap, and users still hit Open Anyway | accepted once the app is notable enough, if the download URL is public |

**Decision (owner, 2026-10-25): free.**
- Unsigned builds carry `How to open Tilawa.txt` in the .dmg, next to the
  app, in English and Arabic (`installer/macos/`).
- The README's macOS section has the same two steps. Put them on the
  download page too: "Move to Trash" otherwise looks like a broken app.
- The paid route below stays ready: setting two environment variables is
  all it takes.

## Building

On a Mac with Xcode, CocoaPods and Flutter 3.44.8 (the version used on
Windows too, so `pubspec.lock` stays the same):

```bash
flutter pub get
bash installer/build_macos.sh
```

The output is `installer/Output/Tilawa-<version>.dmg`, for both Apple
Silicon and Intel. Without signing settings it stays ad-hoc signed and
gets the how-to-open note.

## Signing and notarizing (the paid route)

Once, with a paid Apple Developer account:

1. **Certificate.** In Xcode → Settings → Accounts, sign in, then Manage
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
MACOS_SIGN_IDENTITY="Developer ID Application: <Name> (<TEAMID>)" \
NOTARY_PROFILE=tilawa bash installer/build_macos.sh
```

The script then:
- signs the bundled frameworks inside-out and then the app, with the
  hardened runtime and a secure timestamp (never `--deep`);
- builds the .dmg and signs it;
- notarizes and staples it.

It can also use an App Store Connect API key instead of a profile
(`NOTARY_KEY_PATH`, `NOTARY_KEY_ID`, `NOTARY_ISSUER`); see the script's
header.

**If notarization is rejected,** `xcrun notarytool log <submission id>
--keychain-profile tilawa` says why. Usually it's a library left
unsigned. `Release.entitlements` turns off library validation for the
free (ad-hoc) builds; once every release is signed with our identity it
can be removed.

## What the app does on macOS

- **Not sandboxed.** That is allowed outside the App Store, and needed:
  the sandbox would block the LaunchAgent and the STT timings folder.
- **Hardened runtime** in release builds, signed or not, with audio
  input turned off (`Release.entitlements`). Without it macOS asked for
  the microphone on the owner's Mac (2026-10-27): libmpv's CoreAudio
  output opens the output device, and macOS asks whenever an app opens a
  device that also has an input (a headset, some built-in audio), even
  only to play. Tilawa never records.
- **Start at login:** a LaunchAgent at
  `~/Library/LaunchAgents/com.kiritex.tilawa.plist`. It opens the app
  with `--autostart`, so it stays in the menu bar.
  - It refuses to register while Tilawa runs from the disk image or a
    quarantined download (the path would vanish). Move it to
    Applications first.
  - Turning it off in System Settings → General → Login Items ("Allow in
    the Background") isn't reflected in Tilawa's switch.
- **Floating lyrics:**
  - see-through: the Flutter view is clear, and the window is never made
    opaque;
  - on every Space and over other apps' full screen. macOS only allows
    that for an app without a Dock icon, so Tilawa's Dock icon is hidden
    while the lyrics are on and comes back when they're off;
  - shown without taking focus;
  - their toolbar appears on hover even when another app is active.
- **Menu bar:** a click opens the menu (the Mac convention). Shortcuts
  read ⌃⌥⇧⌘.
- **Global hotkeys** (Carbon) need no Accessibility permission.
  - Play/Pause defaults to ⌃⌥P, not ⌃⌥Space, which is macOS's "next
    input source" shortcut when two keyboard layouts are on (typical
    with Arabic + English).
  - Chords using only ⌥ and/or ⇧ may be refused by macOS 15.0–15.1.
- **Quitting** with ⌘Q, Dock → Quit or logging out saves the settings and
  the lyrics' position, as the menu's Quit does.

## Not done yet

- **Menu-bar icon:** it's the full-colour app tile. A monochrome
  "template" image would adapt to light and dark menu bars; it needs an
  icon drawn for it.
- **Control Center:** shows title and reciter, not progress (no elapsed
  time or duration is sent).
- **Hotkey crash risk:** `hotkey_manager_macos` force-unwraps the key
  code, so a saved shortcut on a key it doesn't know (some ISO/JIS keys)
  would crash at launch. Not reproduced.
- **Floating lyrics blink when switching Spaces:** macOS hides them for
  the slide and shows them on the new Space. Accepted by the owner.
- **A first run on the Mac,** with the checklist in `platforms.md`.
