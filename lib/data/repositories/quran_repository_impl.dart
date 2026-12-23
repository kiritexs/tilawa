import 'package:tilawa/core/errors/failure.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/data/datasources/local/reciter_catalog.dart';
import 'package:tilawa/data/datasources/local/translation_catalog.dart';
import 'package:tilawa/data/datasources/local/local_timings_source.dart';
import 'package:tilawa/data/datasources/remote/qul_remote_data_source.dart';
import 'package:tilawa/data/datasources/remote/quran_remote_data_source.dart';
import 'package:tilawa/data/mappers/quran_mappers.dart';

/// Caches every response for the app's lifetime. The largest (Al-Baqarah's
/// words) is about 1 MB, and the cache makes hopping between reciters and
/// surahs instant. Failed requests are not cached, so the next call retries;
/// nor is a recitation that settled for less because of one.
class QuranRepositoryImpl implements QuranRepository {
  QuranRepositoryImpl(this._remote, {this.qul, this.localTimings});

  final QuranRemoteDataSource _remote;
  final QulRemoteDataSource? qul;
  final LocalTimingsSource? localTimings;
  final _cache = <String, Future<Object>>{};

  Future<T> _memo<T extends Object>(String key, Future<T> Function() load) {
    final hit = _cache[key];
    if (hit != null) return hit.then((v) => v as T);
    final f = load();
    _cache[key] = f;
    f.then(
      (_) {},
      onError: (Object _) {
        _cache.remove(key);
      },
    );
    return f;
  }

  @override
  Future<List<Surah>> chapters() => _memo(
    'chapters',
    () async => [for (final c in await _remote.chapters()) c.toEntity()],
  );

  @override
  Future<List<Verse>> verses(int surah) => _memo(
    'verses:$surah',
    () async => [for (final v in await _remote.verses(surah)) v.toEntity()],
  );

  @override
  Future<Recitation> recitation(int reciterId, int surah) {
    final key = 'rec:$reciterId:$surah';
    // A better source that doesn't have this surah won't have it later; one
    // that couldn't be reached might, so what stands in for it is used now
    // but asked for again next time.
    void ifPassing(Object e) {
      if (e is! ServerFailure || e.status != 404) _cache.remove(key);
    }

    return _memo(key, () async {
      // Timings made on this machine (forced alignment) come first.
      final local = await localTimings?.read(reciterId, surah);
      if (local != null) {
        final rec = local.toEntity();
        if (rec.sync == SyncQuality.words) return rec;
      }
      final q = qul;
      if (q != null && qulWordTimed.contains(reciterId)) {
        try {
          final rec = (await q.surahSegments(reciterId, surah)).toEntity();
          if (rec.sync == SyncQuality.words) return rec;
        } catch (e) {
          // QUL unreachable or odd: quran.com below still works.
          ifPassing(e);
        }
      }
      final own = (await _remote.chapterAudio(reciterId, surah)).toEntity();
      final alt = audioSubstitutes[reciterId];
      if (alt == null || own.timings.isEmpty) return own;
      try {
        final fitting = await _remote.chapterAudio(alt, surah);
        return Recitation(
          audioUrl: fitting.audioUrl,
          timings: own.timings,
          sync: own.sync,
        );
      } catch (e) {
        ifPassing(e);
        return own; // the app's fit check takes over
      }
    });
  }

  @override
  List<Reciter> reciters() => reciterCatalog;

  @override
  List<TranslationSource> translationSources() => translationCatalog;

  @override
  Future<Map<int, String>> translation(int source, int surah) =>
      _memo('tr:$source:$surah', () async {
        final tafsir = translationCatalog
            .where((t) => t.id == source)
            .firstOrNull
            ?.tafsir;
        if (tafsir ?? false) {
          final byKey = await _remote.tafsir(source, surah);
          return {
            for (final e in byKey.entries)
              int.parse(e.key.split(':').last): cleanTranslation(e.value),
          };
        }
        final texts = await _remote.translation(source, surah);
        return {for (final (i, t) in texts.indexed) i + 1: cleanTranslation(t)};
      });
}
