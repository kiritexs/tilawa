import 'package:tilawa/core/platform/window_service.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:material_ui/material_ui.dart' show IconData, Icons;
import 'package:tilawa/presentation/l10n/l10n.dart';

/// Wording for player concepts, shared by the buttons, the shortcut editor
/// and the tray menu so each thing has one name everywhere.
String actionLabel(AppLocalizations l, PlayerAction a) => switch (a) {
  PlayerAction.playPause => l.playerActionPlayPause,
  PlayerAction.nextVerse => l.playerActionNextVerse,
  PlayerAction.prevVerse => l.playerActionPrevVerse,
  PlayerAction.nextSurah => l.playerActionNextSurah,
  PlayerAction.prevSurah => l.playerActionPrevSurah,
  PlayerAction.cycleRepeat => l.playerActionCycleRepeat,
  PlayerAction.volumeUp => l.playerActionVolumeUp,
  PlayerAction.volumeDown => l.playerActionVolumeDown,
  PlayerAction.toggleWindow => l.playerActionToggleWindow,
  PlayerAction.toggleMini => l.playerActionToggleMini,
  PlayerAction.toggleOverlay => l.playerActionToggleOverlay,
  PlayerAction.toggleOverlayLock => l.playerActionToggleOverlayLock,
};

/// The speeds offered by the speed chip and Settings.
const playbackRates = [0.75, 1.0, 1.25, 1.5];

/// `1×`, `1.25×`.
String rateLabel(double r) => '${r == r.roundToDouble() ? r.toInt() : r}×';

String repeatLabel(AppLocalizations l, LoopMode m) => switch (m) {
  LoopMode.off => l.playerRepeatOff,
  LoopMode.verse => l.playerRepeatVerse,
  LoopMode.surah => l.playerRepeatSurah,
};

/// Arabic-Indic digits: ٢٥٥ for 255.
String arabicDigits(int n) => n
    .toString()
    .split('')
    .map((c) => String.fromCharCode(0x0660 + c.codeUnitAt(0) - 0x30))
    .join();

String formatTime(int ms) {
  final s = (ms / 1000).floor();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  final mm = h > 0 ? m.toString().padLeft(2, '0') : '$m';
  return '${h > 0 ? '$h:' : ''}$mm:${sec.toString().padLeft(2, '0')}';
}

/// Reciter-list groups: what the source offers.
String syncGroupTitle(AppLocalizations l, SyncQuality q) => switch (q) {
  SyncQuality.words => l.reciterSyncWords,
  SyncQuality.verses => l.reciterSyncVerses,
  SyncQuality.none => l.reciterSyncNone,
};

/// Short state under the reciter's name; empty when sync is exact.
String syncShort(AppLocalizations l, SyncQuality q) => switch (q) {
  SyncQuality.words => '',
  SyncQuality.verses => l.reciterSyncVersesShort,
  SyncQuality.none => l.reciterSyncNoneShort,
};

String syncHelp(AppLocalizations l, SyncQuality q) => switch (q) {
  SyncQuality.words => l.reciterSyncWordsHelp,
  SyncQuality.verses => l.reciterSyncVersesHelp,
  SyncQuality.none => l.reciterSyncNoneHelp,
};

IconData syncIcon(SyncQuality q) => switch (q) {
  SyncQuality.words => Icons.graphic_eq_rounded,
  SyncQuality.verses => Icons.segment_rounded,
  SyncQuality.none => Icons.headphones_rounded,
};

extension IfEmpty on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

/// "Screen 2 · 2560×1440 (main)".
String screenLabel(AppLocalizations l, ScreenInfo s) {
  final size = '${s.pixels.width.round()}×${s.pixels.height.round()}';
  // Isolated in Arabic, or the two numbers trade places around the ×.
  final name = l.trayScreen(
    s.number,
    l.localeName == 'ar' ? '\u2066$size\u2069' : size,
  );
  return s.primary ? l.trayScreenMain(name) : name;
}

/// A surah's name where one is shown, in the interface's language.
String surahName(AppLocalizations l, Surah s) =>
    l.localeName == 'ar' && s.nameArabic.isNotEmpty
    ? s.nameArabic
    : s.nameSimple;

/// A reciter's name where one is shown, in the interface's language.
String reciterName(AppLocalizations l, Reciter r) =>
    l.localeName == 'ar' && r.arabicName.isNotEmpty ? r.arabicName : r.name;

/// How a recording was recited, from the catalogue's English word.
String reciterStyle(AppLocalizations l, String style) => switch (style) {
  'Murattal' => l.reciterStyleMurattal,
  'Mujawwad' => l.reciterStyleMujawwad,
  'Muallim' => l.reciterStyleMuallim,
  'Radio' => l.reciterStyleRadio,
  _ => style,
};

/// The line under a surah's name: its English meaning, or, in Arabic
/// (where the meaning would repeat the name), Meccan / Medinan.
String surahSubtitle(AppLocalizations l, Surah s) => l.localeName == 'ar'
    ? (s.revelationPlace == 'madinah' ? l.surahMadani : l.surahMakki)
    : s.translatedName;
