# 00 · The brief

## The original request (2026-10-08), in substance

> A new Flutter app for Windows that works as a tray / mini app. Its whole
> job is to play Qur'an audio, using the same quran.com API as Huda, with:
> a way to choose the reciter; editable hotkeys for play, skip, etc.; and the
> verse shown word by word — only the verse — lighting each word as the
> reciter says it, using the timeline from the API. Anything more is up to
> us. Free hand on name, folder and design: the best UI, one that beats the
> Spotify and Apple Music lyrics views. Don't overspend quota.

And, early on: **use the architecture of `Spanime-refactor`** (the
owner's other Flutter project, private; its `documents/architecture/`):
layered `core / data / domain / presentation`, a `bootstrap/` composition
root, a pure-Dart domain, one HTTP path, one storage path, no
over-engineering, guarded by an architecture test.

## Later requests that shaped the app

- More reciters, reciter search, and a way to jump to a verse (2026-10-08).
- Find Fatih Seferagic (فاتح سيفرجيك) — he is id 134, with no timings.
- Handle the opening basmala for verse-timed reciters (Maher's 2:1 lit
  words during the basmala).
- Make approximate sync accurate → a pause-based sync was built, measured,
  and finally **removed** ("it won't work good"): untimed recordings are
  now **audio only**, with a "Show text" button (2026-10-09).
- Don't download whole surahs just to sync.
- Search other sources for better timings → Tarteel QUL gives word timings
  for Maher, Ghamdi, Fares Abbad and al-Banna.
- Use a speech model, **Arabic specialist only**, running on the owner's PC,
  producing **word timings only** → [`tool/stt`](../../tool/stt/README.md) (2026-10-10). Tested on one
  surah (Fatih, Al-Mulk) and approved.
- Document everything, then improve the UI: fix the cramped header and
  footer, floating lyrics, verse context and flow, a mushaf look with
  themes, and better Qur'an fonts for the owner to judge (2026-10-10) →
  [../ui/01-ui.md](../ui/01-ui.md).
- Run the rest of Fatih before launch.
