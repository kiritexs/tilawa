# Archived: syncing untimed recordings from their pauses

Removed 2026-10-09 at the owner's request ("it won't work good"). Kept here
as `.txt` (not compiled) for reference — e.g. as a starting point for a
speech-model (STT / forced-alignment) approach.

What it did, and what was learned, is in
`documents/architecture/01-architecture.md` §8–§10:

- `mp3_envelope.dart` — loudness per MP3 granule from frame side info,
  without decoding.
- `pause.dart` — pause detection (local dips, echo-tolerant).
- `pause_alignment.dart` — DP aligning verses to pauses, guided by
  reference reciters' verse shares; self-checks (pace spread, agreement of
  two tunings, heard share).
- `audio_relay.dart`, `audio_envelope_source.dart` — loopback relay so the
  analysis reads the player's own download (with backpressure).
- `envelope_cache.dart`, `file_cache.dart` — on-disk envelope cache.
- `recording_analysis.dart` — progressive analysis on an isolate.
- `player_controller.dart`, `timing_estimates.dart` — the controller and
  rules as they were with the pipeline wired in.
- Probes and tests used to measure it.

Results in short: on hand-timed continuous recordings, trusted alignments
were 4–11% wrong-verse time; the self-check rejected every bad one tested
but also some good ones. It failed on noisy/long recordings (Fatih
Seferagic 2) and could not land mid-surah reliably (window matching was
mostly wrong). Word placement from text alone stayed ~36% wrong.
