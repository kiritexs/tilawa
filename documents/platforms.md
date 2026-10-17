# Platforms

Tilawa is built and tested on **Windows**. Since 2026-10-16 the project
also has `macos/` and `linux/` folders, and the code runs on all three.
**Neither the macOS nor the Linux build has been run yet**: no Mac or
Linux machine was available. Treat them as ready-to-try, not ready to
ship.

## What works where

| Feature | Windows | macOS | Linux |
|---|---|---|---|
| Player, word sync, themes, fonts, Arabic UI, hifz, sleep timer, translation | ✓ | ✓ | ✓ |
| Tray icon and menu | ✓ | ✓ (menu bar) | ✓ (needs AppIndicator support, see below) |
| Global hotkeys | ✓ | ✓ | ✓ (X11; limited on Wayland) |
| Start at sign-in | ✓ (registry) | ✓ (LaunchAgent) | ✓ (~/.config/autostart) |
| Floating lyrics | ✓ | ✓ (no corner resize grip) | partly (see below) |
| Choosing the monitor for floating lyrics | ✓ | ✓ | ✓ |
| Media keys / system media controls | ✓ (SMTC) | ✓ (Now Playing) | ✓ (MPRIS) |
| Single instance | ✓ | ✓ (macOS default) | ✓ (GApplication) |
| Installer | `installer\build.ps1` (Inno Setup) | `installer/build_macos.sh` (.dmg) | `installer/build_linux.sh` (tarball + `install.sh`) |

### Where timings made with the STT tool go

`tool/stt/align.py` writes there, and the app reads from there:

| Windows | macOS | Linux |
|---|---|---|
| `%APPDATA%\Tilawa\timings` | `~/Library/Application Support/Tilawa/timings` | `~/.local/share/tilawa/timings` |

`TILAWA_TIMINGS_DIR` overrides it everywhere.

## macOS notes

- **Not sandboxed.** Tilawa is meant to be distributed as a `.dmg`, not
  through the App Store, and the sandbox would block starting at login
  and reading the STT timings folder. The network-client permission is
  declared in both entitlement files.
- **Signing.** `build_macos.sh` makes an unsigned `.dmg`; Macs warn on
  first open (right-click → Open). Shipping it needs an Apple Developer
  ID ($99/year) and notarization; the commands are in the script's
  header.
- **Closing the window keeps Tilawa running** in the menu bar; clicking
  the Dock icon brings the window back (`AppDelegate.swift`).
- **The window starts hidden** until Dart shows it
  (`MainFlutterWindow.swift`, window_manager's `hiddenWindowAtLaunch`),
  so a start at sign-in stays in the menu bar.
- **Media keys and Control Center:** the `NowPlaying` class in
  `MainFlutterWindow.swift` (MediaPlayer framework) talks to Dart on the
  `tilawa/now_playing` channel.

## Linux notes

- **Packages.**
  - To build (Debian/Ubuntu names): `clang cmake ninja-build pkg-config
    libgtk-3-dev libmpv-dev libayatana-appindicator3-dev
    libkeybinder-3.0-dev`.
  - To run: `libmpv2 libayatana-appindicator3-1 libkeybinder-3.0-0`.
- **The tray** needs AppIndicator support. KDE, Cinnamon, XFCE and
  Ubuntu's GNOME have it. Stock GNOME needs the "AppIndicator and
  KStatusNotifierItem Support" extension, or the icon won't show.
- **Floating lyrics.**
  - The plate is see-through only where a compositor runs (all modern
    desktops). The runner gives the window an RGBA visual for this
    (`linux/runner/my_application.cc`).
  - window_manager can't make a Linux window ignore the mouse, so
    "locked" lyrics stop moving but don't let clicks through. The lock
    tooltip says "Lock in place" there.
  - Window shadows can't be turned off; those calls are skipped.
- **Wayland** limits what any app may do. Global hotkeys and moving
  windows by code may not work, and running under XWayland
  (`GDK_BACKEND=x11`) restores them.
- **Single instance:** the runner is a unique GApplication, so a second
  launch brings the first window forward.
- **Media keys:** Tilawa registers as an MPRIS player
  (`org.mpris.MediaPlayer2.tilawa`) on the session bus. It's pure Dart (the
  `dbus` package), and works with the desktop's media applet, the media
  keys and `playerctl`.

## What the code does per platform

- `WindowService`:
  - Per-screen coordinate scaling applies on Windows only (`_sharedScale`);
    macOS and Linux already use one coordinate space for all screens.
  - Calls a platform lacks are skipped (`_optional`).
  - `canClickThrough` and `canResizeFromCorner` tell the UI what's
    possible.
- `TrayService`: an `.ico` on Windows, a 64 px PNG
  (`assets/tray_icon.png`) elsewhere.
- `MediaControlsService`: one backend per system in `core/platform/media/`
  (SMTC, Now Playing, MPRIS).
- `StartupService`: the executable path is quoted on Windows only.
- `bootstrap.dart` `userTimingsDir`: the per-platform timings folder.
