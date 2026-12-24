import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tilawa/core/storage/kept_copy.dart';

/// Every key the app stores, declared once.
abstract final class StorageKeys {
  /// JSON blob of `AppSettings` (see data/models/settings_dto.dart).
  static const settings = 'tilawa.settings.v1';

  static const all = [settings];
}

/// The only place that touches SharedPreferences. Loaded once at startup
/// so reads are synchronous.
class KeyValueStore {
  KeyValueStore._(this._prefs, this._copy);

  /// On Windows and Linux the preferences are one JSON file, rewritten in
  /// place on every save (the verse is saved as it plays). A crash or
  /// power cut mid-write leaves half a file, and every later start would
  /// fail on it, before any window shows. Such a file is set aside (kept,
  /// as `….broken`), and what it had comes back from the [KeptCopy] that
  /// every save there also writes. macOS keeps its preferences whole itself.
  ///
  /// [preferences] and [folder] are the system's, except in tests.
  static Future<KeyValueStore> open({
    Future<SharedPreferences> Function() preferences =
        SharedPreferences.getInstance,
    Directory? folder,
  }) async {
    final dir =
        folder ??
        (Platform.isMacOS ? null : await getApplicationSupportDirectory());
    final copy = dir == null ? null : KeptCopy(_in(dir, 'settings-copy.json'));
    SharedPreferences prefs;
    try {
      prefs = await preferences();
    } on Exception catch (e) {
      // dart:io reports bytes that aren't UTF-8 as a FileSystemException
      // with no OS error; with one (a locked file, no permission) the file
      // may be fine.
      final broken =
          e is FormatException ||
          (e is FileSystemException && e.osError == null);
      if (dir == null || !broken) rethrow;
      if (kDebugMode) debugPrint('[settings] unreadable, set aside: $e');
      final file = _in(dir, 'shared_preferences.json');
      if (file.existsSync()) await file.rename('${file.path}.broken');
      prefs = await preferences();
    }
    // Also after a cut that left the file empty, which reads as no settings.
    if (copy != null && !StorageKeys.all.any(prefs.containsKey)) {
      for (final MapEntry(:key, :value) in copy.read().entries) {
        if (StorageKeys.all.contains(key)) await prefs.setString(key, value);
      }
    }
    return KeyValueStore._(prefs, copy);
  }

  static File _in(Directory dir, String name) =>
      File('${dir.path}${Platform.pathSeparator}$name');

  final SharedPreferences _prefs;
  final KeptCopy? _copy;
  Future<void> _saving = Future.value();

  String? getString(String key) => _prefs.getString(key);

  /// One save at a time: two at once would write into the same file.
  Future<void> setString(String key, String value) {
    final save = _saving.then((_) async {
      await _prefs.setString(key, value);
      await _copy?.write({
        for (final k in StorageKeys.all) k: ?_prefs.getString(k),
      });
    });
    // The caller hears of a failure; the next save goes ahead all the same.
    _saving = save.then((_) {}, onError: (Object _) {});
    return save;
  }
}
