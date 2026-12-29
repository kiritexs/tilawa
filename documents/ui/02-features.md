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
  the volume is put back for next time. It stays paused: a surah still
  loading, or the listener's turn while memorising, doesn't start it again.
- **Not saved:** it belongs to tonight.
- **Code:** `SleepController` (`presentation/player/providers`), with
  the fade and countdown rules in
  [domain/rules/sleep_timer.dart](../../lib/domain/rules/sleep_timer.dart).

## Translation under the verse

Settings → Display → **Translation**. It shows the meaning of the verse
being recited under it, in up to 3 lines; hover to read the whole text, or
click to open it (the wheel then scrolls it, not the volume).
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
- The line is hidden in the mini view and the floating lyrics, and until
  the current surah's translation is here.
- To add a source, append it to
  [translation_catalog.dart](../../lib/data/datasources/local/translation_catalog.dart).

## Arabic interface

Settings → **Language**: Same as the system, English, or العربية.

- **Right to left:** the whole interface mirrors, except what runs left to
  right in any language: the transport buttons, the timeline and its times.
- **Names:** surahs, reciters and recitation styles are in Arabic where one
  name is shown; the surah list, the reciter list and the title show both.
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

## Keyboard and screen readers

- **Keys:** the player's own (Space, the arrows, Esc, the letters) work
  whatever was open before: when a panel, a search field or a shortcut
  being recorded lets the keyboard go, `KeyboardHome` takes it.
- **Buttons:** Tab reaches every one, Enter or Space presses it, and it
  shows a ring. All are built on `Tappable` (`Pressable`,
  `GlassIconButton`), which also gives screen readers a role and a name.
- **The verse** is read as one text; the timeline is a slider, by steps of
  5%.
- **Text size:** rows, the title and the time label grow with the system's
  text size (looked at up to 200% in English and Arabic).
- **Mini view and floating lyrics:** their controls show under the cursor
  or while the keyboard is on one of them, and screen readers find them
  either way.
- **Contrast:** 4.5:1 or more for every text colour on every flat surface
  of the three themes (`test/core/contrast_test.dart`). Over the moving
  background, measured on one still frame per theme (2026-12-24), Night and
  Mushaf stay above it; in Light the faintest text falls to 4.3 and the
  accent colour to 4.0 at the worst spot.
- **Animations off** in the system: the background, the basmala and the
  verse change stay still, as the window's mode change does.

## Start at sign-in

Settings → Display → **Start at sign-in (in the tray)**. On Windows:
- **How it works:** it writes `"…\tilawa.exe" --autostart` under
  `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`.
- **At sign-in:** started that way, Tilawa stays in the tray instead of
  opening its window.
- **Windows decides:** at every launch the setting is synced to what
  Windows actually has. That covers the installer's checkbox, or the user
  turning it off in Task Manager → Startup. The entry is also rewritten
  to point at this copy of the app. An update leaves it as it is (from the
  installer script; not tried).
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

Tilawa offers a new release; it never installs one by itself. The work is
done by the `app_self_update` package; Tilawa keeps its own notice.
- **Checking:** among the 30 most recent published releases of
  `kiritexs/tilawa` (drafts and pre-releases never count), the newest one
  whose signed `release.json` has a file for this computer (`windows-x64`,
  `macos-universal` / `macos-arm64` / `macos-x64`, `linux-x64`). A release
  without `release.json`, or for other systems only, isn't offered; an
  older one that has this system's file still is. About 10 s after start
  and then hourly it checks whether a day has passed since the last check
  (`lastUpdateCheck`); Settings → Updates → **Check now** checks at once.
  The daily check can be turned off (**Check for updates automatically**,
  on by default). When GitHub can't be read, the daily check stays silent
  and leaves what shows as it was (an offer, a Check now message); Check
  now says "Couldn't reach GitHub" (offline, a timeout, a page that isn't
  GitHub's), or "Something went wrong" (rate limited, an error answer).
  **Releases page**, beside Check now, opens
  `github.com/kiritexs/tilawa/releases` whatever the last check found.
- **The notice:** a banner between the verse and the controls (full view
  only, never the mini view or the floating lyrics), "Update to …" in the
  tray menu, and a dot on the Settings button, whose tooltip says so.
  **Update**, **Later** (hidden until the next check) or **Skip this
  version** (`skippedUpdate`; a newer one is still offered, and Check now
  shows it anyway). **What's new** opens the release page.
- **Trust:** each file's Ed25519 signature (over the app id `tilawa`, its
  target, version, SHA-256 and size) must verify with one of the public
  keys in `core/platform/release_keys.dart` before anything is
  downloaded; then the file's size and SHA-256 must match. Anything else
  installs nothing ("The download didn't pass its signature check"). A
  release whose file no key verifies (a wrong key in this build, or a
  tampered release) is never offered, nor its page opened: the check
  passes over it (to an older signed release, if any), the daily check
  says nothing, and Check now says "This copy found a newer release it
  can't verify" (from the code and its tests; not seen on a device). With
  no valid key at all, Check now fails ("Something went wrong").
  `test/core/release_keys_test.dart` checks the build holds the two keys.
