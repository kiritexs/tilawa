# Shipping Tilawa for macOS

Written 2026-10-25 from Apple's, GitHub's and Homebrew's documentation.
There is no Mac in the project, so every Mac build comes from GitHub
Actions (`.github/workflows/macos.yml`), and nothing here has run on a
real Mac yet.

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
- The paid route below stays ready: adding the secrets is all it takes.

## Building (either way)

1. GitHub → Actions → **macOS build** → Run workflow.
2. Download the `Tilawa-macos` artifact; it holds `Tilawa-<version>.dmg`
   (arm64 + x86_64).

**Minutes:** macOS runners cost about 10× Linux minutes. The Free plan's
2,000 included minutes go about 200 minutes on a Mac, and one build is
roughly 10–15 minutes. That's why the workflow only runs on demand. A
public repository's runs are free.

## Signing and notarizing, without a Mac

Once, with a paid Apple Developer account (the account holder does this):

1. **Certificate.** Make a key and a request with OpenSSL (Git Bash or
   WSL is fine):
   ```bash
   openssl genrsa -out tilawa.key 2048
   openssl req -new -key tilawa.key -out tilawa.csr -subj "/CN=Kiritex"
   ```
   developer.apple.com → Certificates → **+** → *Developer ID
   Application* → upload `tilawa.csr` → download the `.cer`. Then:
   ```bash
   openssl x509 -in developerID_application.cer -inform DER -out tilawa.pem
   openssl pkcs12 -export -legacy -out tilawa.p12 -inkey tilawa.key -in tilawa.pem
   ```
   (`-legacy`: macOS's keychain can't read OpenSSL 3's default .p12
   encryption.) Keep `tilawa.key` and the `.p12` private; they sign as
   you.
2. **Notarization key.** App Store Connect → Users and Access →
   Integrations → App Store Connect API → generate a key (Developer role).
   Note its key id and the issuer id, and download `AuthKey_XXXX.p8`
   (downloadable once).
3. **Repository secrets** (Settings → Secrets and variables → Actions):

   | Secret | Value |
   |---|---|
   | `MACOS_CERTIFICATE_P12` | `base64 -w0 tilawa.p12` |
   | `MACOS_CERTIFICATE_PASSWORD` | the .p12 password |
   | `MACOS_SIGN_IDENTITY` | `Developer ID Application: <Name> (<TEAMID>)` |
   | `NOTARY_KEY_P8` | `base64 -w0 AuthKey_XXXX.p8` |
   | `NOTARY_KEY_ID` | the key id |
   | `NOTARY_ISSUER` | the issuer id |

With those set, the same workflow:
- signs the frameworks inside-out and then the app, with the hardened
  runtime and a secure timestamp (never `--deep`);
- builds the .dmg and signs it;
- notarizes and staples the .dmg.

The steps are in `installer/build_macos.sh`.

**If notarization is rejected,** the job log shows a submission id. On a
Mac, `xcrun notarytool log <id> --key … --key-id … --issuer …` says why.
Usually it's a library left unsigned. If the signed app won't load
libmpv ("different Team ID"), add
`com.apple.security.cs.disable-library-validation` to
`macos/Runner/Release.entitlements`. That should not be needed, since
every bundled framework is re-signed with our identity.

## What the app does on macOS (checked in code, not yet on a Mac)

- **Not sandboxed.** That is allowed outside the App Store, and needed:
  the sandbox would block the LaunchAgent and the STT timings folder.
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
  - on every Space and over full-screen apps;
  - shown without taking focus;
  - their toolbar appears on hover even when another app is active.
- **Menu bar:** a click opens the menu (the Mac convention). Shortcuts
  read ⌃⌥⇧⌘.
- **Global hotkeys** (Carbon) need no Accessibility permission.
  - Play/Pause defaults to ⌃⌥P, not ⌃⌥Space, which is macOS's "next
    input source" shortcut when two keyboard layouts are on (typical with
    Arabic + English).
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
- **A first run on a real Mac**, with the checklist in `platforms.md`.
