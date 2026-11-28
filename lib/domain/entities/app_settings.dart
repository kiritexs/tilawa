import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/domain/entities/shortcut.dart';
import 'package:tilawa/domain/rules/hifz.dart';

enum LoopMode { off, verse, surah }

/// Everything the user can set, plus where they stopped listening.
class AppSettings {
  const AppSettings({
    this.reciterId = 7,
    this.surah = 1,
    this.verse = 1,
    this.volume = 80,
    this.rate = 1.0,
    this.repeat = LoopMode.off,
    this.autoAdvance = true,
    this.alwaysOnTop = false,
    this.showMeaning = false,
    this.fontScale = 1.0,
    this.mini = false,
    this.showUntimedText = false,
    this.quranFont = 'kfgqpc-2010',
    this.theme = 'night',
    this.overlayScreen = '',
    this.overlayFrame = const [],
    this.overlayLocked = false,
    this.unlockOnHover = true,
    this.overlayTextScale = 1.0,
    this.overlayTextColor = 0xFFFFFFFF,
    this.overlayPlateColor = 0xFF0B0C12,
    this.overlayPlateOpacity = 0.75,
    this.translationId = 0,
    this.language = '',
    this.launchAtStartup = false,
    this.keepScreenOn = true,
    this.autoCheckUpdates = true,
    this.skippedUpdate = '',
    this.lastUpdateCheck = 0,
    this.hifzVerseRepeats = 3,
    this.hifzRangeRepeats = 1,
    this.hifzGap = HifzGap.none,
    this.shortcuts = defaultShortcuts,
  });

  final int reciterId;
  final int surah;

  /// Last verse heard; playback resumes here on launch.
  final int verse;

  /// 0..100.
  final double volume;
  final double rate;
  final LoopMode repeat;

  /// Continue into the next surah when one ends.
  final bool autoAdvance;
  final bool alwaysOnTop;

  /// Show the spoken word's English gloss under the verse.
  final bool showMeaning;
  final double fontScale;

  /// Compact window: the verse and nothing else.
  final bool mini;

  /// For recordings without verse timings: show the (unsynced) text, moved
  /// by the listener, instead of the audio-only screen.
  final bool showUntimedText;

  /// Id of the Qur'an typeface (presentation maps it to a font).
  final String quranFont;

  /// Id of the colour theme (presentation maps it to a palette).
  final String theme;

  /// Monitor id for the floating lyrics; empty = the screen Tilawa's
  /// window is on.
  final String overlayScreen;

  /// Where the floating lyrics were left on [overlayScreen]: left, top,
  /// width, height in that screen's logical pixels, relative to its work
  /// area. Empty = bottom-centre at the default size.
  final List<double> overlayFrame;

  /// Reopen the floating lyrics click-through (locked) or movable.
  final bool overlayLocked;

  /// Locked floating views (lyrics, mini) show their controls, the lock
  /// closed, when the cursor rests where they were. Off: nothing shows
  /// and every click passes through; the hotkey and the tray unlock.
  final bool unlockOnHover;

  /// Floating lyrics only: text size multiplier, text colour and the
  /// plate behind it (ARGB ints; opacity 0 = no plate, just outlined
  /// text).
  final double overlayTextScale;
  final int overlayTextColor;
  final int overlayPlateColor;
  final double overlayPlateOpacity;

  /// Meaning shown under the verse ([TranslationSource.id]); 0 = none.
  final int translationId;

  /// Interface language code ('en', 'ar'); empty = follow Windows.
  final String language;

  /// Start Tilawa (in the tray) when signing in to Windows.
  final bool launchAtStartup;

  /// Keep the screen from sleeping while reciting with the window showing.
  final bool keepScreenOn;

  /// Look for a new release on GitHub once a day, by itself.
  final bool autoCheckUpdates;

  /// A release version the user chose to skip ("1.0.1"); empty for none.
  final String skippedUpdate;

  /// When Tilawa last looked for a release (ms since the epoch; 0 = never).
  final int lastUpdateCheck;

  /// Last used memorisation options, offered again next time.
  final int hifzVerseRepeats;
  final int hifzRangeRepeats;
  final HifzGap hifzGap;

  /// A missing entry means the action has no shortcut.
  final Map<PlayerAction, Shortcut> shortcuts;

  AppSettings copyWith({
    int? reciterId,
    int? surah,
    int? verse,
    double? volume,
    double? rate,
    LoopMode? repeat,
    bool? autoAdvance,
    bool? alwaysOnTop,
    bool? showMeaning,
    double? fontScale,
    bool? mini,
    bool? showUntimedText,
    String? quranFont,
    String? theme,
    String? overlayScreen,
    List<double>? overlayFrame,
    bool? overlayLocked,
    bool? unlockOnHover,
    double? overlayTextScale,
    int? overlayTextColor,
    int? overlayPlateColor,
    double? overlayPlateOpacity,
    int? translationId,
    String? language,
    bool? launchAtStartup,
    bool? keepScreenOn,
    bool? autoCheckUpdates,
    String? skippedUpdate,
    int? lastUpdateCheck,
    int? hifzVerseRepeats,
    int? hifzRangeRepeats,
    HifzGap? hifzGap,
    Map<PlayerAction, Shortcut>? shortcuts,
  }) => AppSettings(
    reciterId: reciterId ?? this.reciterId,
    surah: surah ?? this.surah,
    verse: verse ?? this.verse,
    volume: volume ?? this.volume,
    rate: rate ?? this.rate,
    repeat: repeat ?? this.repeat,
    autoAdvance: autoAdvance ?? this.autoAdvance,
    alwaysOnTop: alwaysOnTop ?? this.alwaysOnTop,
    showMeaning: showMeaning ?? this.showMeaning,
    fontScale: fontScale ?? this.fontScale,
    mini: mini ?? this.mini,
    showUntimedText: showUntimedText ?? this.showUntimedText,
    quranFont: quranFont ?? this.quranFont,
    theme: theme ?? this.theme,
    overlayScreen: overlayScreen ?? this.overlayScreen,
    overlayFrame: overlayFrame ?? this.overlayFrame,
    overlayLocked: overlayLocked ?? this.overlayLocked,
    unlockOnHover: unlockOnHover ?? this.unlockOnHover,
    overlayTextScale: overlayTextScale ?? this.overlayTextScale,
    overlayTextColor: overlayTextColor ?? this.overlayTextColor,
    overlayPlateColor: overlayPlateColor ?? this.overlayPlateColor,
    overlayPlateOpacity: overlayPlateOpacity ?? this.overlayPlateOpacity,
    translationId: translationId ?? this.translationId,
    language: language ?? this.language,
    launchAtStartup: launchAtStartup ?? this.launchAtStartup,
    keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    autoCheckUpdates: autoCheckUpdates ?? this.autoCheckUpdates,
    skippedUpdate: skippedUpdate ?? this.skippedUpdate,
    lastUpdateCheck: lastUpdateCheck ?? this.lastUpdateCheck,
    hifzVerseRepeats: hifzVerseRepeats ?? this.hifzVerseRepeats,
    hifzRangeRepeats: hifzRangeRepeats ?? this.hifzRangeRepeats,
    hifzGap: hifzGap ?? this.hifzGap,
    shortcuts: shortcuts ?? this.shortcuts,
  );
}
