import 'package:tilawa/core/network/api_client.dart';
import 'package:tilawa/data/models/quran_dtos.dart';

/// quran.com v4 endpoints. Returns DTOs; nothing above data/ sees JSON.
class QuranRemoteDataSource {
  QuranRemoteDataSource(this._api);

  final ApiClient _api;

  Future<List<ChapterDto>> chapters() async {
    final j = await _api.getJson('/chapters', {'language': 'en'});
    return [
      for (final c in j['chapters'] as List)
        ChapterDto.fromJson(c as Map<String, dynamic>),
    ];
  }

  /// One request: the longest surah has 286 verses. Each word comes in two
  /// encodings: standard Unicode (`text_uthmani`) and King Fahd's
  /// (`text_qpc_hafs`), which the KFGQPC-style fonts are drawn for.
  Future<List<VerseDto>> verses(int surah) async {
    final j = await _api.getJson('/verses/by_chapter/$surah', {
      'words': 'true',
      'word_fields': 'text_uthmani,text_qpc_hafs',
      'per_page': '300',
    });
    return [
      for (final v in j['verses'] as List)
        VerseDto.fromJson(v as Map<String, dynamic>),
    ];
  }

  /// A translation's text for every verse of [surah], in verse order.
  Future<List<String>> translation(int id, int surah) async {
    final j = await _api.getJson('/quran/translations/$id', {
      'chapter_number': '$surah',
    });
    return [
      for (final t in j['translations'] as List)
        (t as Map<String, dynamic>)['text'] as String? ?? '',
    ];
  }

  /// A tafsir's text for every verse of [surah], by verse key ("2:255").
  Future<Map<String, String>> tafsir(int id, int surah) async {
    final j = await _api.getJson('/tafsirs/$id/by_chapter/$surah', {
      'per_page': '300',
    });
    return {
      for (final t in j['tafsirs'] as List)
        (t as Map<String, dynamic>)['verse_key'] as String:
            t['text'] as String? ?? '',
    };
  }

  Future<AudioFileDto> chapterAudio(int reciterId, int surah) async {
    final j = await _api.getJson('/chapter_recitations/$reciterId/$surah', {
      'segments': 'true',
    });
    return AudioFileDto.fromJson(j);
  }
}
