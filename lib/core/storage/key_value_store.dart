import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every key the app stores, declared once.
abstract final class StorageKeys {
  /// JSON blob of `AppSettings` (see data/models/settings_dto.dart).
  static const settings = 'tilawa.settings.v1';
}

/// The only place that touches SharedPreferences. Loaded once at startup
/// so reads are synchronous.
class KeyValueStore {
  KeyValueStore._(this._prefs);

  /// On Windows and Linux the preferences are one JSON file, rewritten in
  /// place on every save (the verse is saved as it plays). A crash or
  /// power cut mid-write leaves half a file, and every later start would
  /// fail on it, before any window shows. Such a file is set aside (kept,
  /// as `….broken`) and the app starts with default settings.
  static Future<KeyValueStore> open() async {
    try {
      return KeyValueStore._(await SharedPreferences.getInstance());
    } on FormatException catch (e) {
      return _afterReset(e);
    } on FileSystemException catch (e) {
      // dart:io reports bytes that aren't UTF-8 this way, with no OS error;
      // with one (a locked file, no permission) the file may be fine.
      if (e.osError != null) rethrow;
      return _afterReset(e);
    }
  }

  static Future<KeyValueStore> _afterReset(Object e) async {
    if (kDebugMode) debugPrint('[settings] unreadable, reset: $e');
    await _setAsideBrokenFile();
    return KeyValueStore._(await SharedPreferences.getInstance());
  }

  /// Where shared_preferences keeps its file on Windows and Linux.
  static Future<void> _setAsideBrokenFile() async {
    final dir = await getApplicationSupportDirectory();
    final file = File(
      '${dir.path}${Platform.pathSeparator}'
      'shared_preferences.json',
    );
    if (file.existsSync()) await file.rename('${file.path}.broken');
  }

  final SharedPreferences _prefs;

  String? getString(String key) => _prefs.getString(key);
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);
}
