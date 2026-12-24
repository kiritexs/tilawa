# 01 · Architecture

Follows Spanime-refactor's target architecture, scaled down to a one-screen
app. Where this differs from Spanime it says why. How timings are chosen is
in [../timing/01-how-timing-works.md](../timing/01-how-timing-works.md).

## 1. Layers

```
  main.dart / app.dart     runApp after Bootstrap.start(); MaterialApp
  bootstrap/               composition root: builds every service once, in
                           order; binds provider seams; desktop wiring
        │ imports everything (it is the top)
        ▼
  presentation/ ─────────► domain/ ◄───────── data/
  screens, widgets,         entities, repository   datasources (remote,
  providers/controllers     contracts, rules       local), DTOs, mappers,
                            (pure Dart)            repository impls
        │                                             │
        └────────────────────┬────────────────────────┘
                             ▼
  core/   errors, network (ApiClient), storage (KeyValueStore),
          platform (audio, window, tray, hotkeys), theme
```

## 2. Rules (enforced by `test/architecture_test.dart`)

| Layer | Must not import |
|---|---|
| `domain/` | anything but `dart:*` and `domain/` — no Flutter, no packages |
| `core/` | `domain/`, `data/`, `presentation/`, `bootstrap/` |
| `data/` | `presentation/`, `bootstrap/` |
| `presentation/` | `data/`, `bootstrap/` |

Plus: only `core/storage/` touches SharedPreferences; only `core/network/`
touches `package:http`; no file over 600 lines (Spanime's budget).

`core/` sits below the domain here (Spanime lets core's pure part be
imported by domain). That's why `HotkeyService` takes a plain `KeyChord`
record, not the domain `Shortcut`: `bootstrap/desktop_wiring.dart` maps one
to the other.

## 3. Where things live

```
lib/
  bootstrap/   bootstrap.dart (startup order, which timing sources exist),
               desktop_wiring.dart (tray, hotkeys, window ← state;
               OS events → PlayerActions)
  core/        errors/failure.dart · network/{api_client,mp3_probe}.dart ·
               storage/{key_value_store,kept_copy}.dart (+ StorageKeys) ·
               platform/{audio_engine,window_service,tray_service,hotkey_service}.dart ·
               theme/app_tokens.dart (TilawaColors themes, SurahPalette,
               spacing/radius/motion) · app_typography.dart (QuranFace
               fonts) · app_theme.dart (AppTheme.of(colors))
  domain/
    entities/  quran (Surah, Verse, Word, Reciter) · recitation (Recitation,
               VerseTiming, WordSegment, SyncQuality) · app_settings ·
               shortcut · player_action
    repositories/repositories.dart   QuranRepository, SettingsRepository
    rules/     timeline       "who is saying which word now" (single source)
               basmala        finds a basmala folded into verse 1
               word_pacing    word placement for verse-timed reciters
               timing_estimates  rough text-based layout (audio-only seeks)
               arabic_text · search
  data/
    datasources/remote/  quran_remote_data_source (quran.com v4),
                         qul_remote_data_source (Tarteel QUL)
    datasources/local/   reciter_catalog (+ qulWordTimed, audioSubstitutes),
                         local_timings_source (tool/stt output, then assets/timings)
    models/ (wire + stored shapes) · mappers/ (the only DTO↔entity seam)
    repositories/        QuranRepositoryImpl (picks the timing source,
                         caches), SettingsRepositoryImpl
  presentation/
    providers/app_providers.dart   seams, bound in bootstrap, faked in tests
    player/     providers: PlayerController, PlayerState + PlaybackClock,
                PlayerActions + panel, reference_guide
                OverlayController (floating lyrics)
                screens/player_screen.dart (full, mini and overlay layouts)
                widgets: aurora, verse stage/view/word,
                stage_states (basmala, loading, problems, audio-only,
                untimed bar), mushaf_frame, overlay_lyrics, scrubber,
                transport, window bar, volume HUD
                player_labels.dart (all player wording, shared with the tray)
    library/    surah, verse and reciter pickers
    settings/   SettingsController, settings panel, shortcut recorder,
                theme picker, font picker
    widgets/common/  FrostedPanel, GlassIconButton, Pressable, Keycap,
                     SearchField, quran_text (pause-mark enlarging)
tool/   dev probes: resolve_probe (which source a reciter/surah uses),
        word_probe (word placement accuracy), basmala_probe
```

## 4. Decisions

- **Widgets from `material_ui`** (since Flutter 3.47; the framework's own
  `package:flutter/material.dart` is deprecated in 3.50, and
  `flutter analyze` flags it): import `package:material_ui/material_ui.dart`.
  Translations go through `appLocalizationsDelegates` (see "Arabic
  interface" in [../ui/02-features.md](../ui/02-features.md)).
- **Riverpod 3, no codegen.** Plain `Notifier`s; the app is too small for
  build_runner to pay for itself.
- **One dispatcher for intents.** Hotkeys, tray and buttons all call
  `PlayerActions.run(PlayerAction)`, so "next verse" has one implementation.
- **Settings are the source of truth for the window.** Mini/full and
  always-on-top are settings; `DesktopWiring` makes the window follow.
- **One frame clock.** `PlaybackClock` extrapolates the engine's ~150 ms
  position reports with a stopwatch; `PlaybackTime` runs the single clock
  (only while playing and visible). The verse stage rebuilds only when the
  spoken *word* changes; the sweep inside a word is a separate listenable,
  on its own layer.
- **Impeller everywhere, the renderer Flutter develops** (the default on
  desktop since 3.47; Skia is a fallback Flutter plans to remove). On
  Windows it costs Tilawa 3-5 times more per frame than Skia. Measured
  2026-11-14 on the owner's Intel UHD 630 at 120 Hz (profile build, main
  screen, in front): Impeller drew 23-37 frames a second with the raster
  thread at 83% of a core and 311 MB of memory; Skia (`--no-enable-
  impeller`) drew 75 with it at 51%, less GPU and 218 MB. The Dart side
  (build, layout, paint) was under 5% of a core either way: the cost is
  the renderer. The owner chose to stay on Impeller and make Tilawa
  cheaper on it (roadmap), rather than ship a fallback that's going away.
- **Cheap frames.** Impeller keeps no cache: every frame redraws
  everything, at the screen's rate while a word sweeps (120 Hz on the
  owner's screen). Measured on an Intel UHD 630 (2026-10-30), a frame
  went from ~32 ms of GPU time and ~40–60 drawing passes to ~5–8 ms and
  ~5 passes by:
  - fading the recited and the upcoming words as two layers, not one per
    word (`WordLayer`, the verse laid out three times);
  - drawing each word's bloom (blurred glyphs) once into an image. On
    Flutter 3.50 that saved 1-5 points of GPU and held about 250 MB
    more memory in the floating lyrics, so the bloom is drawn live
    again (2026-11-19);
  - painting the aurora at a quarter of the window's size, as an image
    stretched over it, 30 times a second while reciting and 15 when
    paused (`PacedFrames`);
  - fading the verse's edges only when it scrolls.

  The sweep itself stays on a `Ticker`: a timer-paced 60 fps cap stalled
  to 2 frames a second when Windows slowed the timers of an app not in
  front.

  While a panel is open, nothing behind it draws: the playback clock,
  the aurora and the stage's animations stop (`running` on
  `PlaybackTime`, `TickerMode` around the aurora and the stage). The
  panel's frosted glass blurs what is behind it on every frame drawn;
  with the stage moving, that was 52-65% of the GPU while reciting, and
  0-0.7% with it still (2026-11-18, see performance.md). Hovering or
  scrolling a panel still draws frames, each with the blur: 39-64% of
  the GPU in the surah, verse and reciter panels (2026-11-19).
