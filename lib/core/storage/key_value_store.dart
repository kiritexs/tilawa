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

  static Future<KeyValueStore> open() async =>
      KeyValueStore._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  String? getString(String key) => _prefs.getString(key);
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);
}
