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
/// a recitation that settled for less because of one is kept for a while
/// ([retryAfter]): asking again at every surah would wait out a slow
/// server's timeout each time, and throw away what was fetched ahead. If
/// asking again then fails, what was kept serves on.
class QuranRepositoryImpl implements QuranRepository {
  QuranRepositoryImpl(
    this._remote, {
    this.qul,
    this.localTimings,
    this.evenBitrate,
  });

  final QuranRemoteDataSource _remote;
  final QulRemoteDataSource? qul;
  final LocalTimingsSource? localTimings;

  /// Whether the recording at a URL has one bitrate; null if unknown.
  final Future<bool?> Function(String url)? evenBitrate;
  final _cache = <String, Future<Object>>{};

  /// Shorter recordings are read through in a moment anyway.
  static const _longMs = 120000;

  static const retryAfter = Duration(minutes: 5);
  final _passing = <String, DateTime>{};

  /// Injected for tests; the wall clock otherwise.
  DateTime Function() now = DateTime.now;

  Future<T> _memo<T extends Object>(String key, Future<T> Function() load) {
    final since = _passing[key];
    final expired =
        since != null && now().difference(since).abs() >= retryAfter;
    final hit = _cache[key];
    if (hit != null && !expired) return hit.then((v) => v as T);
    // Says something about this answer only, not about an earlier one.
    _passing.remove(key);
    final f = hit == null ? load() : _again(key, load, hit);
    _cache[key] = f;
    f.then(
      (_) {},
      onError: (Object _) {
        _cache.remove(key);
      },
    );
    return f;
  }

  Future<T> _again<T extends Object>(
    String key,
    Future<T> Function() load,
    Future<Object> kept,
  ) async {
    try {
      return await load();
    } catch (_) {
      _passing[key] = now();
      return await kept as T;
    }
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
  Future<Recitation> recitation(
    int reciterId,
    int surah, {
    bool toPlay = true,
  }) {
    final key = 'rec:$reciterId:$surah';
    // A better source that doesn't have this surah won't have it later; one
    // that couldn't be reached might, so what stands in for it is kept for
    // a while only.
    void ifPassing(Object e) {
      if (e is! ServerFailure || e.status != 404) _passing[key] = now();
    }

    Future<Recitation> find() async {
      // Timings made on this machine (forced alignment) come first.
      final local = await localTimings?.read(reciterId, surah);
      if (local != null) {
        final rec = local.toEntity();
        if (rec.sync == SyncQuality.words) return rec;
      }
      final folder = audioFolders[reciterId];
      if (folder != null) {
        return Recitation(
          audioUrl: '$folder${'$surah'.padLeft(3, '0')}.mp3',
          timings: const [],
          sync: SyncQuality.none,
        );
      }
      final q = qul;
      if (q != null &&
          (qulWordTimed.contains(reciterId) ||
              qulWordTimedSurahs.contains((reciterId, surah)))) {
        try {
          final rec = (await q.surahSegments(reciterId, surah)).toEntity();
          if (rec.sync == SyncQuality.words) {
            return rec.copyWith(
              foldsBasmala: qulFoldsBasmala.contains(reciterId),
            );
          }
        } catch (e) {
          // QUL unreachable or odd: quran.com below still works.
          ifPassing(e);
        }
      }
      final own = (await _remote.chapterAudio(reciterId, surah)).toEntity();
      if (wrongTimings.contains(reciterId) ||
          wrongSurahTimings.contains((reciterId, surah)) ||
          qulWordTimedSurahs.contains((reciterId, surah))) {
        return own.withoutTimings();
      }
      final alt = audioSubstitutes[reciterId];
      if (alt == null || own.timings.isEmpty) return own;
      try {
        final fitting = await _remote.chapterAudio(alt, surah);
        return own.copyWith(audioUrl: fitting.audioUrl);
      } catch (e) {
        ifPassing(e);
        return own; // the app's fit check takes over
      }
    }

    final rec = _memo(key, find);
    return toPlay ? rec.then(_probed) : rec;
  }

  /// Kept apart from the recitation: asking about the file again mustn't
  /// ask for its timings again, and settle for lesser ones.
  Future<Recitation> _probed(Recitation rec) async {
    final probe = evenBitrate;
    if (probe == null) return rec;
    if (rec.timings.isNotEmpty && rec.timings.last.toMs < _longMs) return rec;
    final key = 'even:${rec.audioUrl}';
    final even = await _memo(key, () async {
      final even = await probe(rec.audioUrl);
      if (even == null) _passing[key] = now(); // plays; ask again later
      return even ?? false;
    });
    return even ? rec.copyWith(evenBitrate: true) : rec;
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
