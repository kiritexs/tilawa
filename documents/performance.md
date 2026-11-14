# Performance: what was measured

Measurements only, with how and under what conditions they were taken.
Decisions are recorded elsewhere (the architecture doc, the roadmap);
the open question is listed in the roadmap.

All numbers are from the owner's Windows PC: Intel UHD 630 (integrated
GPU), 120 Hz screen, 12 logical cores. "Profile build" means
`flutter run --profile -d windows`.

## How it was measured

- **Frame timings:** the engine's timeline, read through the Dart VM
  service from a profile build (events `Animator::BeginFrame`, `BUILD`,
  `LAYOUT`, `PAINT`, `GPURasterizer::Draw`, `Canvas::saveLayer`,
  `RenderPassGLES::EncodeCommandsInReactor` and the rest).
- **Dart CPU:** the VM's CPU samples (1 ms sampling period), counted per
  function including callees.
- **Whole-process numbers:** Windows' own counters, read with
  PowerShell: process CPU time, GPU engine "3D" utilisation (the figure
  Task Manager shows), private memory.
- **Per-thread CPU:** each thread's CPU time over 5 s, matched to the DLL
  its code starts in.
- **The owner's own readings:** Task Manager, and DevTools captures.

Debug builds were not used for numbers: a debug run showed a 193 MB Dart
heap and garbage collection about every second, where profile runs
showed 18-26 MB and no collection in 8 s.

## 2026-10-30: Flutter 3.44, Impeller (OpenGL ES)

Profile build. Floating lyrics with a 75% plate unless noted.

| What | Frames/s | GPU time per frame (mean / p90 / max) | Drawing passes per frame | Memory |
|---|---|---|---|---|
| Lyrics, one fade layer per word (as shipped then) | 1.7 | 32.0 / 63.9 / 77.2 ms | ~61 | 598 MB |
| Lyrics, per-word fade layers removed (test build; showed dots where letters join) | 26.6 | 4.9 / 10.7 / 14.7 ms | ~6.5 | 374 MB |
| Full player, per-word fade layers removed | 14.6 | 32.5 / 47.3 / 75.9 ms | ~31 | |
| Full player, after the changes listed below | 33.5 (83 in one 4 s capture) | 7.9 / 9.7 / 14.6 ms | ~5 (8 save-layers) | 332 MB |
| Full player, paused, before any change | 14.2 | 16.5 / 29.4 / 37.7 ms | (40 save-layers) | |

Changes made between the first and the last row (each is in the code):
- the recited and the upcoming words fade as two layers, not one per
  word (`WordLayer`, the verse laid out three times);
- the spoken word's bloom is drawn once into an image and faded;
- the aurora is painted at a quarter of the window's size into an image,
  30 times a second while reciting and 15 when paused;
- the verse's edges fade only when it scrolls.

The owner's Task Manager readings in that period:
- before: floating lyrics while reciting, 44% GPU; memory 468-932 MB.
  Over one minute the private memory moved between 875 and 949 MB.
- after the word-layer change: floating lyrics 25-35% GPU while
  reciting, 0% paused; full player ~20% paused, ~60% reciting (before
  the aurora change); memory ~300 MB lyrics, 500+ MB full player.

Other tests that day:
- **A timer-paced 60 fps cap for the word sweep** (`PacedFrames`, which
  waits on Dart timers between frames) let the floating lyrics fall to
  1.7 frames a second while Tilawa was not the app in front. The same
  view on a `Ticker` drew 26.6. The sweep went back to the `Ticker`.
- **Dart's timer precision:** 60 timers of 10 ms in a Dart command-line
  program fired after 10.6-17.5 ms (median 11.9 ms).

## 2026-11-14: Flutter 3.50, Impeller (OpenGL ES, "OpenGLESSDF")

Profile build, full player (main screen). Two runs were taken with
Tilawa in front; their frame rates differed (24.3 and 36.8 frames/s).

**Tilawa not in front, reciting:**

| What | Measured |
|---|---|
| Frames | 32.8 per second |
| UI-thread frame work (`Animator::BeginFrame`) | mean 0.46 ms, p90 0.56 ms |
| GPU time per frame (`GPURasterizer::Draw`) | mean 2.34 ms, p90 3.83 ms |
| Save-layers | ~8 per frame |
| Dart heap | 22-23 MB, no garbage collection in 8 s |

Dart CPU samples in that run (share of 1,257 samples, including
callees):

| Function | Share |
|---|---|
| Frame drawing (`drawFrame`) | 21.7% |
| `_PlaybackTimeState._publish` (the per-frame clock) | 16.6% |
| `_VerseStageState._locate` (which word is spoken) | 13.3% |
| `PipelineOwner.flushLayout` | 7.2% |
| `PipelineOwner.flushPaint` | 6.7% |
| `ProviderContainer.read` (Riverpod) | 4.6% |
| `RenderWrap.paint` | 2.9% |

Inside `_locate` (169 samples in a second capture): `locate()` 63,
setting the sweep's progress 52, Riverpod reads 36, its own code 10.

**Tilawa in front:**

