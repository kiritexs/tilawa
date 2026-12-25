# 01 · How timing works

Every recitation ends up as a `Recitation` with a `SyncQuality`:

| `SyncQuality` | Meaning | What the listener sees |
|---|---|---|
| `words` | the exact moment of every word | word-by-word highlight |
| `verses` | exact verse windows; words placed by estimate | verse changes on time, the word sweep is approximate |
| `none` | no usable timings | audio-only screen; "Show text" gives unsynced text moved with ← → |

## 1. Where timings come from (in order)

`QuranRepositoryImpl.recitation(reciterId, surah)` tries, first hit wins:

1. **Local files** (`<reciter>/<surah:03>.json`), made by the
   speech-model tool ([02-word-timings-by-stt.md](02-word-timings-by-stt.md)).
   They're used only if they contain word timings. Two places are checked:
   - the user's own: `%APPDATA%\Tilawa\timings`, or `TILAWA_TIMINGS_DIR`;
   - shipped with the app: `assets/timings/` (one pubspec line per reciter
     folder). Today this is Fatih Seferagic, Al-Mulk.
2. **Tarteel QUL** — only for `qulWordTimed` (Maher 159, Ghamdi 13, Fares
   Abbad 14, al-Banna 129): word timings quran.com lacks. The audio played
   is the URL QUL returns (Ghamdi's is Tarteel's own copy).
   And for `qulWordTimedSurahs`, 17 single surahs whose quran.com timings
   don't follow the voice (see "Timings checked against the sound" below).
   If QUL is down, these are audio only.
3. **quran.com** — `/chapter_recitations`. For Maher, if QUL is down,
   `audioSubstitutes` plays his `maher_256` recording (id 65), the one his
   quran.com timings actually fit.

**Left out.** `wrongTimings` (Basfar, Husary's radio recording, Minshawi's
mujawwad) and `wrongSurahTimings` (11 single surahs) have timings that
belong to another recording: only the audio is used. Minshawi's mujawwad
comes from `audioFolders`, because quran.com's 114 files for him answered
404 on 2026-12-25.

**Timings checked against the sound (2026-12-25).** A verse's start should
fall on a pause. For a moment picked at random that is so 20–35% of the
time.
- Lengths: the timings of all 35 other timed reciters, 114 surahs each,
  compared with the length of their audio.
- quran.com against QUL, verse by verse, for 11 word-timed reciters, 114
  surahs each; the surahs that differed most were measured. Examples, verse
  starts on a pause:

  | Surah | quran.com | QUL |
  |---|---|---|
  | Alafasy 78 | 15% | 97% |
  | Alafasy 37 | 28% | 99% |
  | Sudais 4 | 32% | 99% |
  | Minshawi (murattal) 13 | 29% | 100% |
  | Tunaiji 14 | 27% | 100% |

- al-Mulk was measured for all 35, Yaseen and an-Naba too for the 17
  verse-timed ones: 16 of them follow the voice in both. Juhany's an-Naba
  is unclear (46%). Their other surahs were checked by length only.
- AbdulBaset's mujawwad, on quran.com, starts most verses about a second
  before he does (78, 93); QUL's are on the pause there.

Results are cached for the app's lifetime, except one that settled for less
because a better source couldn't be reached: that one is asked for again
at a load more than five minutes later.

**Verse order.** `inVerseOrder` (`verse_windows.dart`) puts every timeline
in verse order. quran.com sends Minshawi's mujawwad out of order in 93
surahs of 114 (Yaseen's list starts at verse 15), and a few windows are
wrong: his 67:26 starts before 67:24, and Tunaiji's 13:1 and 13:2 share
one. A window that starts before the verse before it gets the time its
neighbours leave, its words placed by estimate. One that ends before it
starts (Maher's verse-timed 13:42) shares the time up to the next good
start. Checked on 278 recordings from quran.com, 2026-12-24: 4 had such
windows, and all 278 came out in rising order.

## 2. What happens on load (`PlayerController`)

1. Verses + recitation are fetched together.
2. **Verse-timed** recordings get words placed by `withEstimatedWords`,
   shaped by how the reference reciters (Alafasy, Sudais, Husary, Minshawi,
   AbdulBaset) divide each verse among its words (`referenceShapesFor` →
   `word_pacing.dart`).
3. **Basmala** — `carveOutBasmala` finds a basmala folded into verse 1 (by
   comparing verse 1's length with the reciter's pace elsewhere) and moves
   verse 1's words after it; the stage shows a basmala card meanwhile.
   - Not when verse 1 starts 2.5 s or more into the file: the basmala is
     before it then (Dosari's surahs).
   - Fares Abbad's and al-Banna's QUL timings fold it in in every surah
     (`qulFoldsBasmala`), so there it isn't measured, only placed.
   - Surahs that open with disjointed letters need a clearer surplus where
     the source times words: a slow reciter's letters last as long as a
     quick one's letters and basmala.
4. The audio opens at the saved verse.
5. **Fit check** — once the audio's length has settled (1.2 s debounce: the
   first reported length can be a bitrate estimate), the timeline must end
   within max(15 s, 10%) of the audio. If not, the timings were made for a
   different recording (Maher 67 once: 325 s of timings for 507 s of audio)
   and the recitation becomes `none`.
6. **No timings** → `none`: a rough text-length layout is kept only to land
   near a chosen verse; nothing is highlighted from it.

Console (debug builds) prints one line per decision, e.g.
`[sync] reciter 134, surah 67: timings 417s vs audio 417s → synced`.

## 3. Reciter tiers (catalog of 59)

| Group in the picker | Reciters |
|---|---|
| Word by word | Alafasy, Sudais, Yasser Al-Dosari, AbdulBaset ×2, Minshawi, Husary ×2, Shuraym, Shatri, Hani ar-Rifai, Khalid al-Jalil, Khalifah Al-Tunaiji, Hadi Toure, **Maher, Ghamdi, Fares Abbad, al-Banna (via QUL)** |
| Verse timed | Qatami, Ajmy, al-Qasim, Baleela, Juhany, Ali Jaber, Jibreel, Budair, Bukhatir, Matroud, Sahl Yassin, Aziz Alili, Alaqmi, Souasi, Mostafa Ismail, Tablawi, Nauina |
| Audio only | **Fatih Seferagic** (word timings per surah as they're made), Minshawi (mujawwad), Husary (radio), Basfar, Huthaify, Muhaisni, Thubaity, Ayyub, Kalbani, Qahtani, Abkar… |

Left out on purpose: non-Hafs riwayat (the text shown is Hafs),
translation-interleaved recordings, kids-repeat editions, multi-imam
Makkah/Madinah sets, duplicates, and collections missing surahs. A reciter
lacking a surah shows "Not recorded by this reciter".

Per-surah exceptions are caught by the fit check (step 5), e.g. Souasi 67,
whose file looks truncated.

## 4. Inside a verse, for verse-timed reciters

Text can't place words precisely: measured on word-timed reciters left out
of the references, the wrong word is lit ~36% of the time with reference
shapes (41% by letter count), and even knowing the exact speech span it
stays 15–43%. Real word timings (QUL, or the STT tool) are the only fix.
