import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/entities/shortcut.dart';
import 'package:tilawa/domain/rules/timeline.dart';
import 'package:tilawa/domain/rules/verse_counts.dart';

// Al-Fatiha 1–2 as Alafasy recites them (real quran.com timings).
const _rec = Recitation(
  audioUrl: 'x',
  timings: [
    VerseTiming(
      verseNumber: 1,
      fromMs: 0,
      toMs: 6090,
      segments: [
        WordSegment(1, 0, 580),
        WordSegment(2, 580, 1409),
        WordSegment(3, 1409, 2502),
        WordSegment(4, 2502, 5840),
      ],
    ),
    VerseTiming(
      verseNumber: 2,
      fromMs: 6090,
      toMs: 11680,
      segments: [WordSegment(1, 6025, 7025), WordSegment(2, 7025, 7885)],
    ),
  ],
);

void main() {
  test('every surah has its number of verses', () {
    expect(verseCountOf(1), 7);
    expect(verseCountOf(2), 286);
    expect(verseCountOf(9), 129);
    expect(verseCountOf(114), 6);
    expect(
      [for (var s = 1; s <= 114; s++) verseCountOf(s)].reduce((a, b) => a + b),
      6236,
    );
  });

  group('locate', () {
    test('finds the verse, the word, and how far through it', () {
      final at = locate(_rec, 1000, hasBasmala: false);
      expect(at.verseIndex, 0);
      expect(at.wordPosition, 2);
      expect(at.wordProgress, closeTo((1000 - 580) / (1409 - 580), 1e-9));
    });

    test('a word keeps the light after it ends, until the next starts', () {
      final at = locate(_rec, 5900, hasBasmala: false);
      expect(at.wordPosition, 4);
      expect(at.wordProgress, 1);
    });

    test('the verse boundary comes from the verse window', () {
      expect(locate(_rec, 6089, hasBasmala: false).verseIndex, 0);
      expect(locate(_rec, 6090, hasBasmala: false).verseIndex, 1);
    });

    test('a short lead-in is not a basmala card', () {
      expect(locate(_rec, 0, hasBasmala: true).inIntro, isFalse);
    });

    test('a long lead-in before verse 1 is the basmala', () {
      const rec = Recitation(
        audioUrl: 'x',
        timings: [
          VerseTiming(
            verseNumber: 1,
            fromMs: 0,
            toMs: 9000,
            segments: [WordSegment(1, 5000, 6000)],
          ),
        ],
      );
      expect(locate(rec, 3000, hasBasmala: true).inIntro, isTrue);
      expect(locate(rec, 3000, hasBasmala: false).inIntro, isFalse);
      expect(locate(rec, 5200, hasBasmala: true).inIntro, isFalse);
    });

    test('repeated words: the most recent segment wins', () {
      const t = VerseTiming(
        verseNumber: 1,
        fromMs: 0,
        toMs: 5000,
        segments: [
          WordSegment(1, 0, 1000),
          WordSegment(2, 1000, 2000),
          WordSegment(1, 2000, 3000), // reciter goes back
        ],
      );
      expect(wordAt(t, 2500).$1, 1);
    });
  });

  group('previousVerseTarget', () {
    test('early in a verse steps back', () {
      expect(previousVerseTarget(_rec.timings, 1, 6090 + 500), 0);
    });
    test('deep in a verse restarts it', () {
      expect(previousVerseTarget(_rec.timings, 1, 6090 + 2500), 1);
    });
  });

  group('rebindShortcut', () {
    const a = Shortcut(HidKey.keyQ, {ShortcutModifier.control});
    test('a chord belongs to one action', () {
      final next = rebindShortcut(
        {PlayerAction.playPause: a},
        PlayerAction.nextVerse,
        a,
      );
      expect(next[PlayerAction.nextVerse], a);
      expect(next.containsKey(PlayerAction.playPause), isFalse);
    });
    test('null unbinds', () {
      final next = rebindShortcut(
        {PlayerAction.playPause: a},
        PlayerAction.playPause,
        null,
      );
      expect(next, isEmpty);
    });
    test('modifier order does not matter', () {
      expect(
        const Shortcut(1, {ShortcutModifier.alt, ShortcutModifier.control}),
        const Shortcut(1, {ShortcutModifier.control, ShortcutModifier.alt}),
      );
    });
  });
}