| What | Measured |
|---|---|
| Frames | 24.3 per second |
| UI-thread frame work | mean 1.53 ms (build 0.06, layout 0.20, paint 0.80, compositing 0.14) |
| GPU time per frame | mean 6.44 ms, p90 8.38 ms, max 12.72 ms |
| Process CPU | 121% of one core (10% of the CPU) |
| GPU 3D (Task Manager) | 25-28% |
| Private memory | 311 MB |

CPU per thread (the same run):

| Thread (DLL it starts in) | Share of one core |
|---|---|
| Flutter raster thread (`flutter_windows.dll`, above-normal priority) | 83-84% |
| Main thread (`tilawa.exe`; on this Flutter the UI work runs here) | 24-25% |
| Other Flutter threads | 7% and less |
| libmpv (audio) threads | 2% and less |

The engine's own events on the raster thread (a third capture, in front,
36.8 frames/s) added up to about 25% of a core: drawing ~206 ms per
second, images made with `toImageSync` ~29 ms per second (9.3 a second,
3.2 ms each), presenting ~18 ms per second. The thread used 83%, so
about 58% of a core went to work the engine's events do not cover.

Tilawa's window was not "layered" (extended style 0x108: topmost, not
`WS_EX_LAYERED`), so frames did not go through the layered-window copy.

## 2026-11-14: the same screen with Skia

Profile build with `--no-enable-impeller`, full player, in front. The
engine's events confirmed Skia (`SkiaUnrefQueue`, `RasterCacheFlow`).
The mouse was moving during the reading.

| What | Impeller (in front) | Skia (in front) |
|---|---|---|
| Frames per second | 24.3-36.8 | 74.7 |
| Raster thread | 83-84% of a core | 51% of a core |
| Main / UI thread | 24-25% | 36% |
| Process CPU | 121% of a core | 117% of a core |
| GPU 3D (Task Manager) | 25-28% | 19-25% |
| Private memory | 311 MB | 218 MB |

The owner chose to stay on Impeller (see the architecture doc).

## What the code draws or runs every frame

From reading the code (2026-11-14). The last column says whether its
cost was measured on its own.

**Started every frame while reciting and visible:**

| Code | What it does each frame | Measured alone? |
|---|---|---|
| `PlaybackTime` (`playback_time.dart`) | A `Ticker` at the screen's rate; reads the clock through Riverpod (`ref.read`) | Yes: 16.6% of Dart samples, including the work below |
| `VerseStage._locate` (`verse_stage.dart`) | Two Riverpod reads, a timeline search (`locate`: binary search for the verse, then a walk through its words), sets the sweep's progress | Yes: 13.3% of Dart samples |
| `ProgressScrubber` (`progress_scrubber.dart`) | Rebuilds the bar and, in the full view, the time labels | No |
| The sweeping word (`word_view.dart`) | A `ShaderMask` (one layer) over the word plus 0.7 × font size of room on each side | No |

**On screen while frames are drawn:**

| Code | What it draws | Measured alone? |
|---|---|---|
| `VerseView` (`verse_view.dart`) | The verse three times; the recited and the upcoming copies each faded as one layer (`Opacity`) | Partly: removing the per-word layers they replaced is in the 2026-10-30 table |
| `VerseView` edge fade | A `ShaderMask` over the verse, only when it scrolls | No |
| `_Bloom` (`word_view.dart`) | An image of the word's blurred glyphs, faded in (320 ms) and out (650 ms); drawing it repaints the verse's area, and each fade frame builds a `TextPainter` | No |
| `AuroraBackground` (`aurora_background.dart`) | A quarter-size image made with `toImageSync` 30 times a second while reciting, 15 when paused, stretched over the window | Yes: `toImageSync` images 9.3 a second, 3.2 ms each, on the raster thread |
| `MushafFrame` (`mushaf_frame.dart`) | Two rounded rectangles and corner stars (Mushaf theme) | No |
| Transport play button (`transport_bar.dart`) | A blurred shadow (`BoxShadow`, blur 22) | No |
| Scrubber knob (`progress_scrubber.dart`) | A blurred circle (`MaskFilter.blur`), only while hovered | No |
| Mini view (`player_screen.dart`) | The scrubber at 55% opacity (one layer) at rest | No |
| Floating lyrics, plate under 60% (`overlay_lyrics.dart`) | Three blurred shadows (blur 2, 6 and 14) behind every word | No |

**Running only in some states:**

| Code | When | What it does |
|---|---|---|
| `BasmalaCard` (`stage_states.dart`) | While the basmala card shows | A 2.6 s "breathing" animation at the screen's rate, with a blurred text shadow (blur 0.8 × font size) |
| `ModeVeil` (`mode_transition.dart`) | Switching modes (0.3 s) | An `Opacity` over the whole window; at rest opacity 1 adds no layer |
| `FrostedPanel` (`frosted_panel.dart`) | While a panel is open | A backdrop blur (sigma 30) |
| `UnlockCorner` (`unlock_corner.dart`) | While the lyrics or the mini view are locked | Asks for the cursor position every 120 ms |
| `SleepController` (`sleep_controller.dart`) | While a sleep timer runs | A timer every 500 ms |
