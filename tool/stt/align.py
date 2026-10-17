r"""Word timings for a Qur'an recitation by CTC forced alignment.

The text is known, so we don't transcribe: a Qur'an-trained Arabic wav2vec2
CTC model (rabah2026/wav2vec2-large-xlsr-53-arabic-quran-v_final, Apache-2.0)
says which letter sounds in every 20 ms frame, and torchaudio's
forced_align finds the best path of the known letters through those frames.
Word starts/ends follow from where each word's letters land.

    python align.py RECITER SURAH [--device cuda|cpu] [--truth]

RECITER/SURAH use quran.com's chapter-recitation ids (7 = Alafasy,
134 = Fatih Seferagic). Output: <out>/<reciter>/<surah>.json in Tarteel
QUL's surah_segments shape, which the Tilawa app reads. <out> defaults to
the folder the app looks in first (--out to change): %APPDATA%\Tilawa\timings
on Windows, ~/Library/Application Support/Tilawa/timings on macOS,
~/.local/share/tilawa/timings on Linux:
    {"audio": {"url": ...},
     "segments": {"67:1": {"time_from": ms, "time_to": ms,
                           "segments": [[word_pos, start_ms, end_ms], ...]}}}
--truth compares the result with quran.com's own word timings for that
reciter (only for reciters that have them) and prints the error.
"""

import argparse
import json
import os
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent


def default_out():
    """Where the Tilawa app looks for timings made on this machine."""
    if sys.platform == "win32":
        app_data = os.environ.get("APPDATA")
        return Path(app_data) / "Tilawa" / "timings" if app_data else ROOT / "out"
    if sys.platform == "darwin":
        return Path.home() / "Library" / "Application Support" / "Tilawa" / "timings"
    data = os.environ.get("XDG_DATA_HOME") or str(Path.home() / ".local" / "share")
    return Path(data) / "tilawa" / "timings"
os.environ.setdefault("HF_HOME", str(ROOT / "models"))

import numpy as np  # noqa: E402
import torch  # noqa: E402
import torchaudio.functional as F  # noqa: E402
from transformers import Wav2Vec2ForCTC, Wav2Vec2Processor  # noqa: E402

MODEL = "rabah2026/wav2vec2-large-xlsr-53-arabic-quran-v_final"
API = "https://api.quran.com/api/v4"
SR = 16000
FRAME_MS = 20  # wav2vec2: one frame per 320 samples at 16 kHz

# CTC fires a beat after a word actually starts. Measured on Alafasy 67
# against quran.com's word timings: +105 ms median; shifting by 100 ms took
# words within 100 ms from 39% to 85%. Checked on other reciters too.
DEFAULT_LEAD_MS = 100

BASMALA = "بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ"
ISTIADHA = "أَعُوذُ بِٱللَّهِ مِنَ ٱلشَّيْطَـٰنِ ٱلرَّجِيمِ"


def get_json(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def surah_words(surah):
    """[(verse_number, [word texts in quran.com position order])]."""
    d = get_json(f"{API}/verses/by_chapter/{surah}?words=true"
                 "&word_fields=text_uthmani&per_page=300")
    out = []
    for v in d["verses"]:
        words = [w["text_uthmani"] for w in v["words"]
                 if w["char_type_name"] == "word"]
        out.append((v["verse_number"], words))
    return out


def recitation(reciter, surah):
    return get_json(f"{API}/chapter_recitations/{reciter}/{surah}"
                    "?segments=true")["audio_file"]


def load_audio(url, cache):
    cache.parent.mkdir(parents=True, exist_ok=True)
    if not cache.exists():
        print(f"downloading {url}")
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=120) as r, open(cache, "wb") as f:
            while chunk := r.read(1 << 20):
                f.write(chunk)
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(cache), "-ac", "1", "-ar",
         str(SR), "-f", "f32le", "-"],
        check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32)


def emissions(audio, model, processor, device, win_s=30, pad_s=2):
    """Log-probabilities per 20 ms frame for the whole audio, computed in
    30 s windows with 2 s of context on each side (edges dropped)."""
    win, pad = win_s * SR, pad_s * SR
    hop = FRAME_MS * SR // 1000
    out = []
    for start in range(0, len(audio), win):
        a, b = max(0, start - pad), min(len(audio), start + win + pad)
        x = processor(audio[a:b], sampling_rate=SR,
                      return_tensors="pt").input_values.to(device)
        with torch.inference_mode():
            logits = model(x).logits[0].float()
        lp = torch.log_softmax(logits, dim=-1).cpu()
        keep_from = (start - a) // hop
        keep_to = keep_from + (min(start + win, len(audio)) - start) // hop
        out.append(lp[keep_from:keep_to])
    return torch.cat(out)


