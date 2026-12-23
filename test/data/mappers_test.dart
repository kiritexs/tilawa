import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/data/mappers/quran_mappers.dart';
import 'package:tilawa/data/mappers/settings_mapper.dart';
import 'package:tilawa/data/models/quran_dtos.dart';
import 'package:tilawa/data/models/settings_dto.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/domain/entities/shortcut.dart';

void main() {
  test('malformed and float segments from the API are tolerated', () {
    // Verbatim shape of quran.com's 1:3 for Alafasy, plus a float entry.
    final dto = TimestampDto.fromJson({
      'verse_key': '1:3',
      'timestamp_from': 11680,
      'timestamp_to': 16300,
      'segments': [
        [1, 11615, 12855],
        [1],
        [2, 12855.0, 16180],
        [2],
        [1],
      ],
    });
    final t = dto.toEntity();
    expect(t.verseNumber, 3);
    expect(t.segments.map((s) => (s.position, s.startMs, s.endMs)), [
      (1, 11615, 12855),
      (2, 12855, 16180),
    ]);
  });

  test('verse-number glyphs are not words', () {
    final v = VerseDto.fromJson({
      'verse_number': 1,
      'words': [
        {'position': 1, 'char_type_name': 'word', 'text_uthmani': 'بِسْمِ'},
        {'position': 2, 'char_type_name': 'end', 'text_uthmani': '١'},
      ],
    }).toEntity();
    expect(v.words.map((w) => w.text), ['بِسْمِ']);
  });

  test('words carry both encodings; pause marks join their word', () {
    final v = VerseDto.fromJson({
      'verse_number': 2,
      'words': [
        {
          'position': 4,
          'char_type_name': 'word',
          'text_uthmani': 'رَيْبَ ۛ',
          'text_qpc_hafs': 'رَيۡبَۛ',
        },
        {'position': 5, 'char_type_name': 'word', 'text_uthmani': 'فِيهِ'},
      ],
    }).toEntity();
    expect(v.words.map((w) => w.text), ['رَيْبَۛ', 'فِيهِ']);
    expect(v.words.map((w) => w.textQpc), ['رَيۡبَۛ', 'فِيهِ']);
  });

  test('QUL surah segments read like quran.com timings, in verse order', () {
    final rec = AudioFileDto.fromQul({
      'audio': {'url': 'https://audio-cdn.tarteel.ai/x/067.mp3'},
      'segments': {
        '67:2': {
          'time_from': 7229,
          'time_to': 17458,
          'segments': [
            [1, 7680, 8270],
            [2, 8320.0, 8830],
          ],
        },
        '67:1': {
          'time_from': 0,
          'time_to': 7029,
          'segments': [
            [1, 0, 910],
            [1],
          ],
        },
      },
    }).toEntity();
    expect(rec.audioUrl, endsWith('067.mp3'));
    expect(rec.sync, SyncQuality.words);
    expect(rec.timings.map((t) => t.verseNumber), [1, 2]);
    expect(rec.timings[1].segments.map((s) => (s.position, s.startMs)), [
      (1, 7680),
      (2, 8320),
    ]);
    expect(rec.timings[0].segments, hasLength(1)); // malformed [1] dropped
  });

  group('settings', () {
    test('round-trips, including an unbound shortcut', () {
      final s =
          const AppSettings(
            surah: 18,
            verse: 10,
            repeat: LoopMode.verse,
            mini: true,
            theme: 'mushaf',
            quranFont: 'amiri-quran',
            overlayScreen: 'monitor-2',
            overlayFrame: [10, 20, 640, 150],
            overlayLocked: true,
            unlockOnHover: false,
            keepScreenOn: false,
            autoCheckUpdates: false,
            skippedUpdate: '1.0.1',
            lastUpdateCheck: 1795000000000,
            overlayTextColor: 0xFFFFD68C,
            overlayPlateOpacity: 0.3,
          ).copyWith(
            shortcuts: {...defaultShortcuts}..remove(PlayerAction.toggleMini),
          );
      final back = SettingsDto(s.toDto().json).toEntity();
      expect(back.surah, 18);
      expect(back.verse, 10);
      expect(back.repeat, LoopMode.verse);
      expect(back.mini, isTrue);
      expect(back.theme, 'mushaf');
      expect(back.quranFont, 'amiri-quran');
      expect(back.overlayScreen, 'monitor-2');
      expect(back.overlayFrame, [10, 20, 640, 150]);
      expect(back.overlayLocked, isTrue);
      expect(back.unlockOnHover, isFalse);
      expect(back.keepScreenOn, isFalse);
      expect(back.autoCheckUpdates, isFalse);
      expect(back.skippedUpdate, '1.0.1');
      expect(back.lastUpdateCheck, 1795000000000);
      expect(back.overlayTextColor, 0xFFFFD68C);
      expect(back.overlayPlateOpacity, 0.3);
      expect(
        back.shortcuts[PlayerAction.playPause],
        defaultShortcuts[PlayerAction.playPause],
      );
      expect(back.shortcuts.containsKey(PlayerAction.toggleMini), isFalse);
    });

    test('an action added after the settings were saved gets its default', () {
      final json = const AppSettings().toDto().json;
      (json['shortcuts'] as Map).remove(PlayerAction.toggleOverlay.name);
      final back = SettingsDto(json).toEntity();
      expect(
        back.shortcuts[PlayerAction.toggleOverlay],
        defaultShortcuts[PlayerAction.toggleOverlay],
      );
    });

    test('a new default never takes a chord the person already uses', () {
      final json = const AppSettings().toDto().json;
      final shortcuts = json['shortcuts'] as Map;
      // They gave the lyrics' default chord to Play/Pause before the lyrics
      // action existed.
      shortcuts[PlayerAction.playPause.name] = shortcuts.remove(
        PlayerAction.toggleOverlay.name,
      );
      final back = SettingsDto(json).toEntity();
      expect(
        back.shortcuts[PlayerAction.playPause],
        defaultShortcuts[PlayerAction.toggleOverlay],
      );
      expect(back.shortcuts.containsKey(PlayerAction.toggleOverlay), isFalse);
    });

    test('settings saved before the screen switch keep the screen on', () {
      final json = const AppSettings().toDto().json..remove('keepScreenOn');
      expect(SettingsDto(json).toEntity().keepScreenOn, isTrue);
    });

    test('garbage and out-of-range values fall back to defaults', () {
      final s = const SettingsDto({
        'surah': 999,
        'volume': 'loud',
        'repeat': 'forever',
      }).toEntity();
      expect(s.surah, 114);
      expect(s.volume, const AppSettings().volume);
      expect(s.repeat, LoopMode.off);
      expect(s.shortcuts, defaultShortcuts);
    });

    test('a broken overlay frame or style falls back', () {
      final s = const SettingsDto({
        'overlayFrame': [1, 'x', 3],
        'overlayPlateOpacity': 7,
        'overlayTextScale': 0.1,
      }).toEntity();
      expect(s.overlayFrame, isEmpty);
      expect(s.overlayPlateOpacity, 1.0);
      expect(s.overlayTextScale, 0.6);
      expect(
        const SettingsDto({
          'overlayFrame': [0, 0, 0, 100],
        }).toEntity().overlayFrame,
        isEmpty,
      );
    });
  });
}
