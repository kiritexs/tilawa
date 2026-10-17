// ignore_for_file: avoid_print
// Dev probe: where does the detector put the basmala for real recordings?
// dart run tool/basmala_probe.dart
import 'package:tilawa/core/network/api_client.dart';
import 'package:tilawa/data/datasources/remote/quran_remote_data_source.dart';
import 'package:tilawa/data/repositories/quran_repository_impl.dart';
import 'package:tilawa/domain/rules/basmala.dart';
import 'package:tilawa/domain/rules/timing_estimates.dart';

Future<void> main() async {
  final repo = QuranRepositoryImpl(
    QuranRemoteDataSource(ApiClient(baseUrl: 'https://api.quran.com/api/v4')),
  );
  const cases = {
    159: [2, 36, 67, 112, 18],
    13: [2, 36, 112],
    104: [2, 36, 112],
    7: [2, 36, 67, 112],
    3: [2, 112],
  };
  for (final e in cases.entries) {
    for (final surah in e.value) {
      final verses = await repo.verses(surah);
      final raw = await repo.recitation(e.key, surah);
      final rec = withEstimatedWords(raw, verses);
      final t = rec.timings.first;
      final end = basmalaEndMs(rec, verses, surah: surah);
      final out = carveOutBasmala(rec, verses, surah: surah);
      print(
        'reciter ${e.key} surah $surah: v1 ${t.fromMs}-${t.toMs} '
        'firstWord ${t.segments.first.startMs}-${t.segments.first.endMs} '
        '→ basmala ends ${end ?? '-'}, word1 now '
        '${out.timings.first.segments.first.startMs}',
      );
    }
  }
}