def normalize(word, vocab):
    """Map Uthmani spelling onto the model's letters (it was trained on
    plain-alif text): ٱ→ا, small high sukun → sukun, drop what it lacks."""
    w = word.replace("ٱ", "ا").replace("ۡ", "ْ")
    return "".join(c for c in w if c in vocab)


def build_targets(units, vocab):
    """units: [(verse_or_tag, word_pos, text)] → token ids and, per token,
    the index of its unit (-1 for the word delimiter)."""
    ids, owner = [], []
    for i, (_, _, text) in enumerate(units):
        letters = normalize(text, vocab)
        if not letters:
            continue
        if ids:
            ids.append(vocab["|"])
            owner.append(-1)
        for c in letters:
            ids.append(vocab[c])
            owner.append(i)
    return ids, owner


def align(lp, units, vocab):
    ids, owner = build_targets(units, vocab)
    targets = torch.tensor([ids], dtype=torch.int32)
    path, scores = F.forced_align(lp[None], targets, blank=0)
    spans = F.merge_tokens(path[0], scores[0].exp())
    assert len(spans) == len(ids), (len(spans), len(ids))
    first, last = {}, {}
    for k, s in enumerate(spans):
        u = owner[k]
        if u < 0:
            continue
        first.setdefault(u, s.start)
        last[u] = s.end
    total = float(scores[0].sum())
    return first, last, total


def word_timings(units, first, last, n_frames, lead):
    """Per unit (start_ms, end_ms). CTC fires briefly per letter, so a
    word's end is taken as the next word's start (recitation is
    continuous), capped where the next word is far away (a pause)."""
    order = sorted(first)
    out = {}
    for k, u in enumerate(order):
        start = max(0, first[u] * FRAME_MS - lead)
        own_end = (last[u] + 1) * FRAME_MS - lead
        nxt = (max(0, first[order[k + 1]] * FRAME_MS - lead)
               if k + 1 < len(order) else n_frames * FRAME_MS)
        end = nxt if nxt - own_end <= 600 else own_end + 300
        out[u] = (start, max(end, start + FRAME_MS))
    return out


def run(reciter, surah, device, truth, lead=DEFAULT_LEAD_MS, out_dir=None):
    t0 = time.time()
    verses = surah_words(surah)
    rec = recitation(reciter, surah)
    audio = load_audio(rec["audio_url"], ROOT / "cache" / f"{reciter}_{surah:03}.mp3")
    dur_s = len(audio) / SR
    print(f"surah {surah}: {len(verses)} verses, audio {dur_s:.0f} s")

    processor = Wav2Vec2Processor.from_pretrained(MODEL)
    model = Wav2Vec2ForCTC.from_pretrained(MODEL).to(device).eval()
    vocab = processor.tokenizer.get_vocab()
    t1 = time.time()
    lp = emissions(audio, model, processor, device)
    t2 = time.time()
    print(f"model: {t2 - t1:.1f} s for {dur_s:.0f} s of audio "
          f"({dur_s / (t2 - t1):.1f}x real time, {device})")

    body = [(v, p + 1, w) for v, words in verses for p, w in enumerate(words)]
    # What precedes verse 1 varies by recording: try each opening and keep
    # the one the audio fits best.
    openings = {"none": []}
    if surah not in (1, 9):
        openings["basmala"] = [("basmala", 0, w) for w in BASMALA.split()]
    openings["isti'adha"] = [("istiadha", 0, w) for w in ISTIADHA.split()]
    if surah not in (1, 9):
        openings["isti'adha+basmala"] = openings["isti'adha"] + openings["basmala"]
    best = None
    for name, pre in openings.items():
        units = pre + body
        first, last, score = align(lp, units, vocab)
        print(f"  opening {name:18} score {score:,.0f}")
        if best is None or score > best[0]:
            best = (score, name, units, first, last)
    _, name, units, first, last = best
    print(f"  → recording opens with: {name}")
    t3 = time.time()

    times = word_timings(units, first, last, lp.shape[0], lead)
    segments = {}
    for u, (v, pos, _) in enumerate(units):
        if not isinstance(v, int) or u not in times:
            continue
        key = f"{surah}:{v}"
        s, e = times[u]
        seg = segments.setdefault(key, {"segments": []})
        seg["segments"].append([pos, s, e])
    keys = sorted(segments, key=lambda k: int(k.split(":")[1]))
    for i, k in enumerate(keys):
        segs = segments[k]["segments"]
        segments[k]["time_from"] = segs[0][1] if i else 0
        segments[k]["time_to"] = (segments[keys[i + 1]]["segments"][0][1]
                                  if i + 1 < len(keys) else int(dur_s * 1000))
    result = {
        "audio": {"url": rec["audio_url"], "duration": round(dur_s)},
        "source": {"model": MODEL, "opening": name,
                   "aligner": "torchaudio.forced_align", "lead_ms": lead},
        "segments": {k: segments[k] for k in keys},
    }
    # Accuracy tests (--truth) go to eval/, so they never replace the real
    # timings of reciters that have them; out_dir is what the app reads.
    base = ROOT / "eval" if truth else Path(out_dir or default_out())
    out = base / str(reciter) / f"{surah:03}.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(result, ensure_ascii=False), encoding="utf-8")
    print(f"wrote {out}  (alignment {t3 - t2:.1f} s, total {time.time() - t0:.0f} s)")

    if truth:
        compare(result, rec)


