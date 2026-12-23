# 03 · Research log

What was measured and tried, so nobody re-runs the same experiments. Dates
are 2026-10. Probes named here live in `tool/` (current) or
`documents/archive/pause-sync/` (removed).

## Sources and data quality

- **quran.com reciter ids (10-08).** Official lists show ~14 reciters;
  `/chapter_recitations/{id}` serves 158 ids (scan 1–400). On Al-Baqarah:
  18 have word timings, 26 verse timings, 107 none, 7 errors.
  **Fatih Seferagic is id 134** (`quran/fatih_seferagic/`), no timings.
- **Timings vs the audio actually served (10-09).** Checked timeline end
  against file length (size ÷ bitrate) for every verse-timed reciter on
  surahs 2, 36, 67. Maher (159): timings fit his `maher_256` recording
  (id 65) within ~2 s on 2/18/36/67/112, not the `year1440` file quran.com
  serves (e.g. 2: 6478 s vs 8076 s). A first scan also flagged Matroud,
  but that was wrong — his file has a varying bitrate; the player's length
  matched (7939 s vs 7940 s).
- **Tarteel QUL (10-09).** Same reciter ids; word timings for Maher (for
  the `year1440` file), Ghamdi (for Tarteel's copy), Fares Abbad, al-Banna
  — every verse of 2 and 67. No timings for Fatih (listed, empty).
- **Searched for Fatih timings (10-09), none found:** everyayah.com (no
  folder), mp3quran.net (not listed; its ayat_timing is verse-only),
  quran.com verse-by-verse recitations, alquran.cloud, QUL, QuranLab and
  Tadabur datasets.

## The opening basmala (10-08)

quran.com is inconsistent: basmala folded into verse 1's window (Maher,
Ghamdi), into verse 1's first *word* even in exact data, before verse 1
(Qatami 2: 0–3.7 s), or absent (Alafasy/Sudais qdc files). Detection by
pace (`basmala.dart`): on live data it found Maher 2/36/67/112/18 and
Ghamdi, and correctly nothing for Alafasy, Sudais, Qatami 112; "الم"
recited by name was not mistaken for a basmala.

**Again on 2026-12-23**, on 252 word-timed recordings (nine reciters, 28
surahs), 20 of Maher's and Ghamdi's verse-timed ones and 80 from QUL:
- The rule took long letters for a basmala: Alafasy's المر (13:1) lasts
  10.9 s, and 7 to 11.6 s with the other eight. No basmala is in any of the
  252 first words; the rule now finds none there.
- It still finds all 20 of Maher's and Ghamdi's, and their ends agree
  better: Maher's at 3.8 to 4.8 s in every surah (3.8 to 8.1 before).
- Fares Abbad's and al-Banna's QUL files have it in the first word in all
  20 surahs each. No threshold tells their كهيعص (13.9 s with the basmala)
  from a slow reciter's alone, so those two are listed.

## Words inside a verse, from text (10-09) — `tool/word_probe.dart`

Wrong-word-lit share, inside true verse windows, on word-timed reciters
left out of the references:

| Method | Average over 11 recordings |
|---|---|
| Letter count | 40.8% |
| Reference reciters' word shapes | 35.9% (kept) |
| Shapes + exact speech span | 15–43% per recording |
| Shapes + snapping to heard mid-verse pauses | worse (e.g. 46% → 66%), dropped |

## Pause-based sync for untimed audio (10-09) — removed

Idea: read loudness from MP3 frame headers, find pauses, align verses to
them by dynamic programming guided by reference reciters' verse shares.
Measured by aligning hand-timed recordings as if untimed:

- Letter-count spreading (the original estimate): 37–67% wrong-verse time.
- Fixed silence threshold: missed ~10% of verse ends (echo fills gaps);
  local-dip detection caught all of Alafasy's (worst 146 ms).
- Alafasy/Sudais word-timed files are stitched per-verse files with digital
  silence at every join — a misleading test set; continuous verse-timed
  recordings (Ghamdi, Qatami, al-Qasim) were used instead.
- Best tuning, with self-check (pace spread ≤ 0.18, two tunings agreeing
  ≥ 80%, ≥ 25% of ends on heard pauses): trusted results 4–11% wrong
  (Ghamdi 36/67, al-Qasim 67); rejected all bad ones (28–73% wrong) but
  also two good ones.
- Failed in practice: Fatih's Al-Baqarah (2 h 9 min, ~7 dB between speech
  and silence, 5,190 "pauses" for 286 verses) — reasonable settings put
  verse 41 ~50 s apart; the owner saw 2:41–43 merged.
- Landing mid-surah by matching a ±60 s window to the verse pattern: the
  best fit was usually wrong; margin over the one-verse-shifted rival
  1.00–1.23 on 53 landings. A pause every ~1.5 s makes a short pattern fit
  almost as well shifted by a verse.
- Bugs met on the way, worth remembering: a closure captured an
  unsendable `Completer` into `Isolate.run`; a defaulted `complete = true`
  made a 30 s partial envelope pass as a 2-hour surah and got cached; a
  relay using `add` instead of `addStream` ignored backpressure and pulled
  whole files.
- Outcome: removed on the owner's call; untimed recordings are audio only.
  Code archived in `documents/archive/pause-sync/`.

## Speech-model forced alignment (10-10) — adopted

See [02-word-timings-by-stt.md](02-word-timings-by-stt.md): Alafasy 67
85% of words within 100 ms (8.9% wrong-word time), Husary 36 63% / 12.5%,
Fatih 67 approved by ear.
