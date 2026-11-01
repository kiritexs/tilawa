import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/basmala.dart';
import 'package:tilawa/domain/rules/timeline.dart';
import 'package:tilawa/domain/rules/timing_estimates.dart';

/// A reciter at 150 ms per letter-unit; each verse has 10 letters plus a
/// 6-unit pause, so an ordinary verse window is 2400 ms.
const _pace = 150;
const _plain = 'ابتثجحخدذر'; // 10 letters

Verse _verse(int n, [String text = _plain]) => Verse(
  number: n,
  words: [Word(position: 1, text: text)],
);

Recitation _rec(int v1Ms, {SyncQuality sync = SyncQuality.verses}) {
  final timings = <VerseTiming>[];
  var at = 0;
  for (var n = 1; n <= 4; n++) {
    final len = n == 1 ? v1Ms : 16 * _pace;
    timings.add(
      VerseTiming(verseNumber: n, fromMs: at, toMs: at + len, segments: []),
    );
    at += len;
  }
  return Recitation(audioUrl: 'x', timings: timings, sync: sync);
}

void main() {
  final verses = [for (var n = 1; n <= 4; n++) _verse(n)];

  test('a basmala folded into verse 1 is found (Maher, Ghamdi)', () {
    // Basmala ≈ (26 + 6) units = 4800 ms, then the 2400 ms verse.
    final end = basmalaEndMs(_rec(7200), verses, surah: 112);
    expect(end, closeTo(4800, 300));
  });

  test('verse 1 of ordinary length has no basmala (Alafasy 112)', () {
    expect(basmalaEndMs(_rec(2400), verses, surah: 112), isNull);
  });

  test('long disjointed letters are not mistaken for a basmala', () {
    // "الم" recited by name: 3 + 8 + 8 = 19 units, + 6 pause = 3750 ms.
    final v = [_verse(1, 'الٓمٓ'), ...verses.skip(1)];
    expect(basmalaEndMs(_rec(3750), v, surah: 2), isNull);
  });

  test('Al-Fatiha and At-Tawbah never get one', () {
    expect(basmalaEndMs(_rec(7200), verses, surah: 1), isNull);
    expect(basmalaEndMs(_rec(7200), verses, surah: 9), isNull);
  });

  test('carving moves verse 1 words after the basmala → intro card', () {
    final rec = carveOutBasmala(
      withEstimatedWords(_rec(7200), verses),
      verses,
      surah: 112,
    );
    final first = rec.timings.first.segments.first.startMs;
    expect(first, closeTo(4800, 300));
    expect(locate(rec, 2000, hasBasmala: true).inIntro, isTrue);
    expect(locate(rec, first + 10, hasBasmala: true).inIntro, isFalse);
  });

  test('exact word timings are clipped, not re-spread', () {
    const raw = Recitation(
      audioUrl: 'x',
      timings: [
        VerseTiming(
          verseNumber: 1,
          fromMs: 0,
          toMs: 7200,
          segments: [WordSegment(1, 0, 7000)],
        ),
        VerseTiming(
          verseNumber: 2,
          fromMs: 7200,
          toMs: 9600,
          segments: [WordSegment(1, 7200, 9400)],
        ),
        VerseTiming(
          verseNumber: 3,
          fromMs: 9600,
          toMs: 12000,
          segments: [WordSegment(1, 9600, 11800)],
        ),
      ],
    );
    final out = carveOutBasmala(raw, verses, surah: 112);
    final seg = out.timings.first.segments.single;
    expect(seg.startMs, closeTo(4800, 300));
    expect(seg.endMs, 7000);
    expect(out.timings[1].segments.single.startMs, 7200);
  });

  test('estimated words that end before the basmala are left alone', () {
    // Never produced today (the estimates span verse 1's window), but the
    // re-spread divided by their span: zero-length ones threw on round().
    final raw = _rec(7200);
    final t = raw.timings.first;
    final rec = Recitation(
      audioUrl: raw.audioUrl,
      sync: raw.sync,
      timings: [
        VerseTiming(
          verseNumber: t.verseNumber,
          fromMs: t.fromMs,
          toMs: t.toMs,
          segments: const [WordSegment(1, 0, 0)],
        ),
        ...raw.timings.skip(1),
      ],
    );
    expect(carveOutBasmala(rec, verses, surah: 112), same(rec));
  });
}
