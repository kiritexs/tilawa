import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/arabic_text.dart';

/// Where the opening basmala ends, when the source folded it into verse 1.
///
/// quran.com is inconsistent here: for some recordings verse 1's window
/// (and even its first word's segment) starts at 0 and includes the
/// basmala; for others the basmala sits before the window, or isn't
/// recited at all. So we measure instead of trusting: the reciter's pace in
/// the rest of the file predicts how long verse 1 should take, and a long
/// surplus at its start is the basmala.
///
/// Returns null when verse 1 looks basmala-free.
int? basmalaEndMs(Recitation rec, List<Verse> verses, {required int surah}) {
  if (!opensWithBasmala(surah) || rec.timings.length < 2) return null;
  final byNumber = {for (final v in verses) v.number: v};
  final first = rec.timings.first;
  final v1 = byNumber[first.verseNumber];
  if (v1 == null) return null;

  final pace = _msPerUnit(rec.timings.skip(1), byNumber);
  if (pace == null) return null;

  final expected = (_weight(v1, surah) + _pauseUnits) * pace;
  final actual = first.toMs - first.fromMs;
  final surplus = actual - expected;
  final basmala = (_basmalaUnits + _pauseUnits) * pace;
  if (surplus < 0.45 * basmala) return null;

  // Trust the measured surplus, within reason, and always leave verse 1
  // at least most of its expected time.
  final len = surplus.clamp(0.6 * basmala, 1.6 * basmala);
  final end = first.fromMs + len;
  final latest = first.toMs - 0.6 * expected;
  return (end < latest ? end : latest).round();
}

/// Moves verse 1's words out of the basmala. Exact segments are clipped
/// (only the first word was stretched over it); estimated ones are
/// re-spread over what's left, keeping their proportions.
Recitation carveOutBasmala(
  Recitation rec,
  List<Verse> verses, {
  required int surah,
}) {
  if (rec.sync == SyncQuality.none || rec.timings.isEmpty) return rec;
  final end = basmalaEndMs(rec, verses, surah: surah);
  if (end == null) return rec;
  final t = rec.timings.first;
  if (t.segments.isEmpty || t.segments.first.startMs >= end) return rec;

  final List<WordSegment> segs;
  if (rec.sync == SyncQuality.words) {
    segs = [
      for (final s in t.segments)
        if (s.endMs > end)
          WordSegment(s.position, s.startMs < end ? end : s.startMs, s.endMs),
    ];
  } else {
    final from = t.segments.first.startMs, to = t.segments.last.endMs;
    // Words that end before the basmala does leave nothing to re-spread
    // over (and a zero span would divide by zero). Today's estimates span
    // verse 1's window, which always ends after it; this doesn't rely on it.
    if (to <= end) return rec;
    final k = (to - end) / (to - from);
    segs = [
      for (final s in t.segments)
        WordSegment(
          s.position,
          (end + (s.startMs - from) * k).round(),
          (end + (s.endMs - from) * k).round(),
        ),
    ];
  }
  return Recitation(
    audioUrl: rec.audioUrl,
    sync: rec.sync,
    timings: [
      VerseTiming(
        verseNumber: t.verseNumber,
        fromMs: t.fromMs,
        toMs: t.toMs,
        segments: segs,
      ),
      ...rec.timings.skip(1),
    ],
  );
}

/// Verse windows include the pause after them, in letter-equivalents.
const _pauseUnits = 6.0;

/// The basmala's 19 letters carry several long madds (ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ).
const _basmalaUnits = 26.0;

double _weight(Verse v, int surah) {
  if (!muqattaatSurahs.contains(surah) || v.number != 1 || v.words.isEmpty) {
    return v.words.fold(0, (a, w) => a + letterCount(w.text));
  }
  final letters = stripMarks(v.words.first.text).split('');
  return letters.fold<double>(0, (a, l) => a + spokenLetterWeight(l)) +
      v.words.skip(1).fold(0, (a, w) => a + letterCount(w.text));
}

/// Median ms per letter-unit over [timings]: robust to the odd long pause.
double? _msPerUnit(Iterable<VerseTiming> timings, Map<int, Verse> byNumber) {
  final rates = <double>[
    for (final t in timings)
      if (byNumber[t.verseNumber] case final v? when t.toMs > t.fromMs)
        (t.toMs - t.fromMs) /
            (v.words.fold<int>(0, (a, w) => a + letterCount(w.text)) +
                _pauseUnits),
  ]..sort();
  if (rates.isEmpty) return null;
  return rates[rates.length ~/ 2];
}
