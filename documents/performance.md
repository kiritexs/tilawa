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
- the spoken word's bloom is drawn once into an image and faded (drawn
  live again from 2026-11-19: see that day below);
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

## 2026-11-18: the panels (frosted glass)

The surah, verse, reciter, settings and hifz panels all sit on
`FrostedPanel`: a backdrop blur (sigma 30) over the stage.

**How it was measured.** A temporary probe, compiled into a profile build
(`flutter build windows --profile`, the exe started directly), opened
each panel in turn with nothing opened by hand: 3 s to settle, then 12 s
measured, with a closed-panel window between panels; the whole round
paused, then again reciting. Frames per second and raster time per
frame came from the engine's frame timings inside the app
(`SchedulerBinding.addTimingsCallback`). GPU 3D and process CPU came
from Windows' counters, one sample a second (about 12 per window).
Full-player window at its default size (440 × 580), Tilawa in front.

Between windows of the same state in the same run, the closed-panel
reading varied: reciting, 26-37% GPU.

Runs during which a game was running (seen in a screen capture taken
during each run) were discarded; see the notes under the tables.

**Blur or no blur** (one build each, the same evening):

| | Blur 30 (as shipped) | No blur |
|---|---|---|
| GPU 3D, paused: closed / open | 4.3-5.7% / 10.7-14.7% | 4.2-5.2% / 6.4-8.2% |
| GPU 3D, reciting: closed / open | 30.2-36.4% / 42.1-66.5% | 31.8-35.6% / 37.0-44.8% |
| Frames/s, reciting, panel open | 46-108 | 64-97 |

With a panel open, the stage behind it (the aurora, the word sweep, the
progress bar) kept drawing frames, and every frame drew the blur again.

**A smaller blur** (one build, the variant chosen at launch):

| Blur sigma | GPU 3D, paused: closed / open | GPU 3D, reciting: closed / open | Frames/s, reciting, open | Raster time per frame, reciting, open |
|---|---|---|---|---|
| 30 (as shipped) | 4.2-4.6% / 9.8-12.1% | 31.5-35.0% / 42.9-51.8% | 49-74 | 11.5-17.8 ms |
| 20 | 4.6-5.8% / 10.8-17.9% | 30.1-37.2% / 46.8-64.0% | 60-92 | 9.3-14.5 ms |
| 10 | 4.6-5.6% / 10.0-13.7% | 32.4-32.8% / 42.3-45.1% | 54-63 | 13.3-15.2 ms |

Sigma 10: the paused round and the first two panels reciting (surahs,
verses) only. A game was open during that run (Discord showed it 36 s
in); from the third closed-panel window reciting, the closed-panel
frame rate fell from 93-105 to 61-67, and those windows were left out. A third variant,
the background blurred once into an image when the panel opens, was
measured only while a game was running, and those numbers were
discarded.

**Nothing behind an open panel moves** (as built): while a panel is
open, the playback clock (`PlaybackTime`), the aurora and the stage's
animations (`TickerMode`) stop; they start again when it closes. Two
builds, the same evening, with the same probe:

| Panel | Before: GPU 3D paused / reciting | Before: frames/s reciting | After: GPU 3D paused / reciting | After: frames/s reciting |
|---|---|---|---|---|
| None (closed) | 4.6-5.1% / 26.1-36.9% | 96-118 | 4.8-5.5% / 26.9-37.4% | 66-118 |
| Surahs | 11.2% / 59.8% | 97.2 | 0.0% / 0.1% | 0.2 |
| Verses | 10.4% / 59.6% | 97.4 | 0.0% / 0.6% | 0.0 |
| Reciters | 12.0% / 54.2% | 74.7 | 0.0% / 0.7% | 0.8 |
| Settings | 13.8% / 52.5% | 63.8 | 0.0% / 0.1% | 0.2 |
| Hifz | 10.3% / 64.8% | 99.5 | 0.0% / 0.0% | 0.0 |

