# Tilawa · تلاوة

A small Qur'an player that lives in the tray (Windows, macOS, Linux). Pick a reciter, and
the verse being recited appears on its own, each word lighting up the
moment the reciter voices it.

> **Source-available, not open source.** You're welcome to read the code,
> build it, and use it for yourself. Publishing copies or builds is not
> allowed; see [License](#license).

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
- **Translation under the verse** in 12 languages, or Tafsir al-Muyassar
  in Arabic.
- **Arabic or English interface**, right to left in Arabic.
- **Sleep timer:** stop at the end of the surah or after 15–90 minutes,
  with a gentle fade.
- **Floating lyrics:** the verse alone, floating above every app, on any
  screen.
  - Drag it, lock it so clicks pass through, and pick its text colour,
    size and background transparency.
- **Three themes** (Night, Light, Mushaf) and **three Qur'an fonts**,
  including the King Fahd Complex's Uthmanic Hafs font (as used in
  Huda), with its mushaf marks fixed.
- **Global hotkeys**, all editable, plus the keyboard's media keys and
  the Windows media flyout.
- **Tray and mini view:** closing hides it to the tray, and a slim
  pin-on-top window shows just the verse. It can start with Windows,
  quietly, in the tray.
- **Also:**
  - jump to any verse (`2:255`);
  - repeat a verse or a surah;
  - playback speed;
  - the scroll wheel sets the volume;
  - a timeline that names the verse under the cursor;
  - it resumes where you stopped.

## Install and run

Tilawa is made for **Windows**, and also builds for **macOS** and
**Linux** (see [what differs](documents/platforms.md)).

### Windows

- **Installer:** run `installer\build.ps1` (needs
  [Inno Setup 6](https://jrsoftware.org/isinfo.php)). It makes
  `installer\Output\Tilawa-Setup-<version>.exe`, a per-user installer
  that needs no admin rights.
- **From source:** you need the
  [Flutter SDK](https://docs.flutter.dev/get-started/install/windows/desktop)
  (3.41 or newer, with the Visual Studio C++ workload) and
  [Rust](https://rustup.rs) (`winget install Rustlang.Rustup`, then
  `rustup default stable`). The Windows media-controls package compiles
  Rust during the build.

```powershell
flutter pub get
flutter run -d windows
```

### macOS

You need a Mac with Xcode, CocoaPods and the Flutter SDK. Rust isn't
needed. Without a Mac, GitHub Actions builds the .dmg: Actions →
"macOS build" → Run workflow
([documents/release-macos.md](documents/release-macos.md)).

```bash
flutter pub get
flutter run -d macos
bash installer/build_macos.sh      # → installer/Output/Tilawa-<version>.dmg
```

**Opening the downloaded app the first time:**
1. Drag Tilawa to Applications and open it. macOS refuses, offering only
   "Move to Trash" or "Done". Choose **Done**.
2. Open System Settings → Privacy & Security, scroll to Security, click
   **Open Anyway** next to Tilawa, and enter your password.

Tilawa isn't signed with a paid Apple developer ID, so macOS can't
verify who made it. After this, it opens normally. The .dmg carries
these steps in English and Arabic.

### Linux

```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev \
  libmpv-dev libayatana-appindicator3-dev libkeybinder-3.0-dev
flutter pub get
flutter run -d linux
bash installer/build_linux.sh      # → installer/Output/tilawa-<version>-linux-x64.tar.gz
```

To install from the tarball, unpack it and run `./install.sh`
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
| Ctrl+Alt+K | Lock / unlock the floating lyrics |

Change any of them in Settings: click a shortcut, then press the new keys.
Inside the window, Space, the arrows, G (go to verse), S (surahs), F (reciters),
H (memorise), L (floating lyrics), W (word meanings), R and M also work.

## How do I…

| I want to… | Read |
|---|---|
| Get word-by-word sync for a reciter that only plays "audio only" | [tool/stt/README.md](tool/stt/README.md): time it on your PC with the STT tool |
| Understand why a reciter is "word by word", "verse timed" or "audio only" | [documents/timing/01-how-timing-works.md](documents/timing/01-how-timing-works.md) |
| Know how the STT timing works and how accurate it is | [documents/timing/02-word-timings-by-stt.md](documents/timing/02-word-timings-by-stt.md) |
| See everything tried for timing, including what failed | [documents/timing/03-research-log.md](documents/timing/03-research-log.md) |
| Use the floating lyrics, themes or fonts | [documents/ui/01-ui.md](documents/ui/01-ui.md) |
| Memorise, set a sleep timer, show a translation, switch to Arabic, start with Windows | [documents/ui/02-features.md](documents/ui/02-features.md) |
| Find my way around the code | [documents/architecture/01-architecture.md](documents/architecture/01-architecture.md) |
| Run it on macOS or Linux, and what differs there | [documents/platforms.md](documents/platforms.md) |
| See what's planned | [documents/roadmap.md](documents/roadmap.md) |
| Report a bug or share timings I made | [CONTRIBUTING.md](CONTRIBUTING.md) |

All docs: [documents/README.md](documents/README.md).

### Troubleshooting

- **A reciter says "audio only".** No timings exist for that recording
  yet. Make them with the [STT tool](tool/stt/README.md), or tap
  "Show text" to follow along by hand.
- **Nothing plays.** The text and audio stream from quran.com, so check
  your internet connection. Tilawa shows a retry button when it's
  offline.
- **A hotkey does nothing.** Another app may own that chord. Rebind it in
  Settings.
- **The floating lyrics won't move.** They're locked: press Ctrl+Alt+K,
  or use the tray menu → "Lock floating lyrics".
- **My own timings aren't used.** They must be in
  `%APPDATA%\Tilawa\timings\<reciter>\<surah:03>.json` (the STT tool
  writes there by default), or in the folder set by the
  `TILAWA_TIMINGS_DIR` environment variable. Restart Tilawa after adding
  them.

## Development

```powershell
flutter analyze
flutter test        # includes test/architecture_test.dart (layer rules)
```

The architecture, its rules, and where code goes are in
[documents/architecture/01-architecture.md](documents/architecture/01-architecture.md).

## License

Copyright © 2026 Kiritex. All rights reserved.

Tilawa is published under the
[Tilawa Source-Available License](LICENSE).

**Allowed:**
- reading the code;
- building it and using it yourself, for free;
- changing your own copy for yourself;
- running the STT tool for yourself;
- sharing the link to this repository.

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
