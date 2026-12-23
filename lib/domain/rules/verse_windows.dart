import 'dart:math' as math;

import 'package:tilawa/domain/entities/recitation.dart';

/// Verse windows in verse order, each starting after the one before it:
/// what every lookup in `timeline.dart` relies on.
///
/// quran.com sends some recordings out of order (Minshawi's mujawwad, 93
/// surahs of 114: Yaseen's list starts at verse 15), and a few windows are
/// simply wrong: his 67:26 starts before 67:24, and Tunaiji's 13:1 and 13:2
/// share one window. Maher's 13:42 ends 13 minutes before it starts. So:
/// sort by verse, trust the longest run of rising starts, and give each
/// window that breaks it the time its neighbours leave. A moved window loses
/// its words' timings, which belong to the wrong moment;
/// `withEstimatedWords` places them again.
List<VerseTiming> inVerseOrder(List<VerseTiming> raw) {
  final seen = <int>{};
  final sorted = [
    for (final t in raw)
      if (seen.add(t.verseNumber)) t,
  ]..sort((a, b) => a.verseNumber.compareTo(b.verseNumber));
  final trusted = _longestRisingRun(sorted);
  if (trusted.length == sorted.length) return _ended(sorted);

  final out = [...sorted];
  for (var k = -1; k < trusted.length; k++) {
    final before = k < 0 ? null : trusted[k];
    final after = k + 1 < trusted.length ? trusted[k + 1] : null;
    final first = (before ?? -1) + 1;
    final last = (after ?? sorted.length) - 1;
    if (last < first) continue;
    final next = k + 2 < trusted.length ? sorted[trusted[k + 2]].fromMs : null;
    _place(out, first, last, before: before, after: after, next: next);
  }
  // Whatever the source's numbers left no room for, by a hair.
  for (var i = 1; i < out.length; i++) {
    final from = out[i - 1].fromMs + 1;
    if (out[i].fromMs >= from) continue;
    out[i] = _window(out[i].verseNumber, from, math.max(from, out[i].toMs));
  }
  return _ended(out);
}

/// A window that ends before it starts runs to the next verse instead.
List<VerseTiming> _ended(List<VerseTiming> t) => [
  for (var i = 0; i < t.length; i++)
    if (t[i].toMs > t[i].fromMs)
      t[i]
    else
      VerseTiming(
        verseNumber: t[i].verseNumber,
        fromMs: t[i].fromMs,
        toMs: i + 1 < t.length ? t[i + 1].fromMs : t[i].fromMs + _shortestVerse,
        segments: t[i].segments,
      ),
];

/// A verse needs at least this long; a gap shorter than that isn't where
/// it was recited.
const _shortestVerse = 700;

/// Gives verses [first]..[last] the time between their trusted neighbours,
/// or, where those leave none, a share of the window before them. [next]:
/// where the trusted verse past [after] starts.
void _place(
  List<VerseTiming> out,
  int first,
  int last, {
  required int? before,
  required int? after,
  required int? next,
}) {
  final count = last - first + 1;
  // One that ends before it starts has no end to go by: it shares.
  final open = before != null && out[before].toMs <= out[before].fromMs;
  final from = before == null
      ? 0
      : math.max(out[before].fromMs, out[before].toMs);
  final to = after == null
      ? (from > out[last].toMs ? from + count * _shortestVerse : out[last].toMs)
      : out[after].fromMs;
  if (!open && to - from >= count * _shortestVerse) {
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
  // The neighbours touch: these verses are inside the one before or, at the
  // very start, the one after.
  final host = before ?? first;
  final until = before == null && after != null ? after : last;
  final start = before == null ? 0 : out[before].fromMs;
  final n = until - host + 1;
  final end = math.max(
    until == after ? math.min(out[until].toMs, next ?? out[until].toMs) : to,
    start + n,
  );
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
