# Tilawa · تلاوة

A desktop Qur'an player that lights up each word the moment the reciter
voices it.

> **Source-available, not open source. See [LICENSE](LICENSE).** You're
> welcome to read the code, build it, and use it yourself, and to fork it
> publicly on GitHub. Republishing the code or builds anywhere else is
> not allowed.

Tilawa lives in the tray on Windows, macOS and Linux. Pick a reciter, and
the verse being recited appears on its own, the spoken word filling with
light right to left, in step with the recording.

## Screenshots

| Night, mid-verse | Arabic interface, Mushaf | Light, with translation |
|---|---|---|
| ![The Night theme on As-Sajdah 32:10, the spoken word lit and the rest of the verse in soft ink](documents/screenshots/player-night.png) | ![The Mushaf theme with the Arabic interface, mirrored right to left, and Tafsir al-Muyassar under Al-Fatihah 1:2](documents/screenshots/arabic-mushaf.png) | ![The Light theme on Ayat al-Kursi, 2:255, with the Saheeh International translation under the verse](documents/screenshots/light-translation.png) |

The mini view, a slim window that shows just the verse:

![The mini view in the Night theme on Ya-Sin 36:1](documents/screenshots/mini-view.png)

The floating lyrics, as the website's preview draws them (a web copy of
the app's settings preview, not the app itself). Change its text size,
colour and background in the browser on
[kiritex.com/work/tilawa](https://kiritex.com/work/tilawa):

[![The website's floating lyrics preview: Al-Fatihah 1:2 on a dark, see-through bar over a changing backdrop, the spoken word bright, the recited words dim](documents/screenshots/floating-lyrics-web.jpg)](https://kiritex.com/work/tilawa)

Not shown yet: the floating lyrics over another app, memorise (hifz) and
the settings panel.

## Features

- **Word-by-word sync from real timings:**
  - timings from quran.com and from Tarteel QUL (Maher, Ghamdi, Fares
    Abbad, al-Banna);
  - timings made with a Qur'an speech model, for reciters nobody has
    timed ([make your own](tool/stt/README.md));
  - the spoken word fills with light right to left, and long verses
    scroll themselves;
  - click a word to jump to it; hover over it for its meaning.
- **59 reciters**, searchable in English or Arabic. Switching reciter
  keeps your verse.
- **Memorise (hifz):** repeat a range of verses, each verse as many
  times as you like, with an optional pause to recite each one back.
- **Translation under the verse** in 11 languages, or Tafsir al-Muyassar
  in Arabic.
- **Arabic or English interface**, right to left in Arabic.
- **Sleep timer:** stop at the end of the surah or after 15–90 minutes,
  with a gentle fade.
- **Floating lyrics:** the verse alone, floating above every app (even
  full-screen ones on macOS), on any screen.
  - Drag it, lock it so clicks pass through, and pick its text colour,
    size and background transparency.
- **Three themes** (Night, Light, Mushaf) and **three Qur'an fonts**,
  including the King Fahd Complex's Uthmanic Hafs font, with its mushaf
  marks fixed.
- **Global hotkeys**, all editable, plus the keyboard's media keys and
  the system's media controls.
- **Tray and mini view:** closing hides it to the tray, and a slim
  pin-on-top window shows just the verse; both it and the floating
  lyrics can be locked so clicks pass through. It can start at sign-in,
  quietly, in the tray, keeps the screen on while reciting, and tells
  you when a new version is out (you choose whether to install it).
- **Also:** jump to any verse (`2:255`, also typed in Arabic or Persian
  digits: `٢:٢٥٥`); repeat a verse or a surah;
  playback speed; the scroll wheel sets the volume; a timeline that names
  the verse under the cursor; it resumes where you stopped.

## Platforms

| | Windows | macOS | Linux |
|---|---|---|---|
| Status | primary | runs (tested on macOS 15) | runs (tested on CachyOS, KDE) |
| Installer | Inno Setup `.exe`, per user | `.dmg` (unsigned) | tarball with `install.sh` |
| Media controls | SMTC (media flyout) | Now Playing (Control Center) | MPRIS |

What differs per system: [documents/platforms.md](documents/platforms.md).

## Tech stack

- **Flutter 3.50 / Dart 3.14**, desktop only, with the standalone
  `material_ui` widgets.
- **Riverpod 3** for state, with a small layered architecture (below).
- **Audio:** `media_kit` (libmpv), streaming over HTTP with range
  requests, so seeking inside a 100 MB surah is instant.
- **Desktop integration:** `window_manager`, `tray_manager`,
  `hotkey_manager`, `screen_retriever`; Windows media controls through
  `smtc_windows` (Rust, via `flutter_rust_bridge`); MPRIS over D-Bus on
  Linux; native Swift for macOS Now Playing and floating over full-screen
  apps.
- **Data:** the quran.com API v4 and Tarteel's QUL for text, audio and
  timings.
- **Word-timing tool** (`tool/stt`): Python, PyTorch and a wav2vec2
  Qur'an speech model, forced-aligning recordings that have no timings.
- **Installers:** Inno Setup (Windows), `hdiutil` (macOS), a shell
  installer (Linux).

## Architecture

```
  bootstrap/      composition root: builds every service once, wires the
                  desktop (tray, hotkeys, window) to the player
       │
       ▼
  presentation/ ──► domain/ ◄── data/
  widgets,          entities,    API data sources,
  providers         rules        DTOs, repositories
  (Riverpod)        (pure Dart)
       │                            │
       └──────────────┬─────────────┘
                      ▼
  core/   network, storage, platform services (audio, window, tray,
          hotkeys, media controls), theme
```

- **The layer rules are tested:** `test/architecture_test.dart` fails the
  build if, say, the domain imports Flutter or a widget imports the data
  layer. No file goes over 600 lines.
- **Timing is the core problem:** where each word's timing comes from,
  how basmalas and mismatched recordings are handled, and what was tried
  and dropped, are written up in [documents/timing/](documents/timing/).
- **Measured, not guessed:** rendering costs were profiled on a real
  integrated GPU and cut from ~32 ms to ~5–8 ms of GPU time per frame;
  see "Cheap frames" in
  [documents/architecture/01-architecture.md](documents/architecture/01-architecture.md).

More: [documents/architecture/01-architecture.md](documents/architecture/01-architecture.md),
and every doc in [documents/README.md](documents/README.md).

## Download and build

**Ready-made installers** for Windows, macOS and Linux are on the
[Releases page](https://github.com/kiritexs/tilawa/releases), with a
`SHA256SUMS.txt` to check them against. Once installed, Tilawa tells you
when a newer release is out.

Every setup step is in [documents/setup.md](documents/setup.md): the tools
to install, running from source, building the installers, macOS signing,
and installing.

In short, after `flutter pub get`:

| System | Run from source | Build the installer |
|---|---|---|
| Windows (needs Rust; Inno Setup for the installer) | `flutter run -d windows` | `installer\build.ps1` |
| macOS (needs Xcode, CocoaPods) | `flutter run -d macos` | `bash installer/build_macos.sh` |
| Linux (needs the packages in setup.md) | `flutter run -d linux` | `bash installer/build_linux.sh` |

**Opening the Mac app the first time:**
1. Drag Tilawa to Applications and open it. macOS refuses, offering only
   "Move to Trash" or "Done". Choose **Done**.
2. Open System Settings → Privacy & Security, scroll to Security, click
   **Open Anyway** next to Tilawa, and enter your password.

Tilawa isn't signed with a paid Apple developer ID, so macOS can't
verify who made it. After this, it opens normally. The .dmg carries
these steps in English and Arabic.

**On Linux,** unpack the tarball and run `./install.sh`
(`./install.sh --remove` uninstalls).

## Keys

| Keys | Action |
|---|---|
| Ctrl+Alt+P | Play / pause |
| Ctrl+Alt+← / → | Previous / next verse |
| Ctrl+Alt+PgUp / PgDn | Previous / next surah |
| Ctrl+Alt+R | Repeat: off → verse → surah |
| Ctrl+Alt+= / − | Volume |
| Ctrl+Alt+Q | Show / hide the window |
| Ctrl+Alt+M | Mini / full view |
| Ctrl+Alt+L | Floating lyrics on / off |
| Ctrl+Alt+K | Lock / unlock the floating lyrics or the mini view |

On macOS these read ⌃⌥ instead of Ctrl+Alt. Change any of them in
Settings: click a shortcut, then press the new keys. Inside the window,
Space, the arrows, G (go to verse), S (surahs), F (reciters), H
(memorise), L (floating lyrics), W (word meanings), R and M also work.

## Data and credits

Quran data provided by [Quran Foundation](https://quran.foundation/).
[Privacy policy](PRIVACY.md) · [Terms of use](TERMS.md)

- **Qur'an text, word glosses, translations and Tafsir al-Muyassar:**
  [quran.com](https://quran.com) API v4, fetched at run time.
- **Recitation audio:** quran.com, [quranicaudio.com](https://quranicaudio.com)
  and Tarteel, streamed at run time. The recordings belong to the
  reciters and their publishers; Tilawa ships none.
- **Word timings:** quran.com and Tarteel's
  [Quranic Universal Library](https://qul.tarteel.ai), plus timings made
  with the [STT tool](tool/stt/README.md).
- **Fonts:** the King Fahd Glorious Qur'an Printing Complex's Uthmanic
  Hafs font, Amiri Quran and Scheherazade New.
- **Speech model** for the STT tool:
  `rabah2026/wav2vec2-large-xlsr-53-arabic-quran-v_final` (Apache-2.0).

Each keeps its own terms; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). The Qur'an itself, its
text and its recitation, isn't claimed by anyone here.

## How do I…

| I want to… | Read |
|---|---|
| Get word-by-word sync for a reciter that only plays "audio only" | [tool/stt/README.md](tool/stt/README.md): time it on your PC with the STT tool |
| Understand why a reciter is "word by word", "verse timed" or "audio only" | [documents/timing/01-how-timing-works.md](documents/timing/01-how-timing-works.md) |
| Know how the STT timing works and how accurate it is | [documents/timing/02-word-timings-by-stt.md](documents/timing/02-word-timings-by-stt.md) |
| See everything tried for timing, including what failed | [documents/timing/03-research-log.md](documents/timing/03-research-log.md) |
| Use the floating lyrics, themes or fonts | [documents/ui/01-ui.md](documents/ui/01-ui.md) |
| Memorise, set a sleep timer, show a translation, switch to Arabic, start at sign-in | [documents/ui/02-features.md](documents/ui/02-features.md) |
| Find my way around the code | [documents/architecture/01-architecture.md](documents/architecture/01-architecture.md) |
| Build it, make the installers, or install it on any system | [documents/setup.md](documents/setup.md) |
| Know what differs on macOS or Linux | [documents/platforms.md](documents/platforms.md) |
| See what's planned | [documents/roadmap.md](documents/roadmap.md) |
| Report a bug or share timings I made | [CONTRIBUTING.md](CONTRIBUTING.md) |

### Troubleshooting

- **A reciter says "audio only".** No timings that fit exist for that
  recording yet. Make them with the [STT tool](tool/stt/README.md), or tap
  "Show text" to follow along by hand.
- **Nothing plays.** The text and audio stream from quran.com, so check
  your internet connection. Tilawa shows a retry button when it's
  offline.
- **A hotkey does nothing.** Another app may own that chord. Rebind it in
  Settings.
- **The floating lyrics won't move.** They're locked: rest the cursor on
  their top-right corner and click the lock, press Ctrl+Alt+K, or use the
  tray menu.
- **My own timings aren't used.** They must be in the timings folder
  (`%APPDATA%\Tilawa\timings\<reciter>\<surah:03>.json` on Windows; the
  STT tool writes there by default, and
  [documents/platforms.md](documents/platforms.md) gives the macOS and
  Linux folders), or in the folder set by the `TILAWA_TIMINGS_DIR`
  environment variable. Restart Tilawa after adding them.

## Development

```bash
flutter analyze
flutter test        # includes test/architecture_test.dart (layer rules)
```

Contributions work differently from an open-source project: bug reports,
word-timing files and pull requests are welcome (for a larger change, open
an issue first), and you keep the copyright in what you send. See
[CONTRIBUTING.md](CONTRIBUTING.md).

## License

Copyright © 2026 Kiritex. All rights reserved.

Tilawa is published under the
[Tilawa Source-Available License](LICENSE). It is not open source.

**Allowed:**
- reading the code;
- building it and using it yourself, for free;
- changing your own copy for yourself;
- running the STT tool for yourself;
- sharing the link to this repository;
- forking it on GitHub and changing your fork, as long as the fork stays
  public, keeps the licence, says it's a fork, and isn't sold or
  distributed as builds. Pull requests back here are preferred over
  keeping changes in a fork.

**Not allowed without written permission:**
- re-uploading the code or builds anywhere;
- publishing it to a store;
- rebranding it;
- selling it;
- using it to train AI.

The Qur'an text and the recitations aren't claimed by anyone here. Fonts,
audio, timings from quran.com and QUL, and libraries keep their own
licences; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Permission requests: kiritex@spacie.net

## Qur'an font notice

Tilawa's default Qur'an font, **Tilawa Hafs**
(`assets/fonts/Tilawa-Hafs.otf`), is the King Fahd Glorious Qur'an
Printing Complex's *KFGQPC Uthmanic Script HAFS* (version 0.09), edited
so that it renders the Madinah Mushaf correctly:
- the mushaf sukun (U+06E1) now shows the font's own mushaf-style glyph,
  which the original never displayed;
- the pause (waqf) marks are enlarged around their anchors, so they are
  readable at text size;
- a no-break space was added.

Nothing else in the font was changed. KFGQPC's name, copyright and
licence remain inside the file, the unmodified original is kept in
`tool/font_lab/sources/`, and the font is never sold: Tilawa is free.

KFGQPC's licence does not allow modifying the font, and we could not
reach KFGQPC to ask for permission. If KFGQPC objects, please get in
touch through [kiritex.com](https://kiritex.com) and we will replace it
with the unmodified original at once. Details:
[assets/fonts/LICENSE-KFGQPC.txt](assets/fonts/LICENSE-KFGQPC.txt).
