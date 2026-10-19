# Third-party notices

Tilawa's own code is under [LICENSE](LICENSE). Everything below belongs
to its owners and keeps its own terms; Tilawa's licence doesn't change
them.

## The Qur'an, text and audio

| What | From | Notes |
|---|---|---|
| Qur'an text (Uthmani), word glosses, surah info | [quran.com](https://quran.com) API v4 | Fetched at run time, never bundled |
| Recitation audio | quran.com, [quranicaudio.com](https://quranicaudio.com), Tarteel CDN | Streamed at run time. Recordings belong to the reciters and their publishers; Tilawa ships none |
| Word timings | quran.com, [Tarteel QUL](https://qul.tarteel.ai) | Read at run time for the reciters that have them |

## Fonts (`assets/fonts`)

| Font | Owner | Licence |
|---|---|---|
| Tilawa Hafs (`Tilawa-Hafs.otf`): KFGQPC Uthmanic Script HAFS v0.09, edited | King Fahd Glorious Qur'an Printing Complex | Free to use, copy and distribute; must not be sold. Edited with the project owner's stated rights; see [LICENSE-KFGQPC.txt](assets/fonts/LICENSE-KFGQPC.txt) |
| Amiri Quran | The Amiri Project Authors | SIL OFL 1.1. [OFL-AmiriQuran.txt](assets/fonts/OFL-AmiriQuran.txt) |
| Scheherazade New | SIL Global | SIL OFL 1.1, Reserved Font Names "Scheherazade" and "SIL". [OFL-ScheherazadeNew.txt](assets/fonts/OFL-ScheherazadeNew.txt) |

The interface font (Manrope) is loaded at run time by the `google_fonts`
package (SIL OFL 1.1).

## Word-timing tool (`tool/stt`)

| What | Licence |
|---|---|
| Model [`rabah2026/wav2vec2-large-xlsr-53-arabic-quran-v_final`](https://huggingface.co/rabah2026/wav2vec2-large-xlsr-53-arabic-quran-v_final), downloaded on first run | Apache-2.0 |
| PyTorch, torchaudio | BSD-3-Clause |
| Hugging Face Transformers | Apache-2.0 |
| ffmpeg (installed by the user) | LGPL/GPL |

## Flutter and Dart packages

Each package keeps its own licence (MIT, BSD-3-Clause or Apache-2.0); see
`pubspec.yaml` and each package's page on [pub.dev](https://pub.dev). The
main ones:
- `flutter_riverpod`;
- `media_kit` (with libmpv, LGPL);
- `window_manager`, `screen_retriever`, `tray_manager` and
  `hotkey_manager`;
- `shared_preferences`, `http` and `google_fonts`.