def compare(result, rec):
    """Against quran.com's word timings for the same recording."""
    true = {t["verse_key"]: {s[0]: s[1] for s in t.get("segments") or []
                              if isinstance(s, list) and len(s) >= 3}
            for t in rec["timestamps"]}
    starts = []
    for key, seg in result["segments"].items():
        for pos, s, _ in seg["segments"]:
            t = true.get(key, {}).get(pos)
            if t is not None:
                starts.append(abs(s - t))
    if not starts:
        print("no reference word timings for this recording")
        return
    a = np.array(starts)
    print(f"word starts vs quran.com ({len(a)} words): median {np.median(a):.0f} ms, "
          f"p90 {np.percentile(a, 90):.0f} ms, within 100 ms {np.mean(a <= 100):.0%}, "
          f"within 200 ms {np.mean(a <= 200):.0%}, within 500 ms {np.mean(a <= 500):.0%}")
    def word_at(segs, ms):
        cur = None
        for s in sorted(segs, key=lambda x: x[1]):
            if s[1] > ms:
                break
            cur = s[0]
        return cur
    wrong = total = 0
    for t in rec["timestamps"]:
        segs = [s for s in t.get("segments") or [] if isinstance(s, list) and len(s) >= 3]
        mine = result["segments"].get(t["verse_key"], {}).get("segments", [])
        if not segs:
            continue
        for ms in range(int(segs[0][1]), int(segs[-1][2]), 20):
            total += 1
            wrong += word_at(mine, ms) != word_at(segs, ms)
    print(f"wrong word lit: {wrong * 100 / max(total, 1):.1f}% of the time")
    vs = []
    for t in rec["timestamps"]:
        k = t["verse_key"]
        segs = t.get("segments") or []
        if k in result["segments"] and segs and len(segs[0]) >= 3:
            vs.append(abs(result["segments"][k]["segments"][0][1] - segs[0][1]))
    v = np.array(vs)
    print(f"verse starts: median {np.median(v):.0f} ms, worst {v.max():.0f} ms, "
          f"within 500 ms {np.mean(v <= 500):.0%}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("reciter", type=int)
    ap.add_argument("surah", type=int)
    ap.add_argument("--device", default="cuda" if torch.cuda.is_available() else "cpu")
    ap.add_argument("--truth", action="store_true")
    ap.add_argument("--lead", type=int, default=DEFAULT_LEAD_MS,
                    help="ms to move every word earlier (CTC delay)")
    ap.add_argument("--out", default=None,
                    help="output folder (default: the folder the app reads, "
                         "e.g. %%APPDATA%%\\Tilawa\\timings on Windows)")
    a = ap.parse_args()
    run(a.reciter, a.surah, a.device, a.truth, a.lead, a.out)
