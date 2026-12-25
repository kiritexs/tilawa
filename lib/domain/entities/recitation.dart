/// One reciter's audio for one surah, with the word-level timeline.
library;

/// When one word is spoken inside the surah's audio file (absolute ms).
class WordSegment {
  const WordSegment(this.position, this.startMs, this.endMs);

  final int position;
  final int startMs;
  final int endMs;
}

class VerseTiming {
  const VerseTiming({
    required this.verseNumber,
    required this.fromMs,
    required this.toMs,
    required this.segments,
  });

  final int verseNumber;
  final int fromMs;
  final int toMs;

  /// Sorted by [WordSegment.startMs]. A reciter may repeat words, so a
  /// position can appear more than once.
  final List<WordSegment> segments;
}

/// How closely the light can follow the voice, best first.
enum SyncQuality {
  /// Per-word timings from the source.
  words,

  /// Per-verse timings from the source; words are placed by estimate.
  verses,

  /// No usable timings: audio only (the text, if shown, isn't synced).
  none,
}

class Recitation {
  const Recitation({
    required this.audioUrl,
    required this.timings,
    this.sync = SyncQuality.words,
    this.foldsBasmala = false,
    this.evenBitrate = false,
  });

  final String audioUrl;

  /// Empty for [SyncQuality.none] until the audio length is known.
  final List<VerseTiming> timings;
  final SyncQuality sync;

  /// Known to count the opening basmala as part of verse 1, in every surah.
  /// Otherwise `basmala.dart` measures.
  final bool foldsBasmala;

  /// Known to have one bitrate throughout: the player can go straight to
  /// any moment of it instead of reading up to there.
  final bool evenBitrate;

  Recitation copyWith({
    String? audioUrl,
    List<VerseTiming>? timings,
    SyncQuality? sync,
    bool? foldsBasmala,
    bool? evenBitrate,
  }) => Recitation(
    audioUrl: audioUrl ?? this.audioUrl,
    timings: timings ?? this.timings,
    sync: sync ?? this.sync,
    foldsBasmala: foldsBasmala ?? this.foldsBasmala,
    evenBitrate: evenBitrate ?? this.evenBitrate,
  );

  /// The sound alone: its timings are missing, or don't belong to it.
  Recitation withoutTimings() =>
      copyWith(timings: const [], sync: SyncQuality.none);
}
