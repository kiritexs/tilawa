import 'package:tilawa/domain/entities/app_release.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';

/// Read-only Qur'an text and recitations. Implementations cache.
abstract interface class QuranRepository {
  Future<List<Surah>> chapters();
  Future<List<Verse>> verses(int surah);
  Future<Recitation> recitation(int reciterId, int surah);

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

/// Tilawa's own releases, published on GitHub.
abstract interface class UpdateRepository {
  /// The most recent published releases (no drafts or pre-releases),
  /// newest first; empty when none is published yet.
  Future<List<AppRelease>> releases();

  /// A small text file attached to a release (the checksums).
  Future<String> text(String url);

  /// A release file as it downloads; [onTotal] receives its size when the
  /// server says.
  Stream<List<int>> download(String url, {void Function(int total)? onTotal});
}