Process CPU while reciting with a panel open: 116-119% of one core
before, 2-6% after. Paused, with a panel open: 0 frames a second after,
15 before (the aurora's rate).

**Moving the mouse, scrolling, opening** (2026-11-19, reciting only).
The same probe, now also driving a virtual mouse inside the app
(`GestureBinding.handlePointerEvent`, mouse pointer events): over each
open panel, 12 s of sweeping up and down the list (one move every 16 ms,
2 s each way), then 12 s of wheel scrolling (a 40 px notch every 100 ms,
2 s down, 2 s up). "Opening" is the 1.5 s after the panel was asked to
open (one or two GPU samples). One build each, the same night.

The two "still image" rows were measured with the probe only; they are
not built. In them the stage is captured into an image when the panel
opens, blurred once, and drawn behind the panel instead of the backdrop
blur; in the second, the stage is also not drawn (`Offstage`) while the
panel is open.

GPU 3D, panel open, for the surah, verse and reciter panels:

| Build | Still | Mouse moving | Scrolling | Opening | No panel |
|---|---|---|---|---|---|
| As shipped | 42.1-51.4% | 41.8-50.4% | 43.1-52.6% | 32.7-43.1% | 28.7-37.1% |
| Nothing behind moves (as built) | 0.0-0.1% | 38.6-51.8% | 61.4-63.6% | 21.7-25.1% | 34.1-37.1% |
| + still image | 0.0-0.7% | 26.8-33.7% | 37.6-44.6% | 16.5-28.0% | 26.8-31.3% |
| + still image, stage not drawn | 0.0% | 17.1-21.5% | 25.2-28.3% | 11.1-24.7% | 30.0-34.0% |

Frames per second in the same windows: as shipped 46-70 with a panel
open, whatever the mouse did; as built 59-83 moving the mouse and
101-108 scrolling; with the still image and the stage not drawn, 69-91
and 102-116.

The settings panel: moving the mouse along the probe's path drew no
frames in any build after the change; scrolling, 32.2% (as built),
22.3% and 18.0% (still image), against 40.0% as shipped. The hifz panel:
scrolling drew 0-2 frames in 12 s after the change; moving the mouse 9.5% (as
built), 7.9% and 4.6%, against 49.3% as shipped.

Not measured: the panels' close animation.

## 2026-11-19: the floating lyrics, memory and resizing

**How it was measured.** The same kind of probe as for the panels, in
profile builds started directly, with the variant chosen at launch. The
probe opened the floating lyrics while reciting and left them for 4
minutes (some runs 40 s), then resized the window 5 times: 6 s still,
then 6 s of size steps every 16 ms (width down by 40% and height up by
60 px over 1 s, and back). Private memory and GPU 3D came from Windows'
counters once a second; frames per second and raster time from the
app's frame timings. In one run the Dart VM was also asked every 20 s,
after a forced garbage collection, for its heap and its live objects.
Engine events (the timeline, through the VM service) were recorded in
separate runs; recording slows frames, so those numbers are for
comparing steps with each other only.

Frame rates while resizing differed from session to session: the code
as it was ran 19-26 frames/s in one and 10-18 in another.

**The Dart side.** Heap 15-22 MB throughout. The live counts of text
layouts, layers and tickers rose and fell with the verse; no count only
climbed; no `dart:ui` images were alive after a collection.

**Memory and GPU in the lyrics, by the spoken word's glow:**

| Glow | Private memory: lyrics opened, after 40 s, after 4 min | GPU 3D |
|---|---|---|
| Drawn once into an image per word (as built on 2026-10-30) | 450, 659, 875 MB | 35.2% |
| Drawn live (text shadows, faded through their colour) | 472, 436, 618 MB (520-560 most of the 4 min) | 36.6% |
| None | 229-307, 404-415 MB (40 s runs) | 33.0% (40 s) |
| The verse code of 2026-10-25 (glow drawn live, one fade layer per word, one copy of the verse) | 321, 460 MB (40 s run) | 50.3% (40 s) |

The first two rows are one session. In a second session (two builds,
the second also holding inactive code for a resize experiment, below)
the image glow reached 834 MB after 4 min at 27.1% GPU, the live glow
577 MB at 31.7%.

**Resizing the lyrics window** (frames per second during the 6 s of
resizing; still, the variants drew 70-122):

| Variant | Frames/s while resizing |
|---|---|
| As built (font size follows the window's height, every frame) | 19-26; 10-18 in another session |
| Font size fixed at 30 | 59-85 |
| Font size rounded to whole pixels | 21-30 |
| Font size rounded to 2 px | 16-38 |
| One copy of the verse instead of three | 13-32 |
| No glow | 26-46 |
| The verse code of 2026-10-25 | 12-42 |

Engine events while resizing, against the window still (the code as
built): presenting a frame (`FlutterCompositorPresentLayers`) 82 ms
against 0.24 ms; building the glyph atlas
(`TypographerContextSkia::CreateGlyphAtlas`) 0.5-1.6 ms against 0.16 ms;
new textures (`TexImage2DInitialization`) about 21 a frame against 6.

**A stretched picture while resizing, tried and not kept.** While the
window was being resized, the verse kept its last layout, was drawn once
into a picture (`SnapshotWidget`) and that picture was scaled by the
font's change; it was laid out again when the resizing rested for
150 ms. Against the code as built, in one session: 7-9 frames/s while
resizing against 11-13; GL command encoding 67 against 134 ms per
second; presenting a frame 196 against 82 ms.

**Memory after resizing** rose by 85-600 MB in every variant and was
partly given back over the next minute. Flutter's open issue
[#191050](https://github.com/flutter/flutter/issues/191050) ("High ram
usage on window resize with default new project", P2, Impeller)
reports a new Windows project going from 100 to 650 MB while resizing.

## What the Flutter 3.50 source says about the blur

Read in the local SDK (Flutter 3.50.0) on 2026-11-19.

- **Impeller scales an image down before blurring it**
  (`GaussianBlurFilterContents::CalculateScale`,
  `engine/src/flutter/impeller/entity/contents/filters/gaussian_blur_filter_contents.cc`):
  not at all for sigma 4 or less, otherwise by 4 / sigma rounded to a
  power of two, never below 1/16. Sigma 30 blurs at 1/8 of the size,
  20 at 1/4, 10 at 1/2.
- **`BackdropGroup` and `BackdropFilter.grouped`**
  (`packages/flutter/lib/src/widgets/basic.dart`): one backdrop layer
  shared by several backdrop filters; its documentation says this
  improves the performance of multiple backdrop filters. Tilawa has one
  backdrop filter on screen at a time.
- **`ImageFilter.blur(bounds: ...)`** (`dart:ui`): "bounded blur" mode,
  where samples outside the rectangle count as transparent, so colours
  next to a clipped area don't bleed into it ("iOS-style frosted
  glass"). Its documentation says nothing about cost.
- **`SnapshotWidget`** (`packages/flutter/lib/src/widgets/snapshot_widget.dart`):
  paints its child as an image while its controller's
  `allowSnapshotting` is true; its documentation names blurs among the
  expensive effects this is for, during short animations.

## What the code draws or runs every frame

From reading the code (2026-11-14). The last column says whether its
cost was measured on its own.

**Started every frame while reciting and visible:**

| Code | What it does each frame | Measured alone? |
|---|---|---|
| `PlaybackTime` (`playback_time.dart`) | A `Ticker` at the screen's rate, stopped while a panel is open; reads the clock through Riverpod (`ref.read`) | Yes: 16.6% of Dart samples, including the work below |
| `VerseStage._locate` (`verse_stage.dart`) | Two Riverpod reads, a timeline search (`locate`: binary search for the verse, then a walk through its words), sets the sweep's progress | Yes: 13.3% of Dart samples |
| `ProgressScrubber` (`progress_scrubber.dart`) | Rebuilds the bar and, in the full view, the time labels | No |
| The sweeping word (`word_view.dart`) | A `ShaderMask` (one layer) over the word plus 0.7 × font size of room on each side | No |

**On screen while frames are drawn:**

| Code | What it draws | Measured alone? |
|---|---|---|
| `VerseView` (`verse_view.dart`) | The verse three times; the recited and the upcoming copies each faded as one layer (`Opacity`) | Partly: removing the per-word layers they replaced is in the 2026-10-30 table |
| `VerseView` edge fade | A `ShaderMask` over the verse, only when it scrolls | No |
| The spoken word's glow (`word_view.dart`) | Two blurred text shadows (blur 0.75 and 0.22 × font size) under transparent glyphs, faded in (320 ms) and out (650 ms) through their colour | Against an image of the same glow: 2026-11-19 above |
| `AuroraBackground` (`aurora_background.dart`) | A quarter-size image made with `toImageSync` 30 times a second while reciting, 15 when paused, none while a panel is open, stretched over the window | Yes: `toImageSync` images 9.3 a second, 3.2 ms each, on the raster thread |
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
| `FrostedPanel` (`frosted_panel.dart`) | While a panel is open | A backdrop blur (sigma 30), drawn again on every frame; nothing behind the panel draws frames while it is open, but hovering and scrolling the panel do (measured: 2026-11-18 and 2026-11-19 above) |
| `UnlockCorner` (`unlock_corner.dart`) | While the lyrics or the mini view are locked | Asks for the cursor position every 120 ms |
| `SleepController` (`sleep_controller.dart`) | While a sleep timer runs | A timer every 500 ms |
