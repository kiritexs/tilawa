# Platforms

Tilawa is built and tested on **Windows**. Since 2026-10-16 the project
also has `macos/` and `linux/` folders, and the code runs on all three.
- **Linux** was first run on 2026-10-25, on CachyOS (KDE Plasma,
  Wayland); see the Linux notes below.
- **macOS** was first run on 2026-10-26, on the owner's Mac (macOS 15
  Sequoia), who builds and tests it there.

## What works where

| Feature | Windows | macOS | Linux |
|---|---|---|---|
| Player, word sync, themes, fonts, Arabic UI, hifz, sleep timer, translation | ✓ | ✓ | ✓ |
| Tray icon and menu | ✓ | ✓ (menu bar) | ✓ (needs AppIndicator support, see below) |
| Global hotkeys | ✓ | ✓ | ✓ (X11; limited on Wayland) |
| Start at sign-in | ✓ (registry) | ✓ (LaunchAgent, written by Tilawa) | ✓ (~/.config/autostart) |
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

`TILAWA_TIMINGS_DIR` overrides it everywhere, but only for apps started where the variable is set: on macOS an app opened from Finder or the Dock doesn't see variables set in a terminal (use `launchctl setenv`).

## Windows notes

- **Floating lyrics opened while the window is minimized:** Windows reports
  a minimized window at -32000, -32000, and the player came back there, off
  every screen. It is restored first now (tested 2026-12-23 with the old
  and new window code in a small test app: -32000, -32000 before, its own
  place after).
- **Floating lyrics are out of the taskbar and Alt+Tab.** window_manager
  only takes the taskbar button away; the Alt+Tab part is
  `core/platform/window_switcher.dart` (`WS_EX_TOOLWINDOW`). Tested
  2026-12-27 on a release build, twice in a row: the window has the style
  with the lyrics on and loses it when the player returns.
- **Opening Tilawa again** (Start menu, a shortcut) while it runs brings its
  window up, and out of the floating lyrics: the second launch posts a
  message, and `windows/runner/flutter_window.cpp` tells Dart. Tested
  2026-12-29 on a release build. macOS and Linux stay in the lyrics.
- **A silent update that fails** opens the installed Tilawa again
  (`installer/tilawa.iss`, `DeinitializeSetup`). Tested 2026-12-29 with a
  stand-in app and a file the setup couldn't replace.
- **The tray icon's name** is set before the icon. tray_manager 0.5.3 adds
  an icon without one under uninitialized memory, and Windows keeps the
  first name (`HKCU\Control Panel\NotifyIconSettings`, `InitialTooltip`).
  Tested 2026-12-27: a copy in a new folder is kept as "Tilawa". Entries
  Windows saved before that stay as they were.
