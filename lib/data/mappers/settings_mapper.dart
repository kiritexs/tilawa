import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/domain/entities/shortcut.dart';
import 'package:tilawa/domain/rules/hifz.dart';
import 'package:tilawa/data/models/settings_dto.dart';

extension SettingsDtoMapper on SettingsDto {
  AppSettings toEntity() {
    const d = AppSettings();
    return AppSettings(
      reciterId: reciterId ?? d.reciterId,
      surah: (surah ?? d.surah).clamp(1, 114),
      verse: (verse ?? d.verse).clamp(1, 286),
      volume: (volume ?? d.volume).clamp(0, 100),
      rate: (rate ?? d.rate).clamp(0.5, 2.0),
      repeat: LoopMode.values.asNameMap()[repeat] ?? d.repeat,
      autoAdvance: autoAdvance ?? d.autoAdvance,
      alwaysOnTop: alwaysOnTop ?? d.alwaysOnTop,
      showMeaning: showMeaning ?? d.showMeaning,
      fontScale: (fontScale ?? d.fontScale).clamp(0.7, 1.6),
      mini: mini ?? d.mini,
      showUntimedText: showUntimedText ?? d.showUntimedText,
      quranFont: quranFont ?? d.quranFont,
      theme: theme ?? d.theme,
      overlayScreen: overlayScreen ?? d.overlayScreen,
      overlayFrame: _frame(overlayFrame),
      overlayLocked: overlayLocked ?? d.overlayLocked,
      unlockOnHover: unlockOnHover ?? d.unlockOnHover,
      overlayTextScale: (overlayTextScale ?? d.overlayTextScale).clamp(
        0.6,
        2.0,
      ),
      overlayTextColor: overlayTextColor ?? d.overlayTextColor,
      translationId: translationId ?? d.translationId,
      language: language ?? d.language,
      launchAtStartup: launchAtStartup ?? d.launchAtStartup,
      keepScreenOn: keepScreenOn ?? d.keepScreenOn,
      autoCheckUpdates: autoCheckUpdates ?? d.autoCheckUpdates,
      skippedUpdate: skippedUpdate ?? d.skippedUpdate,
      lastUpdateCheck: lastUpdateCheck ?? d.lastUpdateCheck,
      hifzVerseRepeats: (hifzVerseRepeats ?? d.hifzVerseRepeats).clamp(1, 20),
      hifzRangeRepeats: (hifzRangeRepeats ?? d.hifzRangeRepeats).clamp(0, 20),
      hifzGap: HifzGap.values.asNameMap()[hifzGap] ?? d.hifzGap,
      overlayPlateColor: overlayPlateColor ?? d.overlayPlateColor,
      overlayPlateOpacity: (overlayPlateOpacity ?? d.overlayPlateOpacity).clamp(
        0.0,
        1.0,
      ),
      shortcuts: _shortcuts(shortcuts),
    );
  }
}

/// Four positive-size numbers, or nothing (anything else is dropped).
List<double> _frame(List<dynamic>? raw) {
  final v = [
    for (final x in raw ?? const [])
      if (x is num) x.toDouble(),
  ];
  return v.length == 4 && v[2] > 0 && v[3] > 0 ? v : const [];
}

Map<PlayerAction, Shortcut> _shortcuts(Map<String, dynamic>? raw) {
  if (raw == null) return defaultShortcuts;
  final mods = ShortcutModifier.values.asNameMap();
  final out = <PlayerAction, Shortcut>{};
  final added = <PlayerAction, Shortcut>{};
  for (final a in PlayerAction.values) {
    if (!raw.containsKey(a.name)) {
      final def = defaultShortcuts[a];
      if (def != null) added[a] = def; // added after this blob was saved
      continue;
    }
    final v = raw[a.name];
    if (v is Map && v['key'] is int && v['mods'] is List) {
      out[a] = Shortcut(v['key'] as int, {
        for (final m in v['mods'] as List) ?mods[m],
      });
    }
  }
  // A chord the person already uses stays theirs.
  for (final MapEntry(:key, :value) in added.entries) {
    if (!out.containsValue(value)) out[key] = value;
  }
  return out;
}

extension AppSettingsMapper on AppSettings {
  SettingsDto toDto() => SettingsDto({
    'reciterId': reciterId,
    'surah': surah,
    'verse': verse,
    'volume': volume,
    'rate': rate,
    'repeat': repeat.name,
    'autoAdvance': autoAdvance,
    'alwaysOnTop': alwaysOnTop,
    'showMeaning': showMeaning,
    'fontScale': fontScale,
    'mini': mini,
    'showUntimedText': showUntimedText,
    'quranFont': quranFont,
    'theme': theme,
    'overlayScreen': overlayScreen,
    'overlayFrame': overlayFrame,
    'overlayLocked': overlayLocked,
    'unlockOnHover': unlockOnHover,
    'overlayTextScale': overlayTextScale,
    'overlayTextColor': overlayTextColor,
    'translationId': translationId,
    'language': language,
    'launchAtStartup': launchAtStartup,
    'keepScreenOn': keepScreenOn,
    'autoCheckUpdates': autoCheckUpdates,
    'skippedUpdate': skippedUpdate,
    'lastUpdateCheck': lastUpdateCheck,
    'hifzVerseRepeats': hifzVerseRepeats,
    'hifzRangeRepeats': hifzRangeRepeats,
    'hifzGap': hifzGap.name,
    'overlayPlateColor': overlayPlateColor,
    'overlayPlateOpacity': overlayPlateOpacity,
    'shortcuts': {
      for (final a in PlayerAction.values)
        a.name: switch (shortcuts[a]) {
          final s? => {
            'key': s.keyId,
            'mods': [for (final m in s.modifiers) m.name],
          },
          null => null,
        },
    },
  });
}
