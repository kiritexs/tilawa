// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get languageSystem => 'Same as the system';

  @override
  String get settingsLanguage => 'Language';

  @override
  String versesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verses',
      one: '1 verse',
    );
    return '$_temp0';
  }

  @override
  String get panelClose => 'Close (Esc)';

  @override
  String get playerActionPlayPause => 'Play / pause';

  @override
  String get playerActionNextVerse => 'Next verse';

  @override
  String get playerActionPrevVerse => 'Previous verse';

  @override
  String get playerActionNextSurah => 'Next surah';

  @override
  String get playerActionPrevSurah => 'Previous surah';

  @override
  String get playerActionCycleRepeat => 'Repeat mode';

  @override
  String get playerActionVolumeUp => 'Volume up';

  @override
  String get playerActionVolumeDown => 'Volume down';

  @override
  String get playerActionToggleWindow => 'Show / hide window';

  @override
  String get playerActionToggleMini => 'Mini / full view';

  @override
  String get playerActionToggleOverlay => 'Floating lyrics';

  @override
  String get playerActionToggleOverlayLock =>
      'Lock / unlock floating lyrics or mini view';

  @override
  String get playerRepeatOff => 'Off';

  @override
  String get playerRepeatVerse => 'Verse';

  @override
  String get playerRepeatSurah => 'Surah';

  @override
  String playerRepeatState(String mode) {
    return 'Repeat: $mode';
  }

  @override
  String get playerChooseReciter => 'Choose a reciter';

  @override
  String get playerMemoriseTooltip => 'Memorise (repeat a range of verses)';

  @override
  String playerSpeedTooltip(String next) {
    return 'Speed · tap for $next';
  }

  @override
  String get reciterSyncWords => 'Word by word';

  @override
  String get reciterSyncVerses => 'Verse timed';

  @override
  String get reciterSyncNone => 'Audio only';

  @override
  String get reciterSyncVersesShort => '≈ word timing';

  @override
  String get reciterSyncNoneShort => 'audio only';

  @override
  String get reciterSyncWordsHelp =>
      'quran.com or Tarteel has the exact moment of every word for these recordings.';

  @override
  String get reciterSyncVersesHelp =>
      'Verses change exactly on time; inside a verse, words are paced by other reciters\' timing.';

  @override
  String get reciterSyncNoneHelp =>
      'No verse timings exist for these recordings, so the text isn\'t synced. Show it with the button and move along with ← →.';

  @override
  String get recitersTitle => 'Reciters';

  @override
  String recitersSearchHint(int count) {
    return 'Search $count reciters · بحث';
  }

  @override
  String recitersNoMatch(String query) {
    return 'No reciter matches “$query”';
  }

  @override
  String get surahsTitle => 'Surahs';

  @override
  String get surahsSearchHint => 'Name, meaning, number — or 2:255';

  @override
  String surahsGoTo(String surah, int verse) {
    return 'Go to $surah, verse $verse';
  }

  @override
  String get surahsFewerVerses => 'That surah has fewer verses';

  @override
  String surahsNoMatch(String query) {
    return 'No surah matches “$query”';
  }

  @override
  String get versesTitle => 'Verses';

  @override
  String get surahsLoadFailed => 'Couldn\'t load the list of surahs';

  @override
  String get reciterStyleMurattal => 'Murattal';

  @override
  String get reciterStyleMujawwad => 'Mujawwad';

  @override
  String get reciterStyleMuallim => 'Muallim';

  @override
  String get reciterStyleRadio => 'Radio';

  @override
  String get scrubberLabel => 'Position in the surah';

  @override
  String get startErrorTitle => 'Tilawa couldn\'t start';

  @override
  String get startErrorMpv =>
      'The audio library (libmpv) is missing. Install it, then start Tilawa again:';

  @override
  String get startErrorCopy => 'Copy error';

  @override
  String get startErrorQuit => 'Quit';

  @override
  String versesTitleNamed(String surah) {
    return '$surah · Verses';
  }

  @override
  String versesSearchHint(int count) {
    return 'Verse number (1–$count), then Enter';
  }

  @override
  String get windowGoToVerse => 'Go to verse (G)';

  @override
  String get windowFullView => 'Full view';

  @override
  String get windowMiniView => 'Mini view';

  @override
  String get windowUnpin => 'Unpin from top';

  @override
  String get windowKeepOnTop => 'Keep on top';

  @override
  String get windowSettings => 'Settings';

  @override
  String get windowHideToTray => 'Hide to tray';

  @override
  String get copyVerse => 'Copy verse';

  @override
  String get verseCopied => 'Verse copied';

  @override
  String get stageOfflineTitle => 'Can\'t reach quran.com';

  @override
  String get stageOfflineBody => 'Check your connection, then try again.';

  @override
  String get stageTryAgain => 'Try again';

  @override
  String get stageMissingTitle => 'Not recorded by this reciter';

  @override
  String get stageMissingBody =>
      'This surah isn\'t in their collection. Pick another voice.';

  @override
  String get stageChooseReciter => 'Choose reciter';

  @override
  String get stageServerTitle => 'quran.com had a hiccup';

  @override
  String get stageServerBody =>
      'The recitation didn\'t load. Try again in a moment.';

  @override
  String get stageAudioOnly =>
      'Audio only: this recording has no verse timings.';

  @override
  String get stageShowText => 'Show text';

  @override
  String get stageHideText => 'Hide text';

  @override
  String get stageNotSynced => 'Not synced · move with ← →';

  @override
  String get hifzTitle => 'Memorise';

  @override
  String hifzIntro(String surah, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verses',
      one: '1 verse',
    );
    return 'Hear a few verses again and again until they stay. $surah, $_temp0.';
  }

  @override
  String get hifzNoTimings =>
      'This recording has no verse timings, so it can\'t be split into verses. Pick a word-by-word or verse-timed reciter to memorise with.';

  @override
  String get hifzFromVerse => 'From verse';

  @override
  String get hifzToVerse => 'To verse';

  @override
  String get hifzHearEach => 'Hear each verse';

  @override
  String get hifzGoThrough => 'Go through the range';

  @override
  String get hifzAfterEach => 'After each hearing';

  @override
  String get hifzGapNone => 'Continue';

  @override
  String get hifzGapShort => 'Short pause';

  @override
  String get hifzGapRecite => 'Pause to recite';

  @override
  String get hifzReciteNote =>
      'The player waits about as long as the verse, so you can recite it back. Press play to continue sooner.';

  @override
  String get hifzStop => 'Stop';

  @override
  String get hifzRestart => 'Restart';

  @override
  String get hifzStart => 'Start';

  @override
  String get hifzLess => 'Less';

  @override
  String get hifzMore => 'More';

  @override
  String scrubberVerse(int verse) {
    return 'Verse $verse';
  }

  @override
  String hifzYourTurn(int verse) {
    return 'Your turn: recite verse $verse';
  }

  @override
  String hifzRange(int from, int to) {
    return 'Memorising $from–$to';
  }

  @override
  String hifzHearing(int current, int total) {
    return 'hearing $current/$total';
  }

  @override
  String hifzPass(int pass) {
    return 'pass $pass';
  }

  @override
  String hifzPassOf(int pass, int total) {
    return 'pass $pass/$total';
  }

  @override
  String get hifzStopTooltip => 'Stop memorising';

  @override
  String get sleepTooltip => 'Sleep timer';

  @override
  String get sleepEndOfSurah => 'End of this surah';

  @override
  String sleepMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get sleepTurnOff => 'Turn off';

  @override
  String get sleepLeftSurah => 'surah';

  @override
  String get sleepLeftUnderMinute => '<1m';

  @override
  String sleepLeftMinutes(int minutes) {
    return '${minutes}m';
  }

  @override
  String get trayPlay => 'Play';

  @override
  String get trayPause => 'Pause';

  @override
  String get traySleepOn => 'Sleep timer (on)';

  @override
  String get traySleepEndOfSurah => 'Sleep timer (end of surah)';

  @override
  String get trayShow => 'Show Tilawa';

  @override
  String get trayLockOverlay => 'Lock floating lyrics';

  @override
  String get trayLockMini => 'Lock mini view';

  @override
  String get unlockView => 'Unlock';

  @override
  String get trayOverlayOn => 'Floating lyrics on';

  @override
  String get trayMiniView => 'Mini view';

  @override
  String get trayAlwaysOnTop => 'Always on top';

  @override
  String get trayQuit => 'Quit';

  @override
  String get settingsOverlayLocked => 'Locked: clicks pass through';

  @override
  String get settingsUnlockOnHover => 'Unlock button on hover';

  @override
  String get overlayLocked => 'Locked';

  @override
  String get overlayDragToMove => 'Drag to move';

  @override
  String overlayLockWithKey(String chord) {
    return 'Lock: clicks pass through ($chord to unlock)';
  }

  @override
  String get overlayLockFromTray =>
      'Lock: clicks pass through (unlock from the tray)';

  @override
  String get overlayClose => 'Close floating lyrics';

  @override
  String get overlayNextScreen => 'Move to the next screen';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionShortcuts => 'Global shortcuts';

  @override
  String get settingsReset => 'Reset';

  @override
  String get settingsShortcutsHint =>
      'Work system-wide, even with Tilawa hidden. Click one to change it; Backspace clears.';

  @override
  String get settingsSectionPlayback => 'Playback';

  @override
  String get settingsSpeed => 'Speed';

  @override
  String get settingsVolume => 'Volume';

  @override
  String get settingsAutoAdvance => 'Continue to the next surah';

  @override
  String get settingsSectionTheme => 'Theme';

  @override
  String get settingsSectionFont => 'Qur\'an font';

  @override
  String get settingsSectionDisplay => 'Display';

  @override
  String get settingsTextSize => 'Text size';

  @override
  String get settingsTranslation => 'Translation';

  @override
  String get settingsTranslationNone => 'None';

  @override
  String get settingsTranslationTooltip => 'Meaning under the verse';

  @override
  String get settingsShowMeanings => 'Show word meanings';

  @override
  String get settingsKeepOnTop => 'Keep window on top';

  @override
  String get settingsStartWithWindows => 'Start at sign-in (in the tray)';

  @override
  String get settingsKeepScreenOn => 'Keep the screen on while reciting';

  @override
  String get settingsSectionOverlay => 'Floating lyrics';

  @override
  String get settingsShow => 'Show';

  @override
  String settingsOverlayHint(String toggleKey, String lockKey) {
    return 'The verse alone, above every app$toggleKey. Drag it anywhere, on any screen; lock it to let clicks through$lockKey. These settings change only the floating lyrics.';
  }

  @override
  String settingsOverlayToggleKey(String chord) {
    return ' · $chord';
  }

  @override
  String settingsOverlayLockKey(String chord) {
    return ' · lock/unlock $chord';
  }

  @override
  String get settingsTextColour => 'Text colour';

  @override
  String get settingsBackground => 'Background';

  @override
  String get settingsBackgroundOpacity => 'Background opacity';

  @override
  String get settingsCredit =>
      'Quran data provided by Quran Foundation (quran.com)\nSome recitations and word timings: Tarteel';

  @override
  String get settingsPressKeys => 'Press keys…';

  @override
  String get settingsPlusKey => '+ key';

  @override
  String get settingsNotSet => 'Not set';

  @override
  String get themeNight => 'Night';

  @override
  String get themeLight => 'Light';

  @override
  String get themeMushaf => 'Mushaf';

  @override
  String get fontNoteKfgqpc2010 =>
      'King Fahd Complex\'s Hafs, with mushaf marks fixed';

  @override
  String get fontNoteAmiriQuran => 'Classic Naskh, open licence';

  @override
  String get fontNoteScheherazadeNew =>
      'SIL, very complete Qur\'anic marks, open licence';

  @override
  String get overlayColorWhite => 'White';

  @override
  String get overlayColorCream => 'Cream';

  @override
  String get overlayColorGold => 'Gold';

  @override
  String get overlayColorMint => 'Mint';

  @override
  String get overlayColorSky => 'Sky';

  @override
  String get overlayColorRose => 'Rose';

  @override
  String get overlayColorInk => 'Ink';

  @override
  String get overlayColorBlack => 'Black';

  @override
  String get overlayColorNight => 'Night';

  @override
  String get overlayColorSlate => 'Slate';

  @override
  String get overlayColorNavy => 'Navy';

  @override
  String get overlayColorForest => 'Forest';

  @override
  String get overlayColorUmber => 'Umber';

  @override
  String get overlayColorPaper => 'Paper';

  @override
  String trayScreen(int number, String size) {
    return 'Screen $number · $size';
  }

  @override
  String trayScreenMain(String screen) {
    return '$screen (main)';
  }

  @override
  String get surahMakki => 'Meccan';

  @override
  String get surahMadani => 'Medinan';

  @override
  String get overlayLockInPlace => 'Lock in place';

  @override
  String sleepChipMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String updateAvailable(String version) {
    return 'Tilawa $version is available';
  }

  @override
  String get updateNow => 'Update';

  @override
  String get updateLater => 'Later';

  @override
  String get updateSkip => 'Skip this version';

  @override
  String get updateWhatsNew => 'What\'s new';

  @override
  String updateDownloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get updateProblemOffline =>
      'Couldn\'t reach GitHub. Check the connection and try again.';

  @override
  String get updateProblemUnverified =>
      'The download didn\'t pass its signature check, so nothing was installed.';

  @override
  String get updateProblemNotInstalled =>
      'The last update didn\'t install. Try again, or download it from the release page.';

  @override
  String get updateProblemOther =>
      'Something went wrong. Try again, or download it from the release page.';

  @override
  String get updateProblemCantVerify =>
      'This copy found a newer release it can\'t verify. If this keeps happening, reinstall Tilawa from the releases page.';

  @override
  String get updateReleasesPage => 'Releases page';

  @override
  String get settingsSectionUpdates => 'Updates';

  @override
  String get settingsAutoCheckUpdates => 'Check for updates automatically';

  @override
  String get settingsCheckNow => 'Check now';

  @override
  String get updateChecking => 'Checking…';

  @override
  String get updateUpToDate => 'Up to date';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String trayUpdate(String version) {
    return 'Update to $version…';
  }

  @override
  String get windowSettingsUpdate => 'Settings · an update is available';
}
