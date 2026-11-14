# Roadmap

## Now

- **Flutter 3.50 and `material_ui`** (2026-11-14): the widgets come from
  `material_ui`/`cupertino_ui`. The translation generator still emits the
  old `flutter_localizations` delegates, so the app passes its own list
  (`appLocalizationsDelegates`) and `l10n.yaml` adds an `ignore` header to
  the generated files. When
  [flutter/flutter#191072](https://github.com/flutter/flutter/issues/191072)
  ships, remove that header and recheck `flutter analyze`.

- **KFGQPC and the edited font** (2026-11-14): Tilawa Hafs is KFGQPC's
  font, edited, whose licence forbids modification. KFGQPC couldn't be
  reached (both its font site and its main site failed to load from
  here), so it ships with a notice at the end of the README. If KFGQPC
  objects or answers: switch the default to the unmodified original
  (`tool/font_lab/sources/KFGQPC-Hafs-v09.otf`) or to an OFL font, which
  may be edited under a new name. A permission request can be drafted
  from [fonts/01-huda-font-plan.md](fonts/01-huda-font-plan.md).

- **Owner review of the UI pass** (2026-10-10), see
  [ui/01-ui.md](ui/01-ui.md):
  - pick a Qur'an font;
  - check the three themes;
  - check the floating lyrics on a real desktop (transparency,
    click-through and moving between monitors can only be verified in a
    running build).
- **Owner review of the feature pass** (2026-10-15), see
  [ui/02-features.md](ui/02-features.md), none of it run yet:
  - memorisation (hifz);
  - sleep timer;
  - translation line;
  - Arabic interface;
  - start with Windows;
  - the installer;
  - media keys and the Windows media flyout.

- **macOS and Linux builds:** both run on real machines (Linux
  2026-10-25, macOS 2026-10-26). What's left per system is in
  [platforms.md](platforms.md); how to build them, in [setup.md](setup.md).

- **Performance: open, to discuss with the owner** (2026-10-30). Better,
  not done. Measured on the owner's PC (Intel UHD 630, 120 Hz, profile
  build), GPU per Task Manager:
  - full player: ~20% paused, ~60% reciting at first, then ~8 ms of GPU
    time a frame (was ~32 ms); lyrics: 0% paused, 25–35% reciting;
  - memory ~300–330 MB (was 500–950 MB), of which Dart is under 20 MB.

  Done: see "Cheap frames" in
  [architecture/01-architecture.md](architecture/01-architecture.md).
  2026-11-14, profile build, measured per thread rather than per Dart
  method: the cost is Flutter's renderer, not Tilawa's Dart code (under
  5% of a core). Skia drew 75 frames a second where Impeller drew 23-37
  (see "Impeller everywhere" in the architecture doc); the owner chose to
  stay on Impeller.

  Next ideas, none tried:
  - **find which of Tilawa's effects Impeller pays most for** (aurora,
    bloom, the faded word groups, the sweep's mask, the edge fade), by
    measuring each one off in a profile build, and cut or cheapen those;
  - Impeller's Vulkan backend instead of OpenGL ES (which on Windows goes
    through ANGLE): the engine has an `impeller-backend` switch, settable
    in profile builds only; check whether Windows honours it;
  - recheck on each new Flutter release with the same readings. A Flutter
    bug report with these numbers is drafted on request;
  - the see-through lyrics' halo (plate under 60%): three glyph blurs
    per word, every frame; draw it once into an image like the bloom;
  - whether Windows slows Tilawa's frames when it isn't the app in front
    (27-33 frames a second measured in the background on Impeller);
    remeasure on Skia, and if so, opt Tilawa out of power throttling
    while it plays;
  - a setting to drop the bloom and the aurora on weak GPUs;
  - the driver's share: with either renderer the raster thread spends
    about half its time outside what Flutter measures (presenting frames
    through OpenGL on the Intel driver).

- **The Huda font** ([fonts/01-huda-font-plan.md](fonts/01-huda-font-plan.md)):
  phases 1 and 2 done 2026-10-19 (King Fahd text, marks kept whole,
  the edited "Tilawa Hafs" font), approved on screen by the owner.
  Phase 3 (collision test, waqf colour) is open.

## Before launch

- **The quran.com API move (decided 2026-10-15).**
  - The situation: Quran Foundation is moving developers from the open
    `api.quran.com/api/v4` to its authenticated Content API (client id
    and secret, tokens that expire hourly). A secret can't be hidden in a
    public desktop app: obfuscation (envied) or a paste site is
    extractable, and an abused key gets revoked for every user.
  - The plan:
    - a small **Cloudflare Worker** (free tier, 100k requests a day) holds
      the secret, fetches the token, and forwards `/content/api/v4/...`;
    - the app calls the Worker instead of api.quran.com;
    - the key can be rotated without an app update.
  - When: build it once the open endpoint shows signs of closing, or
    before a wide public release, whichever comes first. `ApiClient`'s
    `baseUrl` is the only thing the app needs changed.
- **Licences/terms:**
  - Tarteel QUL: no published licence found for the timing data we read
    live.
  - quranicaudio and Tarteel CDN audio.
  - The STT model is Apache-2.0.
  - The fonts are covered in THIRD_PARTY_NOTICES.md.
- **Release build check:**
  - `installer\build.ps1` (release build + Inno Setup);
  - tray icon, hotkeys, media keys, single instance, the media_kit and
    smtc DLLs, fonts, start with Windows;
  - an install and an uninstall on a clean user.
- **Git:** a repository was initialised 2026-10-10 under the Tilawa
  Source-Available License; first commit and publish to GitHub.

## Deferred (owner's call, 2026-10-15: "later, not now")

- **Fatih Seferagic, all 114 surahs** with the STT tool
  ([timing/02-word-timings-by-stt.md](timing/02-word-timings-by-stt.md)):
  - add chunked alignment for long surahs (Al-Baqarah 129 min, An-Nisa 68,
    Al Imran 65, Al-A'raf 62, Al-An'am 56);
  - run (≈ 2.5–3 h on the owner's PC), deleting each MP3 after use;
  - spot-check by ear: opening letters, isti'adha, long surahs;
  - copy the files into `assets/timings/134/` (Al-Mulk is already there).
- **Bundling the UI fonts** (Manrope and Noto Kufi Arabic are fetched by
  google_fonts at run time). The app needs the network for text and
  audio anyway, so this matters little for now.

## Later

- More audio-only reciters through the STT tool (same steps as Fatih).
- Montreal Forced Aligner Hafs model as a word-edge refinement, if needed.
- Offline caching of surah audio.
- An in-app updater (the installer is per-user, so it can update without
  admin rights).
