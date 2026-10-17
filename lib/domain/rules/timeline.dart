import 'package:tilawa/domain/entities/recitation.dart';

/// Where the reciter is: which verse, which word, how far through it.
/// The single source of truth for "what is being said right now" — the
/// verse stage, the controller and the tray all read it from here.
class TimelinePosition {
  const TimelinePosition({
    required this.verseIndex,
    required this.wordPosition,
    required this.wordProgress,
    required this.inIntro,
  });

  /// Index into [Recitation.timings].
  final int verseIndex;

  /// 1-based word being spoken; 0 before the verse's first word.
  final int wordPosition;

  /// 0..1 through [wordPosition]'s segment.
  final double wordProgress;

  /// Before the first verse's first word — the opening basmala, for surahs
  /// whose recording starts with one.
  final bool inIntro;

  bool sameWord(TimelinePosition o) =>
      o.verseIndex == verseIndex &&
      o.wordPosition == wordPosition &&
      o.inIntro == inIntro;
}

/// A basmala shorter than this is just lead-in silence, not worth a card.
const _minIntroMs = 2500;

TimelinePosition locate(Recitation rec, int ms, {required bool hasBasmala}) {
  final timings = rec.timings;
  if (timings.isEmpty) {
    return const TimelinePosition(
      verseIndex: 0,
      wordPosition: 0,
      wordProgress: 0,
      inIntro: false,
    );
  }
  final i = verseIndexAt(timings, ms);
  final t = timings[i];
  final (pos, progress) = wordAt(t, ms);
  final firstWordMs = timings.first.segments.isEmpty
      ? timings.first.fromMs
      : timings.first.segments.first.startMs;
  return TimelinePosition(
    verseIndex: i,
    wordPosition: pos,
    wordProgress: progress,
    inIntro:
        hasBasmala && i == 0 && firstWordMs >= _minIntroMs && ms < firstWordMs,
  );
}

/// The verse whose window holds [ms]; the first verse before it starts.
int verseIndexAt(List<VerseTiming> timings, int ms) {
  var lo = 0, hi = timings.length - 1;
  if (hi < 0 || ms < timings.first.fromMs) return 0;
  while (lo < hi) {
    final mid = (lo + hi + 1) >> 1;
    if (timings[mid].fromMs <= ms) {
      lo = mid;
    } else {
      hi = mid - 1;
    }
  }
  return lo;
}

/// The last word to have started by [ms], and how far through it we are.
/// Verses top out around 130 words; linear is plenty for once a frame.
(int, double) wordAt(VerseTiming t, int ms) {
  final segs = t.segments;
  if (segs.isEmpty || ms < segs.first.startMs) return (0, 0);
  var seg = segs.first;
  for (final s in segs) {
    if (s.startMs > ms) break;
    seg = s;
  }
  final len = seg.endMs - seg.startMs;
  final p = len <= 0 ? 1.0 : ((ms - seg.startMs) / len).clamp(0.0, 1.0);
  return (seg.position, p);
}

/// "Previous" works like every music player: a couple of seconds into a
/// verse it restarts that verse, otherwise it steps back one.
const restartThresholdMs = 2000;

int previousVerseTarget(List<VerseTiming> timings, int current, int ms) {
  if (timings.isEmpty) return 0;
  final into = ms - timings[current].fromMs;
  if (into > restartThresholdMs || current == 0) return current;
  return current - 1;
}
