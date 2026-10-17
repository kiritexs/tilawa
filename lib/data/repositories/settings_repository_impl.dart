import 'dart:convert';

import 'package:tilawa/core/storage/key_value_store.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/data/mappers/settings_mapper.dart';
import 'package:tilawa/data/models/settings_dto.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._store);

  final KeyValueStore _store;

  @override
  AppSettings load() {
    final raw = _store.getString(StorageKeys.settings);
    if (raw == null) return const AppSettings();
    try {
      return SettingsDto(jsonDecode(raw) as Map<String, dynamic>).toEntity();
    } catch (_) {
      return const AppSettings(); // corrupt blob: start fresh, don't crash
    }
  }

  @override
  Future<void> save(AppSettings settings) =>
      _store.setString(StorageKeys.settings, jsonEncode(settings.toDto().json));
}
