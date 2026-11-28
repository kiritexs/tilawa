# Features added 2026-10-15

The owner asked for all six recommended features. Nothing here has been
run yet: tests cover the logic, and the rest needs a check in a real
build.

## Memorisation (hifz)

The graduation-cap button in the footer (left, next to repeat) opens the
**Memorise** panel. It works in the current surah:

| Option | Range |
|---|---|
| From verse / To verse | any verses of the surah |
| Hear each verse | 1–20 times |
| Go through the range | 1–20 times, or ∞ (until stopped) |
| After each hearing | Continue · Short pause (3 s) · Pause to recite |

- **Pause to recite** waits about as long as the verse (×1.1, plus 1 s)
  so the listener can say it back. While waiting, the stage shows "Your
  turn: recite verse N"; pressing play continues sooner.
- **While practising**, a pill above the verse shows the range, the
  hearing and the pass, with a stop button.
- **Next/previous verse and clicking a word** move the practice when the
  target is inside the range, and stop it when it's outside. Seeking out
  of the range, changing surah, or a recording that turns out to be audio
  only also stop it.
- **Repeat (verse/surah), auto-advance and the sleep timer's "end of
  surah"** step aside while practising.
- The last options are remembered (`hifzVerseRepeats`,
  `hifzRangeRepeats`, `hifzGap`), but the practice itself isn't: a
  restart doesn't resume it.
- It needs verse timings, so audio-only recordings can't be practised;
  the panel says why.
- **Code:**
  - [domain/rules/hifz.dart](../../lib/domain/rules/hifz.dart): `hifzNext`
    is the whole sequencing rule, pure and tested.
  - `PlayerController.startHifz / stopHifz / _hifzTick` drives the audio.
    A 600 ms hold after each step keeps stale position reports from
    triggering it twice.

## Sleep timer

- **Where:** the moon in the footer (right, next to the speed), or the
  tray menu → Sleep timer.
- **Choices:** the end of this surah, or 15, 30, 45, 60 or 90 minutes.
- **What it shows:** the minutes left beside the moon.
- **When it ends:** the last 12 seconds fade out, then playback pauses and
  the volume is put back for next time.
- **Not saved:** it belongs to tonight.
- **Code:** `SleepController` (`presentation/player/providers`), with
  the fade and countdown rules in
  [domain/rules/sleep_timer.dart](../../lib/domain/rules/sleep_timer.dart).

## Translation under the verse

Settings → Display → **Translation**. It shows the meaning of the verse
being recited under it, in up to 3 lines; hover to read the whole text.
The choices are curated, and each is named in its own language:

| Language | Source (quran.com id) |
|---|---|
| العربية | التفسير الميسر, Tafsir al-Muyassar (16; a short tafsir, since Arabic readers need no translation) |
| English | Saheeh International (20), Abdel Haleem (85) |
| اردو | Junagarhi (54) |
| Indonesian | Kementerian Agama (33) |
| Türkçe | Diyanet (77) |
| Français | Hamidullah (31) |
| বাংলা | Taisirul Quran (161) |
| Melayu | Basmeih (39) |
| Español | Isa García (83) |
| Deutsch | Bubenheim & Elyas (27) |
| Русский | Kuliev (45) |
| فارسی | Taji Kal Dari (29) |

- Each source is one request per surah, cached:
  - translations: `/quran/translations/{id}?chapter_number=N`;
  - tafsir: `/tafsirs/{id}/by_chapter/N`.
- Footnote markers (`<sup>1</sup>`) and other markup are stripped.
- The line is hidden in the mini view and the floating lyrics.
- To add a source, append it to
  [translation_catalog.dart](../../lib/data/datasources/local/translation_catalog.dart).

## Arabic interface

Settings → **Language**: Same as Windows, English, or العربية.

- **Right to left:** the whole interface mirrors.
- **Fonts:** Arabic labels use Noto Kufi Arabic, set as Manrope's
  fallback.
- **Spacing:** letter-spacing is turned off in Arabic, because it pulls
  joined letters apart (`AppTypography.rtl`).
- **Tray:** the tray menu follows the language too.
- **Strings** live in `lib/presentation/l10n/app_en.arb` and
  `app_ar.arb`; `flutter gen-l10n` (or `flutter pub get`) regenerates
  `l10n/gen/`.
- **Adding a language:** add `app_xx.arb` and an entry in
  `interfaceLanguages` (`l10n/l10n.dart`).
- **Material's own strings** (tooltips, the copy/paste menu) come in the
  same language from `material_ui`, through `appLocalizationsDelegates`
  in `l10n/l10n.dart`. `app.dart` must use that list, not the generated
  `AppLocalizations.localizationsDelegates`: in Flutter 3.50 the generator
  still lists the old `flutter_localizations` delegates, and with them the
  Arabic interface showed those labels in English.
  `test/presentation/l10n_test.dart` checks it.

