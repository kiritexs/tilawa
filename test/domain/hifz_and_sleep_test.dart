import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/data/mappers/quran_mappers.dart';
import 'package:tilawa/domain/rules/hifz.dart';
import 'package:tilawa/domain/rules/sleep_timer.dart';

void main() {
  group('hifz', () {
    const plan = HifzPlan(
      surah: 67,
      fromVerse: 5,
      toVerse: 6,
      verseRepeats: 2,
      rangeRepeats: 2,
    );

    List<(int, int, int)> walk(HifzPlan p) {
      final seen = <(int, int, int)>[];
      var at = HifzProgress(verse: p.fromVerse);
      for (var i = 0; i < 50; i++) {
        seen.add((at.verse, at.hearing, at.pass));
        final step = hifzNext(p, at);
        if (step is! HifzPlay) break;
        at = step.progress;
      }
      return seen;
    }

    test('each verse N times, the range M times, then done', () {
      expect(walk(plan), [
        (5, 1, 1), (5, 2, 1), (6, 1, 1), (6, 2, 1), //
        (5, 1, 2), (5, 2, 2), (6, 1, 2), (6, 2, 2),
      ]);
    });

    test('once each, once through', () {
      const once = HifzPlan(
        surah: 1,
        fromVerse: 1,
        toVerse: 3,
        verseRepeats: 1,
      );
      expect(walk(once).map((e) => e.$1), [1, 2, 3]);
    });

    test('range repeats 0 means until stopped', () {
      const forever = HifzPlan(
        surah: 1,
        fromVerse: 1,
        toVerse: 1,
        verseRepeats: 1,
        rangeRepeats: 0,
      );
      expect(walk(forever), hasLength(50));
    });

    test('pauses only when a gap is chosen', () {
      const at = HifzProgress(verse: 5);
      expect((hifzNext(plan, at) as HifzPlay).pause, isFalse);
      const withGap = HifzPlan(
        surah: 67,
        fromVerse: 5,
        toVerse: 6,
        gap: HifzGap.recite,
      );
      expect((hifzNext(withGap, at) as HifzPlay).pause, isTrue);
    });

    test('the reciting pause is about as long as the verse', () {
      expect(hifzPause(HifzGap.none, 8000), Duration.zero);
      expect(hifzPause(HifzGap.short, 8000), const Duration(seconds: 3));
      expect(
        hifzPause(HifzGap.recite, 8000),
        const Duration(milliseconds: 9800),
      );
    });
  });

  group('sleep timer', () {
    test('full volume until the last seconds, then a fade to silence', () {
      expect(sleepFade(const Duration(minutes: 5)), 1);
      expect(sleepFade(const Duration(seconds: 6)), closeTo(0.5, 1e-9));
      expect(sleepFade(Duration.zero), 0);
    });

    test('time left never goes negative', () {
      final t = SleepAt(DateTime(2026, 1, 1, 23));
      expect(t.left(DateTime(2026, 1, 1, 22, 30)), const Duration(minutes: 30));
      expect(t.left(DateTime(2026, 1, 2)), Duration.zero);
    });
  });

  test('translations lose footnote markers and markup', () {
    expect(
      cleanTranslation(
        'and spend out of what We<sup foot_note=195937>2</sup> have '
        'provided  for them,<i>x</i>',
      ),
      'and spend out of what We have provided for them,x',
    );
  });
}
