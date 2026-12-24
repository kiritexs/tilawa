import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/arabic_text.dart';
import 'package:tilawa/domain/rules/search.dart';
import 'package:tilawa/domain/rules/timing_estimates.dart';

const _verses = [
  Verse(
    number: 1,
    words: [
      Word(position: 1, text: 'قُلْ'),
      Word(position: 2, text: 'أَعُوذُ'),
    ],
  ),
  Verse(number: 2, words: [Word(position: 1, text: 'مَلِكِ')]),
];

void main() {
  group('estimateVerseTimings', () {
    test('covers the whole file, in order, with a basmala lead-in', () {
      const rec = Recitation(
        audioUrl: 'x',
        timings: [],
        sync: SyncQuality.none,
      );
      final out = estimateVerseTimings(rec, _verses, 10000, hasBasmala: true);
      expect(out.sync, SyncQuality.none);
      expect(out.timings.map((t) => t.verseNumber), [1, 2]);
      expect(out.timings.first.fromMs, 0);
      expect(out.timings.last.toMs, 10000);
      // The first word starts after the basmala, not at 0.
      expect(out.timings.first.segments.first.startMs, greaterThan(2000));
      for (final t in out.timings) {
        final starts = t.segments.map((s) => s.startMs).toList();
        expect(starts, orderedEquals([...starts]..sort()));
      }
    });
  });

  group('withEstimatedWords', () {
    test('fills only verses that lack segments, inside their window', () {
      const rec = Recitation(
        audioUrl: 'x',
        sync: SyncQuality.verses,
        timings: [
          VerseTiming(verseNumber: 1, fromMs: 1000, toMs: 3000, segments: []),
          VerseTiming(
            verseNumber: 2,
            fromMs: 3000,
            toMs: 4000,
            segments: [WordSegment(1, 3100, 3900)],
          ),
        ],
      );
      final out = withEstimatedWords(rec, _verses);
      final v1 = out.timings[0].segments;
      expect(v1.map((s) => s.position), [1, 2]);
      expect(v1.first.startMs, 1000);
      expect(v1.last.endMs, lessThanOrEqualTo(3000));
      // Longer word, longer share.
      expect(
        v1[1].endMs - v1[1].startMs,
        greaterThan(v1[0].endMs - v1[0].startMs),
      );
      expect(out.timings[1].segments.single.startMs, 3100);
    });

    test('places the words again when the source counts others', () {
      // QUL splits a word of 2:181 and 13:37 that the text has as one.
      const rec = Recitation(
        audioUrl: 'x',
        timings: [
          VerseTiming(
            verseNumber: 1,
            fromMs: 0,
            toMs: 3000,
            segments: [
              WordSegment(1, 0, 500),
              WordSegment(2, 500, 1000),
              WordSegment(3, 1000, 3000),
            ],
          ),
        ],
      );
      final v1 = withEstimatedWords(rec, _verses).timings.single.segments;
      expect(v1.map((s) => s.position), [1, 2]);
      expect(v1.last.endMs, inInclusiveRange(1001, 3000));
    });
  });

  group('search', () {
    test('Arabic matches without diacritics or hamza forms', () {
      expect(
        matchesSearch('سيفرجيك', ['Fatih Seferagic', 'فاتح سيفرجيك']),
        isTrue,
      );
      expect(matchesSearch('احمد العجمي', ['أحمد بن علي العجمي']), isTrue);
    });
    test('transliteration drift still matches', () {
      expect(matchesSearch('shuraim', ["Sa'ud ash-Shuraym"]), isTrue);
      expect(matchesSearch('seferagic', ['Fatih Seferagic']), isTrue);
      expect(matchesSearch('ghamdi', ['Mishary Alafasy']), isFalse);
    });
    test('verse references', () {
      expect(parseVerseRef('2:255'), (2, 255));
      expect(parseVerseRef(' 18 10 '), (18, 10));
      expect(parseVerseRef('115:1'), isNull);
      expect(parseVerseRef('baqarah'), isNull);
    });
    test('Arabic-Indic and Persian digits read as numbers', () {
      expect(westernDigits('١٨'), '18');
      expect(westernDigits('۲۵۵'), '255');
      expect(westernDigits('Al-Kahf ١٨ / 9'), 'Al-Kahf 18 / 9');
      expect(parseNumber(' ١٨ '), 18);
      expect(parseNumber('18'), 18);
      expect(parseNumber('الكهف'), isNull);
    });
    test('verse references in any digits and Arabic separators', () {
      expect(parseVerseRef('٢:٢٥٥'), (2, 255));
      expect(parseVerseRef('۲:۲۵۵'), (2, 255));
      expect(parseVerseRef('٢٫٢٥٥'), (2, 255));
      expect(parseVerseRef('٢،٢٥٥'), (2, 255));
      expect(parseVerseRef('١١٥:١'), isNull, reason: '115');
      expect(parseVerseRef('٢:٠'), isNull, reason: 'verse 0');
    });
    test('Persian and Urdu keyboard letters find Arabic names', () {
      expect(matchesSearch('یس', ['يس']), isTrue);
      expect(matchesSearch('الکهف', ['الكهف']), isTrue);
      expect(matchesSearch('ہود', ['هود']), isTrue);
    });

    test('search finds numbers typed in Arabic-Indic digits', () {
      expect(matchesSearch('١٨', ['Surah 18']), isTrue);
    });
  });

  group('formatVerseForCopy', () {
    test('formats verse with brackets and surah reference', () {
      final res = formatVerseForCopy(
        surahName: 'الملك',
        verseNumber: 1,
        words: ['تَبَارَكَ', 'الَّذِي', 'بِيَدِهِ', 'الْمُلْكُ'],
      );
      expect(res, '﴿تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ﴾ [الملك: 1]');
    });

    test('appends trimmed translation on a new line when provided', () {
      final res = formatVerseForCopy(
        surahName: 'Al-Mulk',
        verseNumber: 1,
        words: ['تَبَارَكَ', 'الَّذِي', 'بِيَدِهِ', 'الْمُلْكُ'],
        translation: 'Blessed is He in whose hand is the kingdom...',
      );
      expect(
        res,
        '﴿تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ﴾ [Al-Mulk: 1]\nBlessed is He in whose hand is the kingdom...',
      );
    });

    test('ignores empty or whitespace-only translation', () {
      final res = formatVerseForCopy(
        surahName: 'Al-Mulk',
        verseNumber: 1,
        words: ['تَبَارَكَ'],
        translation: '   ',
      );
      expect(res, '﴿تَبَارَكَ﴾ [Al-Mulk: 1]');
    });
  });
}
