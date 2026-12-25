import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';

/// Read-only Qur'an text and recitations. Implementations cache.
abstract interface class QuranRepository {
  Future<List<Surah>> chapters();
  Future<List<Verse>> verses(int surah);

  /// [toPlay] false: only its timings are needed, so nothing is asked about
  /// the audio file ([Recitation.evenBitrate] stays false).
  Future<Recitation> recitation(int reciterId, int surah, {bool toPlay = true});

  /// Reciters whose recitations carry word timings.
  List<Reciter> reciters();

  /// The meanings that can be shown under the verse.
  List<TranslationSource> translationSources();

  /// [source]'s text for every verse of [surah], keyed by verse number.
  Future<Map<int, String>> translation(int source, int surah);
}

abstract interface class SettingsRepository {
  /// Synchronous: the store is loaded before the app starts, so the first
  /// frame already has the user's settings.
  AppSettings load();
  Future<void> save(AppSettings settings);
}