## Start with Windows

Settings → Display → **Start with Windows (in the tray)**.
- **How it works:** it writes `"…\tilawa.exe" --autostart` under
  `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`.
- **At sign-in:** started that way, Tilawa stays in the tray instead of
  opening its window.
- **Windows decides:** at every launch the setting is synced to what
  Windows actually has. That covers the installer's checkbox, or the user
  turning it off in Task Manager → Startup. The entry is also rewritten
  to point at this copy of the app.
- **Code:** `StartupService` (core/platform), on the `launch_at_startup`
  package.

## Keep the screen on

Settings → Display → **Keep the screen on while reciting** (on by
default).
- **When:** while audio plays and the window or the floating lyrics are
  showing. Paused, or with Tilawa only in the tray, the screen sleeps as
  usual.
- **How:** `SetThreadExecutionState` on Windows, an IOKit power assertion
  through the `tilawa/window` channel on macOS, the
  `org.freedesktop.ScreenSaver` inhibitor on Linux. The system drops each
  of them when Tilawa quits.
- **Not `wakelock_plus`:** from 1.6.1 it needs `win32` 6, which
  `launch_at_startup` doesn't allow; before 1.8 it needs `dbus` 0.7,
  which the MPRIS backend doesn't allow.
- **Code:** `ScreenAwake` (core/platform), wired in `DesktopWiring`.
- **Tested:** Windows 11, installed build (2026-11-19): `powercfg /requests`
  (admin terminal) listed `tilawa.exe` under DISPLAY while reciting and
  nothing once paused. macOS and Linux: not tested yet.
- **Checking it:** `bash tool/keep_awake/check_macos.sh` (reads
  `pmset -g assertions`) and `bash tool/keep_awake/check_linux.sh` (checks
  that the desktop offers `org.freedesktop.ScreenSaver`, then reads KDE's,
  GNOME's or logind's inhibitors). Both walk through reciting, paused, in
  the tray, floating lyrics, the setting off and on, and quit, and print
  PASS or FAIL for each.

## Updates

Tilawa offers a new release; it never installs one by itself.
- **Checking:** among the 30 most recent published releases of
  `kiritexs/tilawa` (drafts and pre-releases never count), the newest one
  that carries this system's installer. A Linux-only release isn't
  offered on Windows or macOS; after a Windows-only 1.0.1 and a
  Linux-only 1.0.2, Windows is still offered 1.0.1. About 10 s after start and then
  hourly it checks whether a day has passed since the last check
  (`lastUpdateCheck`); Settings → Updates → **Check now** checks at once.
  The daily check can be turned off (**Check for updates automatically**,
  on by default) and stays silent when GitHub can't be reached.
- **The notice:** a banner between the verse and the controls (full view
  only, never the mini view or the floating lyrics), "Update to …" in the
  tray menu, and a dot on the Settings button, whose tooltip says so.
  **Update**, **Later** (hidden until the next check) or **Skip this
  version** (`skippedUpdate`; a newer one is still offered, and Check now
  shows it anyway). **What's new** opens the release page.
- **Update:** Windows downloads `Tilawa-Setup-<v>.exe`, checks its SHA-256
  against the release's `SHA256SUMS.txt`, and runs it (the installer
  closes Tilawa and upgrades it, per user, no admin). macOS does the same
  with the `.dmg` and opens it. Linux opens the release page. A missing
  or wrong checksum deletes the file and runs nothing.
- **Code:** rules in `domain/rules/updates.dart`; GitHub in
  `data/datasources/remote/github_releases_data_source.dart`; download,
  checksum and launch in `core/platform/update_installer.dart`; state in
  `presentation/updates/update_controller.dart`; the daily check and the
  tray item in `DesktopWiring`.

## Installer

`installer\build.ps1` builds `installer\Output\Tilawa-Setup-<version>.exe`.
What it needs and what the installer does:
[../setup.md](../setup.md#windows).

## Media keys and the system's media controls

Keyboard media keys (play/pause, next, previous), headset buttons, and
the system's media controls all drive Tilawa: Windows' volume flyout and
lock screen, macOS's Control Center (Now Playing), and Linux desktops'
media applets (MPRIS). Per-system details are in
[../platforms.md](../platforms.md).

- **What Windows shows:** the surah and verse ("Al-Mulk 67:5"), the
  reciter, and "Tilawa", in Arabic when the interface is Arabic.
- **What the buttons do:** next and previous move by **verse**, like the
  hotkeys.
- **Code:** `MediaControlsService` (core/platform) picks a backend from
  `core/platform/media/`; `DesktopWiring` connects it to the player. If
  it fails to start, Tilawa runs without it.

**Building needs Rust** (`smtc_windows` compiles Rust during the
build): see [../setup.md](../setup.md#windows).
