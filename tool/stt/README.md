# Time a reciter's words (STT tool)

Some recitations have no word timings anywhere (Fatih Seferagic, for
example), so Tilawa can only play them "audio only". This tool makes the
timings on your own PC: it already knows the words of the surah, and a
Qur'an-trained Arabic speech model finds where each one is said in the
recording. The app then lights every word in sync.

It only times words. It doesn't transcribe or judge the recitation.

## 1. Set up (once)

You need:

- **Python 3.13** (Windows: `py -3.13 --version`; macOS/Linux:
  `python3.13 --version`);
- **ffmpeg** on your `PATH` (`ffmpeg -version`). Get it from
  <https://www.gyan.dev/ffmpeg/builds/> or `winget install ffmpeg` on
  Windows, `brew install ffmpeg` on macOS, `sudo apt install ffmpeg` on
  Linux;
- about **6 GB** of disk: about 4–5 GB for PyTorch and 1.3 GB for the
  model, which downloads on the first run.

From this folder (`tool\stt`):

```powershell
py -3.13 -m venv venv

# PyTorch. Pick ONE line:
#   NVIDIA GPU (much faster):
.\venv\Scripts\pip install torch==2.11.0 torchaudio==2.11.0 --index-url https://download.pytorch.org/whl/cu126
#   No NVIDIA GPU:
.\venv\Scripts\pip install torch==2.11.0 torchaudio==2.11.0 --index-url https://download.pytorch.org/whl/cpu

.\venv\Scripts\pip install -r requirements.txt
```

On **macOS or Linux** (bash), the same steps:

```bash
python3.13 -m venv venv
# Linux with an NVIDIA GPU: …/whl/cu126 instead of …/whl/cpu.
# macOS: plain `pip install torch==2.11.0 torchaudio==2.11.0` (CPU).
venv/bin/pip install torch==2.11.0 torchaudio==2.11.0 --index-url https://download.pytorch.org/whl/cpu
venv/bin/pip install -r requirements.txt
```

`venv`, the downloaded model (`models`) and the audio cache (`cache`)
stay in this folder. Git ignores all three.

## 2. Time a surah

```powershell
.\venv\Scripts\python align.py 134 67      # Windows
```

```bash
venv/bin/python align.py 134 67            # macOS / Linux
```

- `134` is the **reciter id**. These are quran.com's recitation ids, the
  same ones Tilawa uses (see the table below).
- `67` is the **surah number** (Al-Mulk).

The result goes to the folder Tilawa reads from, as
`134/067.json`:
- `%APPDATA%\Tilawa\timings` on Windows;
- `~/Library/Application Support/Tilawa/timings` on macOS;
- `~/.local/share/tilawa/timings` on Linux.

Tilawa looks there first, so restart it and the reciter is word-synced. (A
recitation it has already loaded is kept until it restarts.) Nothing else
needs configuring.

| Option | What it does |
|---|---|
| `--device cpu` | Forces the CPU (the GPU is used when there is one) |
| `--out D:\somewhere` | Writes somewhere else (point the app at it with the `TILAWA_TIMINGS_DIR` environment variable) |
| `--lead 100` | How many ms to move every word earlier (default 100; the model hears a word ~100 ms after it starts) |
| `--truth` | Accuracy test: for a reciter that *already has* quran.com timings, compares ours to theirs and prints the error. Writes to `eval\`, never to the app's folder |

### Reciter ids

Pick a reciter in the app; the id is quran.com's chapter-recitation id.
Common ones:

| Id | Reciter |
|---|---|
| 134 | Fatih Seferagic |
| 7 | Mishari Rashid al-`Afasy |
| 6 | Mahmoud Khalil Al-Husary |

The full list is in `lib/data/datasources/local/reciter_catalog.dart`.

### A whole reciter

```powershell
foreach ($s in 1..114) { .\venv\Scripts\python align.py 134 $s }
```

```bash
for s in $(seq 1 114); do venv/bin/python align.py 134 "$s"; done
```

Each MP3 is cached in `cache\`; delete that folder afterwards to get the
space back.

## How long it takes

On a modest laptop GPU (Quadro P1000) the tool runs about **11× faster
than real time**:
- a 7-minute surah takes about 40 seconds;
- a whole Qur'an recitation (25–30 h of audio) takes about 2.5–3 h.

On a CPU, expect a few times slower.

**Known limit:** the longest surahs (Al-Baqarah at 2 h 9 min, and also
An-Nisa, Al Imran, Al-A'raf and Al-An'am) can run out of memory, because
the alignment step isn't chunked yet. See
[documents/roadmap.md](../../documents/roadmap.md).

## How accurate it is

Tested against quran.com's own timings for reciters that have them:

| Test | Words within 100 ms | within 200 ms | Wrong word lit |
|---|---|---|---|
| Alafasy, Al-Mulk | 85% | 91% | 8.9% of the time |
| Husary, Ya-Sin (not tuned on) | 63% | 85% | 12.5% |

Earlier text-based guesses lit the wrong word 36–50% of the time. How it
works, and everything tried along the way, is in
[documents/timing/02-word-timings-by-stt.md](../../documents/timing/02-word-timings-by-stt.md).

## Sharing timings

Timings you make are plain JSON files. If you'd like a reciter's timings
to ship with Tilawa for everyone, see
[CONTRIBUTING.md](../../CONTRIBUTING.md).

## Credits

- Model: [`rabah2026/wav2vec2-large-xlsr-53-arabic-quran-v_final`](https://huggingface.co/rabah2026/wav2vec2-large-xlsr-53-arabic-quran-v_final)
  (Apache-2.0).
- Aligner: `torchaudio.functional.forced_align` (PyTorch, BSD).
- Text and recordings: quran.com.