- **`AudioEngine` is an interface** because the controller is tested
  against a fake. Nothing else got an interface it didn't need.
- **media_kit (libmpv)** for audio: streams with range requests, and
  Windows is first-class.
- **A start partway into a surah goes straight there** where the recording
  keeps to one bitrate (`Mp3Probe` reads up to seven small parts of it
  while the surah loads). Otherwise libmpv reads the file up to that
  moment. Measured on 2026-12-24, An-Nisa from 4:123 by Mahmoud Ali
  al-Banna, 55 minutes in: sound after 1.4 s against 16.2 s. The check
  took 0.3 s (median of 144 recordings, 36 reciters, surahs 3, 18, 36 and
  55; at most 1.7 s) and allowed 138 of them. What was then heard was
  within 40 ms of the exact place in 8 of 9 recordings compared, and
  0.13 s off in Husary's teaching one. Not allowed: variable bitrates
  (as-Sudais 3 and 4: calculated, 4 started in the wrong place), files
  marked as such (al-Juhany 3), and
  Muhammad Jibreel's, whose frames are all cut a little short (4 s off at
  the end of surah 18).
- **Settings are saved twice on Windows and Linux**: in
  shared_preferences' file, which is rewritten in place and so can be cut
  short by a power cut, and in `settings-copy.json` beside it, which is
  written whole and then put in place of the last one. A start that finds
  the first broken or empty takes them from the copy.
- **Global hotkeys pause while recording** a new one, so the old chord
  doesn't fire while you're replacing it.
- **Single instance**: a second launch surfaces the first window instead
  of adding a second tray icon. `windows/runner/main.cpp` on Windows, a
  unique GApplication in `linux/runner/my_application.cc`, and macOS's
  default behaviour.
- **One codebase, three desktops.** Platform differences stay in
  `core/platform/` (and the native runners): see
  [../platforms.md](../platforms.md). Presentation asks capabilities
  (`WindowService.canClickThrough`), never `Platform.isX`.
- **Colours come from the theme, never from code.** `TilawaColors` is a
  `ThemeExtension`; widgets read `context.colors`. Three palettes (Night,
  Light, Mushaf) with field-wise `lerp`, so switching animates.
- **Floating lyrics are a mode of the one window**, not a second window: a
  second Flutter window would be a second engine with no shared player
  state. Overlay state is not persisted, so a launch always shows the
  normal window and a click-through overlay can't lock the user out.
- **Honest sync.** A recitation is `words`, `verses` or `none`; the UI never
  highlights from a guess. `none` is the audio-only screen.

## 5. API notes

**quran.com v4**
- `/chapter_recitations/{reciter}/{surah}?segments=true` → `audio_url` and
  per-verse `timestamps` with `segments: [[wordPos, startMs, endMs], …]`.
  Times are **absolute in the surah file**. Some entries are malformed
  (`[1]`), some values are floats (`0.0`); `TimestampDtoMapper` filters.
- `/verses/by_chapter/{surah}?words=true&word_fields=text_uthmani&per_page=300`
  → one request for any surah. Drop `char_type_name == "end"` (the ayah
  number glyph); word `position` matches the segment's `wordPos`.
- The official reciter lists show ~14 reciters, but `/chapter_recitations`
  serves 158 ids; see the research log.

**Tarteel QUL**
- `/api/v1/audio/surah_segments/{id}?chapter=n&per_page=300` → `audio.url`
  and `segments: {"s:a": {time_from, time_to, segments}}`. Same reciter ids
  as quran.com. Timings belong to the URL it returns.
  `AudioFileDto.fromQul` normalises it into quran.com's shape. Licence and
  terms not yet reviewed.
