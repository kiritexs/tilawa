import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/arabic_text.dart';

/// Reciters with exact word timings whose word proportions guide the word
/// placement of verse-timed reciters. Murattal, Hafs, complete.
const referenceReciters = [7, 3, 6, 9, 2];

/// How a verse's time divides among its words, learned from reciters who
/// have exact word timings. Tajweed fixes most of it — which vowels stretch
/// to 2, 4 or 6 counts, where ghunnah holds — so another reciter's word
/// proportions beat letter counts by a wide margin.
class VerseWordShape {
  const VerseWordShape({
    required this.shares,
    required this.lead,
    required this.trail,
  });

  /// Per word, in order (index 0 unused, word i at i + 1): its share of
  /// the spoken span.
  final List<double> shares;

  /// Fractions of the verse window before the first word and after the
  /// last (silence, breath).
  final double lead;
  final double trail;
}

/// Averages word shapes per verse number over [refs]. A reference counts
/// for a verse only when it times every word of it exactly once.
Map<int, VerseWordShape> referenceWordShapes(
  List<Recitation> refs,
  List<Verse> verses,
) {
  final out = <int, VerseWordShape>{};
  for (final v in verses) {
    final n = v.words.length;
    if (n == 0) continue;
    final sum = List<double>.filled(n + 1, 0);
    var lead = 0.0, trail = 0.0, used = 0;
    for (final r in refs) {
      final t = r.timings.where((t) => t.verseNumber == v.number).firstOrNull;
      if (t == null || t.segments.length != n || t.toMs <= t.fromMs) continue;
      final byPos = {for (final s in t.segments) s.position: s};
      if (byPos.length != n || !byPos.keys.every((p) => p >= 1 && p <= n)) {
        continue; // repeats or gaps: not a clean shape
      }
      final from = byPos[1]!.startMs, to = byPos[n]!.endMs;
      if (to <= from) continue;
      for (var p = 1; p <= n; p++) {
        // Each word owns the time until the next one starts.
        final end = p < n ? byPos[p + 1]!.startMs : to;
        sum[p] += ((end - byPos[p]!.startMs).clamp(1, 1 << 30)) / (to - from);
      }
      final window = (t.toMs - t.fromMs).toDouble();
      lead += ((from - t.fromMs) / window).clamp(0.0, 0.5);
      trail += ((t.toMs - to) / window).clamp(0.0, 0.5);
      used++;
    }
    if (used == 0) continue;
    final total = sum.fold(0.0, (a, b) => a + b);
    out[v.number] = VerseWordShape(
      shares: [for (final x in sum) x / total],
      lead: lead / used,
      trail: trail / used,
    );
  }
  return out;
}

/// Places [words] between [from] and [to] (the spoken span, in ms): by the
/// learned [shape] when there is one, otherwise by letter count.
List<WordSegment> spreadWords(
  List<Word> words,
  double from,
  double to, {
  VerseWordShape? shape,
}) {
  if (words.isEmpty || to <= from) return const [];
  final useShape = shape != null && shape.shares.length == words.length + 1;
  final weights = [
    for (var i = 0; i < words.length; i++)
      useShape ? shape.shares[i + 1] : letterCount(words[i].text) + 1.0,
  ];
  final total = weights.fold(0.0, (a, b) => a + b);
  final out = <WordSegment>[];
  var at = from;
  for (var i = 0; i < words.length; i++) {
    final len = (to - from) * weights[i] / total;
    out.add(WordSegment(words[i].position, at.round(), (at + len).round()));
    at += len;
  }
  return out;
}

/// The spoken span inside a verse window: after the lead-in silence and
/// before the trailing breath. Without a shape, assume no lead and an 8%
/// breath (measured as typical across the word-timed reciters).
(double, double) spokenSpan(int fromMs, int toMs, VerseWordShape? shape) {
  final w = (toMs - fromMs).toDouble();
  final lead = shape?.lead ?? 0, trail = shape?.trail ?? 0.08;
  return (fromMs + w * lead, toMs - w * trail);
}
