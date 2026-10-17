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

## Installer

`installer\build.ps1` builds the release app and runs Inno Setup 6
(`winget install JRSoftware.InnoSetup`). The result is
`installer\Output\Tilawa-Setup-<version>.exe`.

- **Per-user install** (no admin prompt) to
  `%LOCALAPPDATA%\Programs\Tilawa`.
- **Wizard:** in English or Arabic; shows the licence page.
- **Options:** Start-menu entry; a desktop icon and "Start with Windows"
  are optional.
- **Closing Tilawa:** it closes a running copy before upgrading, and stops
  it before uninstalling.
- **Uninstall:** removes the startup entry.
- **AppId:** the GUID in `tilawa.iss` must never change, or Windows
  treats a new version as a different app.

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

**Building needs Rust.** `smtc_windows` is written in Rust. When Flutter
builds the app, the package's build step compiles that Rust and puts the
resulting DLL next to `tilawa.exe`. Nothing is done by hand, but every
PC that builds Tilawa needs the toolchain:

```powershell
winget install Rustlang.Rustup
rustup default stable
```

Open a new terminal afterwards so `cargo` is on the PATH. The first
build after a clean takes a few extra minutes while the Rust part
compiles; later builds reuse it.
