# Third-party notices

Tilawa's own code is under [LICENSE](LICENSE). Everything below belongs
to its owners and keeps its own terms; Tilawa's licence doesn't change
them.

## The Qur'an, text and audio

| What | From | Notes |
|---|---|---|
| Qur'an text (Uthmani), word glosses, surah info | [quran.com](https://quran.com) API v4 | Fetched at run time, never bundled |
| Translations, Tafsir al-Muyassar | quran.com API v4 | Fetched at run time. Each belongs to its translator or publisher |
| Recitation audio | quran.com, [quranicaudio.com](https://quranicaudio.com), Tarteel CDN | Streamed at run time. Recordings belong to the reciters and their publishers; Tilawa ships none |
| Word timings | quran.com, [Tarteel QUL](https://qul.tarteel.ai) | Read at run time for the reciters that have them |

## Fonts (`assets/fonts`)

| Font | Owner | Licence |
|---|---|---|
| Tilawa Hafs (`Tilawa-Hafs.otf`): KFGQPC Uthmanic Script HAFS v0.09, edited | King Fahd Glorious Qur'an Printing Complex | Free to use, copy and distribute; must not be sold or modified. Edited for correct mushaf rendering; KFGQPC could not be reached for permission. See the README's Qur'an font notice and [LICENSE-KFGQPC.txt](assets/fonts/LICENSE-KFGQPC.txt) |
| Amiri Quran | The Amiri Project Authors | SIL OFL 1.1. [OFL-AmiriQuran.txt](assets/fonts/OFL-AmiriQuran.txt) |
| Scheherazade New | SIL Global | SIL OFL 1.1, Reserved Font Names "Scheherazade" and "SIL". [OFL-ScheherazadeNew.txt](assets/fonts/OFL-ScheherazadeNew.txt) |

The interface fonts, Manrope and Noto Kufi Arabic, are loaded at run time
by the `google_fonts` package (both SIL OFL 1.1).

## Word-timing tool (`tool/stt`)

| What | Licence |
|---|---|
| Model [`rabah2026/wav2vec2-large-xlsr-53-arabic-quran-v_final`](https://huggingface.co/rabah2026/wav2vec2-large-xlsr-53-arabic-quran-v_final), downloaded on first run | Apache-2.0 |
| PyTorch, torchaudio | BSD-3-Clause |
| Hugging Face Transformers | Apache-2.0 |
| ffmpeg (installed by the user) | LGPL/GPL |

## Flutter and Dart packages

Each keeps its own licence; see `pubspec.yaml` and each package's page on
[pub.dev](https://pub.dev).

| Package | Licence |
|---|---|
| Flutter SDK, `material_ui`, `cupertino_ui`, `flutter_localizations`, `intl`, `http`, `path_provider`, `shared_preferences`, `google_fonts` | BSD-3-Clause |
| `flutter_riverpod` | MIT |
| `window_manager`, `screen_retriever`, `tray_manager`, `hotkey_manager`, `launch_at_startup` | MIT |
| `media_kit`, `media_kit_libs_audio` | MIT. The installers bundle media-kit's builds of libmpv and FFmpeg (LGPL), whose source and build scripts are at [media-kit/libmpv-win32-audio-build](https://github.com/media-kit/libmpv-win32-audio-build) (Windows; the repository declares no licence) and [media-kit/libmpv-darwin-build](https://github.com/media-kit/libmpv-darwin-build) (macOS; its playback builds are LGPL, only its "encoders" builds are GPL). On Linux, Tilawa uses the system's libmpv |
| `mimalloc` (memory allocator linked into the Linux build by `media_kit_libs_linux`) | MIT |
| `smtc_windows`, `flutter_rust_bridge` (Windows media controls) | MIT |
| `dbus` (Linux media controls, MPRIS; keeping the screen on) | MPL-2.0 |
| `win32` (Windows: keeping the screen on) | BSD-3-Clause |
| `app_self_update`, `steadfast_downloader` (updates: signature, download, install) | MPL-2.0 |
| `cryptography` (updates: Ed25519 signatures) | Apache-2.0 |
| `crypto` (updates: SHA-256) | BSD-3-Clause |
| `archive` (Linux updates: unpacking the release) | MIT |
| `package_info_plus` (updates: the running version) | BSD-3-Clause |