- **Update, Windows** (installed by Tilawa's setup, for this user): the
  setup downloads to `%APPDATA%\Kiritex\Tilawa\updates` (resuming after an
  interruption), runs silently with `/UPDATE`, Tilawa quits through the
  tray's Quit, and the setup waits for it (its single-instance mutex),
  installs and reopens it. The reopened version notes that the update
  landed and removes the download. A copy the setup didn't install (a
  build folder) opens the checked setup with its wizard instead (from the
  code; not tried on a device). If an
  update started but the old version still runs at the next start (Windows
  blocked the setup, say), the notice says "The last update didn't
  install"; after two such tries, Update opens the checked setup for the
  person.
- **Update, Linux** (installed by `install.sh`, `~/.local/share/tilawa/app`):
  the release's `.tar.gz` (target `linux-x64`)
  is downloaded and unpacked beside that folder while Tilawa runs; Tilawa
  quits, a helper swaps the folders (putting the old one back if that
  fails) and reopens it. The path stays the same, so the menu entry and
  autostart keep working; the old folder goes once the new version has
  started.
- **Update, macOS** (`Tilawa.app` this user can write, run from where it
  was moved to): the app in the release's
  `.dmg` (target `macos-universal`, the same bundle id) is copied beside
  the running one without quarantine and its signature checked; Tilawa
  quits, the copy is swapped in and reopened.
- **An install that can't update itself** (a package manager's, run from
  the disk image or from Downloads without being moved, a build folder on
  Linux): Update opens the release page, with nothing downloaded. Updates
  start only from **Update**, never as the system signs out or shuts down.
- **Code:** `core/platform/self_updater.dart` (on `app_self_update`) and
  `core/platform/release_keys.dart`; state in
  `presentation/updates/update_controller.dart`; the start check, the daily
  check, the tray item and keeping a download's bytes on quit in
  `DesktopWiring`; the when-to-check rule in `domain/rules/updates.dart`.
- **Tested** (Windows 11, trial builds against a local server, 2026-11-30
  to 2026-12-04; [../update-tests.md](../update-tests.md)):
  - a silent update from 1.1.0 reopened on 1.1.1 in about 11 s;
  - a different file under the installer's name was refused at its size;
  - a same-size file with one byte changed was refused at its SHA-256;
  - a release signed by another key was refused before any download;
  - a download killed at 3,080,192 bytes resumed from there (HTTP Range),
    and the update landed;
  - offline, Check now showed "Couldn't reach GitHub" in Settings, and
    the daily check failing 10 s later left it there;
  - on 2026-12-04 the silent update took 25–35 s, because Tilawa crashed
    on quit and Windows Error Reporting kept it alive about 12 s; fixed
    that day ([../platforms.md](../platforms.md#windows-notes)).

  Linux (CachyOS, and GitHub's Ubuntu 24.04) and macOS 15, 2026-12-05,
  the same cases plus each system's own: updates landed and reopened,
  the untrusted key and the swapped file were refused, a killed download
  resumed, a build folder and a disk-image copy were refused, the
  autostart entry and the LaunchAgent still opened the updated app
  ([../update-tests.md](../update-tests.md#linux-2026-12-05)). Not yet
  re-run on macOS: a copy opened from Downloads (translocated).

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

- **What the system shows:** the surah ("Al-Mulk"), the reciter, and
  "Tilawa", in Arabic when the interface is Arabic. Not the verse: a title
  that changes every few seconds reads as a new track each time.
- **What the buttons do:** next and previous move by **verse**, like the
  hotkeys.
- **Code:** `MediaControlsService` (core/platform) picks a backend from
  `core/platform/media/`; `DesktopWiring` connects it to the player. If
  it fails to start, Tilawa runs without it.

**Building needs Rust** (`smtc_windows` compiles Rust during the
build): see [../setup.md](../setup.md#windows).
