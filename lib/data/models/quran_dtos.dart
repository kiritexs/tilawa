/// Wire shapes of the quran.com v4 responses the app reads.
library;

class ChapterDto {
  ChapterDto.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      nameSimple = j['name_simple'] as String? ?? '',
      nameArabic = j['name_arabic'] as String? ?? '',
      translatedName = (j['translated_name'] as Map?)?['name'] as String? ?? '',
      versesCount = j['verses_count'] as int? ?? 0,
      revelationPlace = j['revelation_place'] as String? ?? '',
      bismillahPre = j['bismillah_pre'] as bool? ?? false;

  final int id;
  final String nameSimple;
  final String nameArabic;
  final String translatedName;
  final int versesCount;
  final String revelationPlace;
  final bool bismillahPre;
}

class WordDto {
  WordDto.fromJson(Map<String, dynamic> j)
    : position = j['position'] as int,
      charType = j['char_type_name'] as String? ?? 'word',
      text = (j['text_uthmani'] ?? j['text'] ?? '') as String,
      textQpc = j['text_qpc_hafs'] as String?,
      translation = (j['translation'] as Map?)?['text'] as String?;

  final int position;

  /// `word`, or `end` for the ayah-number glyph.
  final String charType;
  final String text;
  final String? textQpc;
  final String? translation;
}

class VerseDto {
  VerseDto.fromJson(Map<String, dynamic> j)
    : verseNumber = j['verse_number'] as int,
      words = [
        for (final w in j['words'] as List? ?? const [])
          WordDto.fromJson(w as Map<String, dynamic>),
      ];

  final int verseNumber;
  final List<WordDto> words;
}

class TimestampDto {
  TimestampDto.fromJson(Map<String, dynamic> j)
    : verseKey = j['verse_key'] as String,
      from = j['timestamp_from'] as num? ?? 0,
      to = j['timestamp_to'] as num? ?? 0,
      segments = [
        for (final s in j['segments'] as List? ?? const [])
          if (s is List) s,
      ];

  final String verseKey;
  final num from;
  final num to;

  /// Raw `[position, startMs, endMs]` triples. The API also ships malformed
  /// entries such as `[1]` and floats like `0.0`; the mapper filters.
  final List<List<dynamic>> segments;
}

class AudioFileDto {
  AudioFileDto.fromJson(Map<String, dynamic> envelope)
    : audioUrl = (envelope['audio_file'] as Map)['audio_url'] as String,
      timestamps = [
        for (final t
            in (envelope['audio_file'] as Map)['timestamps'] as List? ??
                const [])
          TimestampDto.fromJson(t as Map<String, dynamic>),
      ];

  /// Tarteel QUL's `/audio/surah_segments/{id}?chapter=n`: the same data
  /// keyed by `"s:a"`, with `time_from`/`time_to` per verse. Normalised to
  /// quran.com's shape (and verse order) so one mapper reads both.
  AudioFileDto.fromQul(Map<String, dynamic> j)
    : audioUrl = (j['audio'] as Map)['url'] as String,
      timestamps = _qulTimestamps(j['segments']);

  final String audioUrl;
  final List<TimestampDto> timestamps;

  static List<TimestampDto> _qulTimestamps(Object? raw) {
    if (raw is! Map) return const [];
    int verse(Object? k) => int.tryParse('$k'.split(':').last) ?? 0;
    final keys = raw.keys.toList()..sort((a, b) => verse(a) - verse(b));
    return [
      for (final k in keys)
        if (raw[k] case final Map v)
          TimestampDto.fromJson({
            'verse_key': '$k',
            'timestamp_from': v['time_from'],
            'timestamp_to': v['time_to'],
            'segments': v['segments'],
          }),
    ];
  }
}
