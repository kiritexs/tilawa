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

- **Performance: open, to be decided by the owner** (since 2026-10-30).
  Everything measured so far, with how and under what conditions, is in
  [performance.md](performance.md). Done so far: see "Cheap frames" in
  [architecture/01-architecture.md](architecture/01-architecture.md).
  Stays on Impeller (owner, 2026-11-14).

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
  - The open endpoint is deprecated since 2026-12-01; it still answers,
    and no closing date is announced
    ([migration page](https://api-docs.quran.foundation/docs/quickstart/migration/),
    read 2026-12-25). On the new API, Dosari is reciter 174 instead of 97,
    with other files and timings.
- **Licences/terms:**
  - Quran Foundation's
    [developer terms](https://api-docs.quran.foundation/legal/developer-terms/)
    (2026-11-20, read 2026-12-25): free, with credit, a privacy policy and
    terms of use. Content may be kept a week at most, or longer through
    their Content Sync. Audio a listener asks to download may stay on
    their device. Rehosting the audio isn't allowed.
  - Tarteel QUL: no published licence found for the timing data we read
    live (4 reciters and 17 single surahs). Decided 2026-12-25: make these
    timings with the STT tool instead; it needs chunked alignment first.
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

- **Seamless, signed updates (1.1).** Built as the package
  `app_self_update` 0.1.0 (the plan below called it
  `desktop_self_update`); in Tilawa from 1.1.0, tested on Windows,
  Linux and macOS ([ui/02-features.md](ui/02-features.md#updates)), on
  `app_self_update` 0.2.0 from pub.dev. The plan as made on 2026-11-29:
  - one general desktop package for Tilawa and Spanime, read from GitHub
    Releases (built in) or an app's own source; building blocks that fit
    Spanime's two seams (fetch, install), plus an optional ready-made
    flow for Tilawa;
  - releases signed with Ed25519 (Spanime's message format and rules),
    the private key on the owner's PC only: CI builds the draft, a local
    command signs it and adds `release.json`, then the owner publishes;
  - downloads through `steadfast_downloader` (resume, mirrors, the size
    known up front: an additive 0.1.1 made in Spanime's `packages/`);
  - installs: Windows silent Inno and relaunch (from Spanime's working
    installer), Linux `app.new` / `app.old` rename swap with rollback,
    macOS `.app` swap with `ditto` and `open -n`;
  - Spanime adopts it later, in its own session, behind its existing
    seams; nothing in Spanime changes until then.
  - Order, in steps that each ship alone (the cost study's estimates;
    the whole package at once was estimated at 15–22 days):
    1. A, in Tilawa's current updater (≈ 1–1.5 days): the local command
       signs `release.json`, and the app checks the signature before
       anything runs;
    2. B, Windows silent install and relaunch (≈ 1–1.5 days);
    3. C, moving the code into `desktop_self_update` (≈ 5–6 days), only
       when a second app needs it;
    4. D, Spanime adopts it when that helps Spanime.
  - `release.json`, shared with Spanime:
    `{"schema": 1, "minimumVersion"?, "message"?, "files": {<platform>:
    {"name", "sha256", "size", "signature"}}}` (`?` = optional).
- More audio-only reciters through the STT tool (same steps as Fatih).
- Montreal Forced Aligner Hafs model as a word-edge refinement, if needed.
- Offline caching of surah audio.
