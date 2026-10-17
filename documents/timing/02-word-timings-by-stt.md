# 02 · Word timings by speech model (STT forced alignment)

For reciters with no published timings (Fatih Seferagic), word timings are
made **once, offline, on a PC** and read by the app as local files.
Tool: [`tool/stt`](../../tool/stt/README.md), which has the setup and run
steps. It writes to `%APPDATA%\Tilawa\timings`, where the app looks first.
Timings meant for everyone are copied into `assets/timings/` and ship with
the app.

## Why forced alignment, not transcription

The text is known. Instead of asking a model *what* is said, we ask *when*
each known letter is said: a CTC speech model scores every letter every
20 ms, and `torchaudio.functional.forced_align` finds the best path of the
surah's letters through those scores. Elongations (madd) are just letters
held for many frames.

## The pieces

| Piece | Choice | Why |
|---|---|---|
| Model | `rabah2026/wav2vec2-large-xlsr-53-arabic-quran-v_final` (Apache-2.0, 315M params, 1.26 GB) | Arabic specialist trained on ~1,100 h of Qur'an recitation (44 reciters); diacritized 56-letter vocabulary, so no romanization; author reports ~6% WER on unseen reciters |
| Aligner | `torchaudio.functional.forced_align` (torchaudio 2.11) | Still shipped after torchaudio's 2.9 cleanup; exact Viterbi |
| Runtime | Python 3.13 venv, torch 2.11.0+cu126 | cu126 is the newest PyTorch build that still supports the Quadro P1000 (Pascal sm_61); cu128+ dropped it |
| Audio | ffmpeg → 16 kHz mono float32, per surah, not kept | Disk is tight |
| Output | `out\<reciter>\<surah:03>.json`, Tarteel QUL format | The app already reads QUL's format |

Rejected (research, 2026-10-10): multilingual models (owner: Arabic
specialist only); Whisper family (word timestamps too coarse); cpfair
quran-align (no Windows); Zipformer phoneme models (non-commercial licence);
Montreal Forced Aligner Hafs model kept as a possible later refinement.

## Steps in `align.py`

1. Words from quran.com (`text_uthmani`, same numbering as the app).
2. Model in 30 s windows with 2 s context each side → log-probabilities.
3. Text mapped onto the model's letters: ٱ→ا, small high sukun → sukun,
   anything outside its vocabulary dropped; `|` between words.
4. The opening is unknown, so four alignments are scored — none, basmala,
   isti'adha, both — and the best kept (Fatih 67: basmala; Alafasy and
   Husary qdc files: none — both match what we know).
5. Word start = its first letter; end = next word's start (continuous
   recitation), or last letter + 300 ms before a pause > 600 ms.
6. Every time moved **100 ms earlier**: the model detects a word ~100 ms
   after it begins (measured, see below).

## Accuracy (vs quran.com's exact word timings)

| Recording | Within 100 ms | Within 200 ms | Wrong word lit | Verse starts |
|---|---|---|---|---|
| Alafasy 67 | 85% | 91% | 8.9% of the time | median 65 ms, worst 135 ms |
| Husary 36 (not tuned on) | 63% | 85% | 12.5% | reference is off, see below |

- Before the 100 ms shift, Alafasy was 39% within 100 ms; the signed error
  was +105 ms median — a constant delay, not noise.
- Husary's first-word-of-verse "errors" (+0.3–1.3 s) are quran.com's: its
  word 1 starts at the verse window's start, inside the silence before he
  speaks (gap measured at about −62 dB, his voice about −15 dB). Other
  words: median 46 ms.
- Fatih 67 (no reference exists): 333/333 words; verse ends agree with an
  independent pause-based analysis within 0.0–0.5 s; the owner listened and
  approved.

## Speed and cost

- 11× real time on the P1000: Al-Mulk (7 min) in 52 s end to end.
- Fatih's whole Qur'an: 24.4 h of audio, 3.45 GB of MP3s → model ≈ 2.2 h,
  ≈ 2.5–3 h with downloads.
- Disk: venv 4.3 GB, model 1.2 GB.

## Before running all of Fatih

- **Chunked alignment for long surahs.** `forced_align` keeps a frames ×
  letters table; Al-Baqarah (129 min) would need tens of GB. Align between
  verse anchors in pieces of a few minutes.
- **Spot-check by ear** a few verses per long surah, especially the opening
  letters (الم، كهيعص، يس، حم، ن) and any isti'adha.
- **Delete each MP3 after its surah** (`cache\`).
- **Ship the timings** with the app (assets) or host them; today the app
  reads a fixed local folder.
