import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/verse_windows.dart';
import 'package:tilawa/data/models/quran_dtos.dart';

extension ChapterDtoMapper on ChapterDto {
  Surah toEntity() => Surah(
    number: id,
    nameSimple: nameSimple,
    nameArabic: nameArabic,
    translatedName: translatedName,
    versesCount: versesCount,
    revelationPlace: revelationPlace,
    bismillahPre: bismillahPre,
  );
}

extension VerseDtoMapper on VerseDto {
  /// Drops the `end` glyph; the UI draws its own verse marker.
  Verse toEntity() => Verse(
    number: verseNumber,
    words: [
      for (final w in words)
        if (w.charType == 'word')
          Word(
            position: w.position,
            text: w.text.replaceAll(_spaceBeforeWaqf, ''),
            textQpc: w.textQpc,
            meaning: w.translation,
          ),
    ],
  );
}

/// `text_uthmani` writes a space before each pause mark (`رَيْبَ ۛ`). The
/// mark is a combining character, so after a space it can't attach to its
/// word and floats; joined (`رَيْبَۛ`) it sits on the last letter.
final _spaceBeforeWaqf = RegExp('[  ](?=[ۖ-ۜ])');

extension AudioFileDtoMapper on AudioFileDto {
  Recitation toEntity() {
    final timings = inVerseOrder([for (final t in timestamps) t.toEntity()]);
    return Recitation(
      audioUrl: audioUrl,
      timings: timings,
      sync: timings.isEmpty
          ? SyncQuality.none
          : timings.any((t) => t.segments.isNotEmpty)
          ? SyncQuality.words
          : SyncQuality.verses,
    );
  }
}

extension TimestampDtoMapper on TimestampDto {
  VerseTiming toEntity() {
    final segs = <WordSegment>[
      for (final s in segments)
        if (s.length >= 3 && s[0] is num && s[1] is num && s[2] is num)
          WordSegment(
            (s[0] as num).toInt(),
            (s[1] as num).round(),
            (s[2] as num).round(),
          ),
    ]..sort((a, b) => a.startMs.compareTo(b.startMs));
    return VerseTiming(
      verseNumber: int.parse(verseKey.split(':').last),
      fromMs: from.round(),
      toMs: to.round(),
      segments: segs,
    );
  }
}

final _footnote = RegExp(r'<sup[^>]*>.*?</sup>', dotAll: true);
final _tag = RegExp(r'<[^>]+>');
final _space = RegExp(r'\s+');

/// Translation text as plain prose: footnote markers (`<sup>1</sup>`)
/// dropped with their numbers, other markup removed, spaces collapsed.
String cleanTranslation(String html) => html
    .replaceAll(_footnote, '')
    .replaceAll(_tag, '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll(_space, ' ')
    .trim();
