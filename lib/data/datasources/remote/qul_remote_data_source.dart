import 'package:tilawa/core/network/api_client.dart';
import 'package:tilawa/data/datasources/remote/quran_remote_data_source.dart';
import 'package:tilawa/data/models/quran_dtos.dart';

/// Tarteel's Quranic Universal Library (qul.tarteel.ai): word timings for
/// some reciters quran.com only times by verse. Uses the same reciter ids
/// as quran.com's chapter recitations. The timings belong to the audio URL
/// it returns, which may differ from quran.com's for the same reciter.
class QulRemoteDataSource {
  QulRemoteDataSource(this._api);

  final ApiClient _api;

  /// One request for a whole surah (the longest has 286 verses).
  Future<AudioFileDto> surahSegments(int reciterId, int surah) async {
    final j = await _api.getJson('/audio/surah_segments/$reciterId', {
      'chapter': '$surah',
      'per_page': '300',
    });
    return readShape(
      'QUL recitation $reciterId of $surah',
      () => AudioFileDto.fromQul(j),
    );
  }
}
