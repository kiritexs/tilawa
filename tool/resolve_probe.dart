// ignore_for_file: avoid_print
// Dev probe: which audio and timings does each reciter/surah resolve to?
//   dart run tool/resolve_probe.dart 134:67 159:2 13:36
import 'dart:io';
import 'package:tilawa/core/network/api_client.dart';
import 'package:tilawa/data/datasources/local/local_timings_source.dart';
import 'package:tilawa/data/datasources/remote/qul_remote_data_source.dart';
import 'package:tilawa/data/datasources/remote/quran_remote_data_source.dart';
import 'package:tilawa/data/repositories/quran_repository_impl.dart';

Future<void> main(List<String> args) async {
  final repo = QuranRepositoryImpl(
    QuranRemoteDataSource(ApiClient(baseUrl: 'https://api.quran.com/api/v4')),
    qul: QulRemoteDataSource(
      ApiClient(baseUrl: 'https://qul.tarteel.ai/api/v1'),
    ),
    // Timings made with tool/stt (its default output folder), then the
    // ones shipped in assets/timings.
    localTimings: LocalTimingsSource(
      dir: Directory('${Platform.environment['APPDATA']}\\Tilawa\\timings'),
      bundle: (key) => File(key).readAsString(),
    ),
  );
  for (final a in args) {
    final [r, s] = a.split(':').map(int.parse).toList();
    final rec = await repo.recitation(r, s);
    final words = rec.timings.fold(0, (n, t) => n + t.segments.length);
    print(
      '$a → ${rec.audioUrl.split('/').skip(2).join('/')}  '
      '${rec.sync.name}, ${rec.timings.length} verses, $words words timed',
    );
  }
  exit(0);
}