- **Quitting** (the tray's Quit) ends the process about 0.1–0.3 s after
  the window goes (tested 2026-12-04: 7 quits, profile and release builds,
  3 to 15 s after start).
  - Before that day's fix in `windows/runner/main.cpp`, every quit
    crashed in `flutter_windows.dll` as the window was torn down (an
    access violation in a window callback, Application log event 1000),
    and Windows Error Reporting kept the process alive about 11–12 s
    more. The window was already hidden, so it looked closed; an update's
    setup, which waits for Tilawa to end, waited too.
  - The owner's PC has those crash records from 2026-11-14, the day of
    the move to Flutter 3.50, on (1.0.0 included), and none in the month
    before.
  - The fix destroys the window explicitly when the message loop ends, the
    way closing it does, instead of leaving it to the destructors (with
    them, quits still crashed, also with COM uninitialized afterwards).

## macOS notes

Reviewed in code on 2026-10-25, run since 2026-10-26. How to build and
ship: [setup.md](setup.md#macos).

- **Not sandboxed.** Tilawa ships as a `.dmg`, not through the App
  Store, and the sandbox would block starting at login and reading the
  STT timings folder. The network-client permission is declared in both
  entitlement files.
- **Hardened runtime, no microphone.** Release builds use the hardened
  runtime with audio input off (`Release.entitlements`). Without it macOS
  asked for the microphone on the owner's Mac (2026-10-27): libmpv's
  CoreAudio output opens the output device, and macOS asks whenever an
  app opens a device that also has an input (a headset, some built-in
  audio), even only to play. Tilawa never records.
- **Closing the window keeps Tilawa running** in the menu bar. Clicking
  the Dock icon brings the player's window back (`AppDelegate.swift`).
  Hiding it gives focus back to the app you were in.
- **No native full screen** (`toggleFullScreen` does nothing): it would
  move the window, and so the floating lyrics, into a Space of its own.
- **The window starts hidden** until Dart shows it
  (`MainFlutterWindow.swift`, window_manager's `hiddenWindowAtLaunch`),
  so a start at sign-in stays in the menu bar.
- **Start at sign-in** is a LaunchAgent Tilawa writes itself
  (`~/Library/LaunchAgents/com.kiritex.tilawa.plist`, opening the app
  with `--autostart`); launch_at_startup has no native side on macOS.
  - It refuses to register while Tilawa runs from the disk image or a
    quarantined download (the path would vanish).
  - Turning it off in System Settings → General → Login Items isn't
    reflected in Tilawa's switch.
- **Floating lyrics:**
  - see-through (the Flutter view's background is clear);
  - on every Space and over other apps' full screen. macOS only allows
    that for an app without a Dock icon, so Tilawa's Dock icon is hidden
    while the lyrics are on and comes back when they're off (after about
    two seconds: Electron's workaround for a macOS Dock bug, in
    `MainFlutterWindow.swift`). They sit at the screen-saver level, as
    Apple advises for this: the usual floating level is below a
    full-screen app, so they also cover other apps' menus;
  - they blink when switching Spaces: macOS hides them for the slide and
    shows them on the new Space (accepted by the owner);
  - shown without taking focus (a `tilawa/window` channel in
    `MainFlutterWindow.swift`; window_manager's `show` always activates
    the app);
  - their toolbar appears on hover even when another app is active.
- **Menu bar:** a click opens the menu, as on every Mac. Shortcuts read
  ⌃⌥⇧⌘.
- **Global hotkeys** (Carbon) need no Accessibility permission.
  - Play/Pause defaults to ⌃⌥P, not ⌃⌥Space, which is macOS's "next
    input source" shortcut when two keyboard layouts are on (typical
    with Arabic + English).
  - Chords using only ⌥ and/or ⇧ may be refused by macOS 15.0–15.1.
- **Media keys and Control Center:** the `NowPlaying` class in
  `MainFlutterWindow.swift` (MediaPlayer framework) talks to Dart on the
  `tilawa/now_playing` channel.
- **Quitting** with ⌘Q, Dock → Quit or logging out saves what the menu's
  Quit saves (an `AppLifecycleListener` in `DesktopWiring`).
- **Not done yet:**
  - the menu-bar icon is the full-colour app tile; a monochrome
    "template" image would adapt to light and dark menu bars;
  - Control Center shows title and reciter, not progress;
  - `hotkey_manager_macos` force-unwraps the key code, so a saved
    shortcut on a key it doesn't know (some ISO/JIS keys) would crash at
    launch (not reproduced);
  - the GPU use is higher than on Windows for the same app (see "Cheap
    frames" in architecture/01-architecture.md for what was done).

## Linux notes

First run on CachyOS (KDE Plasma, Wayland) on 2026-10-25; reviewed the
same day. Packages to build and to run, per distro, and installing:
[setup.md](setup.md#linux).

- **Without libmpv** the app shows a "couldn't start" window naming the
  package, rather than running invisibly.
- **Crashes with a LuaJIT libmpv (Flutter 3.50):** on CachyOS with mpv
  0.42.0 and luajit 2.1 (installed 2026-12-04), Tilawa crashed 17 times in
  one 10-minute run (2026-12-05), often right after starting: SIGSEGV in
  mpv's Lua thread `lua/stats`, inside `_Unwind_RaiseException` from
  `libflutter_linux_gtk.so`.
  - Read from the libraries: Flutter 3.50's engine exports
    `_Unwind_RaiseException`, `_Unwind_Resume` and
    `_Unwind_DeleteException`; LuaJIT needs those and `_Unwind_GetCFA`,
    which only libgcc_s has, so one error ran through two unwinders.
    Tracked as flutter/flutter#196402.
  - `linux/runner/CMakeLists.txt` now links libgcc_s ahead of the engine,
    so the whole unwinder comes from libgcc_s. Tried on the same PC the
    same day: no SIGSEGV in a full update test run of 14 starts
    ([update-tests.md](update-tests.md#linux-2026-12-05)).
- **Quit can abort in Flutter's renderer (Flutter 3.50):** Tilawa aborted
  3 times while quitting in one update test run on CachyOS (2026-12-05):
  `g_mutex_clear` called from `libflutter_linux_gtk.so` while GTK
  disposed the window. Flutter reports the same abort for the same engine
  as flutter/flutter#196679 (open). Quit on Linux now saves everything,
  then ends the process with `_exit` instead of closing the window
  (`core/platform/process_exit.dart`). On GitHub's Ubuntu 24.04
  (2026-12-05) every update quit this way and the new version started,
  with no crash; not run on CachyOS since.
- **Same Flutter on every machine:** see [setup.md](setup.md#on-every-machine).
- **X11 by default.** The runner sets `GDK_BACKEND=x11,wayland` when an X
  display exists (XWayland included), because Wayland doesn't let an app
  position its own windows, keep them above others or grab keys.
  - A `GDK_BACKEND` you set wins. `GDK_BACKEND=wayland` gives sharper
    text at fractional scaling (e.g. 150%), but loses those features.
  - Under XWayland at fractional scaling, KDE either upscales the window
    (slightly blurry) or leaves it at 100% (small), depending on
    System Settings → Display → "Legacy applications (X11)".
- **Global hotkeys.**
  - On X11 they're system-wide.
  - Under XWayland they only fire while an X11 window has focus, unless
    KDE's "Legacy X11 App Support" (System Settings → Application
    Permissions) lets X11 apps read those keys. The proper fix is the
    desktop portal's GlobalShortcuts API (not done yet).
  - On native Wayland they work only inside Tilawa's window.
  - Chords on Space or Tab are in-window only on Linux: hotkey_manager
    asks for the keypad keysym, which no layout sends. (That's one reason
    Play/Pause defaults to Ctrl+Alt+P; settings saved before keep
    Ctrl+Alt+Space, and Settings → Shortcuts → Reset gives the new one.)
  - KDE uses Ctrl+Alt+L to lock the screen, the same chord as the
    floating lyrics' default. Change one of them.
  - **Show/hide** (Ctrl+Alt+Q by default) only checks whether the window
    is visible: shown means hide, hidden means show. Elsewhere it also
    asks whether the window is focused, so a buried window comes to the
    front instead of hiding. On Linux that check read "not focused" for
    a window in front, and the hotkey did nothing (2026-11-29). The
    chain, in the source: keybinder grabs the key with `XGrabKey` and
    calls on key-down (libkeybinder `bind.c`); X11 sends the focused
    window a FocusOut with mode Grab when a key grab activates; GTK 3
    then sets the window unfocused ("We pretend that the focus moves to
    the grab window", `gdkdevicemanager-core-x11.c`); window_manager's
    `isFocused` is `gtk_window_is_active`. Tested with the v1.0.0 Linux
    tarball (2026-11-29): the hotkey hides a window in front and shows
    it again.
- **The tray** needs AppIndicator support. KDE, Cinnamon, XFCE and
  Ubuntu's GNOME have it. Stock GNOME needs the "AppIndicator and
  KStatusNotifierItem Support" extension, or the icon won't show.
  - Any click on the icon opens the menu. The plugin doesn't report
    clicks, so there's no left-click show/hide.
  - The menu's list of screens is rebuilt when a monitor is plugged in or
    removed.
- **The window** has no system frame: Tilawa draws its own title bar and
  rounded edge. Thin grips along the edges resize it
  (`presentation/widgets/common/resize_grips.dart`).
- **Floating lyrics.**
  - The plate is see-through only where a compositor runs (all modern
    desktops). The runner gives the window an RGBA visual for this
    (`linux/runner/my_application.cc`). Without one, the see-through
    parts are black.
  - window_manager can't make a Linux window ignore the mouse, so
    "locked" lyrics stop moving but don't let clicks through. The lock
    tooltip says "Lock in place" there.
  - Window shadows can't be turned off; those calls are skipped.
  - Opening them takes keyboard focus on Linux (window_manager ignores
    "show without focus" there).
- **Single instance:** release builds are a unique GApplication, so a
  second launch brings the first window forward. Debug builds aren't, so
  `flutter run` works while the installed Tilawa sits in the tray.
- **Start at sign-in** writes `$XDG_CONFIG_HOME/autostart/Tilawa.desktop`
  (Tilawa's own code, not launch_at_startup's). An entry switched off by
  the desktop's settings (`Hidden=true`) counts as off and is left alone.
- **Installing:** `install.sh` copies beside the old install and swaps it
  in, so updating while Tilawa runs is safe. The launcher is
  `com.kiritex.tilawa.desktop`, named after the app id, which KDE uses to
  match the window to it.
- **Media keys:** Tilawa registers as an MPRIS player
  (`org.mpris.MediaPlayer2.tilawa`) on the session bus. It's pure Dart (the
  `dbus` package), and works with the desktop's media applet, the media
  keys and `playerctl`. The applet's "raise" brings the window up. The
  audio stream is named "Tilawa" in the volume mixer.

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
