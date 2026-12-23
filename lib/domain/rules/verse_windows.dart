import 'package:tilawa/domain/entities/recitation.dart';

/// Verse windows in verse order, each starting after the one before it:
/// what every lookup in `timeline.dart` relies on.
///
/// quran.com sends some recordings out of order (Minshawi's mujawwad, 93
/// surahs of 114: Yaseen's list starts at verse 15), and a few windows are
/// simply wrong: his 67:26 starts before 67:24, and Tunaiji's 13:1 and 13:2
/// share one window. So: sort by verse, trust the longest run of rising
/// starts, and give each window that breaks it the time its neighbours
/// leave. A moved window loses its words' timings, which belong to the
/// wrong moment; `withEstimatedWords` places them again.
List<VerseTiming> inVerseOrder(List<VerseTiming> raw) {
  final seen = <int>{};
  final sorted = [
    for (final t in raw)
      if (seen.add(t.verseNumber)) t,
  ]..sort((a, b) => a.verseNumber.compareTo(b.verseNumber));
  final trusted = _longestRisingRun(sorted);
  if (trusted.length == sorted.length) return sorted;

  final out = [...sorted];
  for (var k = -1; k < trusted.length; k++) {
    final before = k < 0 ? null : trusted[k];
    final after = k + 1 < trusted.length ? trusted[k + 1] : null;
    final first = (before ?? -1) + 1;
    final last = (after ?? sorted.length) - 1;
    if (last >= first) _place(out, first, last, before: before, after: after);
  }
  return out;
}

/// A verse needs at least this long; a gap shorter than that isn't where
/// it was recited.
const _shortestVerse = 700;

/// Gives verses [first]..[last] the time between their trusted neighbours,
/// or, where those leave none, a share of the window before them.
void _place(
  List<VerseTiming> out,
  int first,
  int last, {
  required int? before,
  required int? after,
}) {
  final count = last - first + 1;
  final from = before == null ? 0 : out[before].toMs;
  final to = after == null
      ? (from > out[last].toMs ? from + count * _shortestVerse : out[last].toMs)
      : out[after].fromMs;
  if (to - from >= count * _shortestVerse) {
    for (var i = 0; i < count; i++) {
      final v = out[first + i].verseNumber;
      out[first + i] = _window(
        v,
        _part(from, to, i, count),
        _part(from, to, i + 1, count),
      );
    }
    return;
  }
  // The neighbours touch: these verses are inside the one before (or, at
  // the very start, before the first trusted one).
  final host = before ?? first;
  final start = before == null ? 0 : out[before].fromMs;
  final end = to > start ? to : start + (last - host + 1);
  final n = last - host + 1;
  for (var i = 0; i < n; i++) {
    final v = out[host + i].verseNumber;
    out[host + i] = _window(
      v,
      _part(start, end, i, n),
      _part(start, end, i + 1, n),
    );
  }
}

int _part(int from, int to, int i, int n) => from + (to - from) * i ~/ n;

VerseTiming _window(int verse, int from, int to) =>
    VerseTiming(verseNumber: verse, fromMs: from, toMs: to, segments: const []);

/// Indices of the longest strictly rising run of starts (not necessarily
/// neighbours). At most 286 verses: the plain quadratic way is instant.
List<int> _longestRisingRun(List<VerseTiming> t) {
  var rising = true;
  for (var i = 1; i < t.length && rising; i++) {
    rising = t[i].fromMs > t[i - 1].fromMs;
  }
  if (rising) return [for (var i = 0; i < t.length; i++) i];
  final length = List.filled(t.length, 1);
  final previous = List.filled(t.length, -1);
  var best = 0;
  for (var i = 0; i < t.length; i++) {
    for (var j = 0; j < i; j++) {
      if (t[j].fromMs < t[i].fromMs && length[j] + 1 > length[i]) {
        length[i] = length[j] + 1;
        previous[i] = j;
      }
    }
    if (length[i] > length[best]) best = i;
  }
  final run = <int>[];
  for (var i = best; i >= 0; i = previous[i]) {
    run.add(i);
  }
  return run.reversed.toList();
}
