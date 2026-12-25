// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// Interface language option: follow the operating system language.
  ///
  /// In en, this message translates to:
  /// **'Same as the system'**
  String get languageSystem;

  /// Settings row label for the interface language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// Number of verses in a surah, shown in the surah header and the surah list.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 verse} other{{count} verses}}'**
  String versesCount(int count);

  /// Tooltip of the close button on every overlay panel (Esc is the key name).
  ///
  /// In en, this message translates to:
  /// **'Close (Esc)'**
  String get panelClose;

  /// Name of the play/pause action: shortcut list in Settings and tray menu.
  ///
  /// In en, this message translates to:
  /// **'Play / pause'**
  String get playerActionPlayPause;

  /// Name of the next-verse action: shortcut list, tray menu and the transport button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Next verse'**
  String get playerActionNextVerse;

  /// Name of the previous-verse action: shortcut list, tray menu and the transport button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous verse'**
  String get playerActionPrevVerse;

  /// Name of the next-surah action: shortcut list and tray menu.
  ///
  /// In en, this message translates to:
  /// **'Next surah'**
  String get playerActionNextSurah;

  /// Name of the previous-surah action: shortcut list and tray menu.
  ///
  /// In en, this message translates to:
  /// **'Previous surah'**
  String get playerActionPrevSurah;

  /// Name of the action that cycles the repeat mode: shortcut list in Settings.
  ///
  /// In en, this message translates to:
  /// **'Repeat mode'**
  String get playerActionCycleRepeat;

  /// Name of the volume-up action: shortcut list in Settings.
  ///
  /// In en, this message translates to:
  /// **'Volume up'**
  String get playerActionVolumeUp;

  /// Name of the volume-down action: shortcut list in Settings.
  ///
  /// In en, this message translates to:
  /// **'Volume down'**
  String get playerActionVolumeDown;

  /// Name of the action that shows or hides the main window: shortcut list in Settings.
  ///
  /// In en, this message translates to:
  /// **'Show / hide window'**
  String get playerActionToggleWindow;

  /// Name of the action that switches between the mini and full view: shortcut list in Settings.
  ///
  /// In en, this message translates to:
  /// **'Mini / full view'**
  String get playerActionToggleMini;

  /// Name of the action that shows the floating lyrics (the verse on top of every app): shortcut list in Settings.
  ///
  /// In en, this message translates to:
  /// **'Floating lyrics'**
  String get playerActionToggleOverlay;

  /// Name of the action that locks the floating lyrics, or the mini view when it is shown, so clicks pass through: shortcut list in Settings.
  ///
  /// In en, this message translates to:
  /// **'Lock / unlock floating lyrics or mini view'**
  String get playerActionToggleOverlayLock;

  /// Repeat mode: no repeat.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get playerRepeatOff;

  /// Repeat mode: repeat the current verse.
  ///
  /// In en, this message translates to:
  /// **'Verse'**
  String get playerRepeatVerse;

  /// Repeat mode: repeat the whole surah.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get playerRepeatSurah;

  /// Repeat button tooltip and tray menu item; mode is Off, Verse or Surah.
  ///
  /// In en, this message translates to:
  /// **'Repeat: {mode}'**
  String playerRepeatState(String mode);

  /// Placeholder in the reciter line of the player footer when no reciter is selected.
  ///
  /// In en, this message translates to:
  /// **'Choose a reciter'**
  String get playerChooseReciter;

  /// Tooltip of the memorise (hifz) button in the player footer.
  ///
  /// In en, this message translates to:
  /// **'Memorise (repeat a range of verses)'**
  String get playerMemoriseTooltip;

  /// Tooltip of the playback speed chip; next is the speed the next tap selects, like 1.25×.
  ///
  /// In en, this message translates to:
  /// **'Speed · tap for {next}'**
  String playerSpeedTooltip(String next);

  /// Reciter list group title: recordings with the exact timing of every word.
  ///
  /// In en, this message translates to:
  /// **'Word by word'**
  String get reciterSyncWords;

  /// Reciter list group title: recordings with verse timings only.
  ///
  /// In en, this message translates to:
  /// **'Verse timed'**
  String get reciterSyncVerses;

  /// Reciter list group title: recordings without verse timings.
  ///
  /// In en, this message translates to:
  /// **'Audio only'**
  String get reciterSyncNone;

  /// Short note under the reciter's name in the player footer: word timing is estimated.
  ///
  /// In en, this message translates to:
  /// **'≈ word timing'**
  String get reciterSyncVersesShort;

  /// Short note under the reciter's name in the player footer: the text is not synced to the audio.
  ///
  /// In en, this message translates to:
  /// **'audio only'**
  String get reciterSyncNoneShort;

  /// Tooltip on the 'Word by word' group header in the reciter list. Tarteel and quran.com are service names.
  ///
  /// In en, this message translates to:
  /// **'quran.com or Tarteel has the exact moment of every word for these recordings.'**
  String get reciterSyncWordsHelp;

  /// Tooltip on the 'Verse timed' group header in the reciter list.
  ///
  /// In en, this message translates to:
  /// **'Verses change exactly on time; inside a verse, words are paced by other reciters\' timing.'**
  String get reciterSyncVersesHelp;

  /// Tooltip on the 'Audio only' group header in the reciter list and on the 'Not synced' pill. The arrows are the arrow keys.
  ///
  /// In en, this message translates to:
  /// **'No verse timings exist for these recordings, so the text isn\'t synced. Show it with the button and move along with ← →.'**
  String get reciterSyncNoneHelp;

  /// Title of the reciter picker panel.
  ///
  /// In en, this message translates to:
  /// **'Reciters'**
  String get recitersTitle;

  /// Search box hint in the reciter picker; the other language is deliberately included in the hint.
  ///
  /// In en, this message translates to:
  /// **'Search {count} reciters · بحث'**
  String recitersSearchHint(int count);

  /// Empty state in the reciter picker when the search finds nothing.
  ///
  /// In en, this message translates to:
  /// **'No reciter matches “{query}”'**
  String recitersNoMatch(String query);

  /// Title of the surah picker panel.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get surahsTitle;

  /// Search box hint in the surah picker; 2:255 is an example surah:verse reference.
  ///
  /// In en, this message translates to:
  /// **'Name, meaning, number — or 2:255'**
  String get surahsSearchHint;

  /// Result row in the surah picker when the user types a reference like 2:255.
  ///
  /// In en, this message translates to:
  /// **'Go to {surah}, verse {verse}'**
  String surahsGoTo(String surah, int verse);

  /// Empty state in the surah picker when the typed verse number is past the end of the surah.
  ///
  /// In en, this message translates to:
  /// **'That surah has fewer verses'**
  String get surahsFewerVerses;

  /// Empty state in the surah picker when the search finds nothing.
  ///
  /// In en, this message translates to:
  /// **'No surah matches “{query}”'**
  String surahsNoMatch(String query);

  /// Title of the verse picker panel when no surah is loaded.
  ///
  /// In en, this message translates to:
  /// **'Verses'**
  String get versesTitle;

  /// Surah picker, when quran.com couldn't be read; a Try again button follows.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the list of surahs'**
  String get surahsLoadFailed;

  /// Recitation style: measured, plain.
  ///
  /// In en, this message translates to:
  /// **'Murattal'**
  String get reciterStyleMurattal;

  /// Recitation style: melodic.
  ///
  /// In en, this message translates to:
  /// **'Mujawwad'**
  String get reciterStyleMujawwad;

  /// Recitation style: slow, for teaching.
  ///
  /// In en, this message translates to:
  /// **'Muallim'**
  String get reciterStyleMuallim;

  /// Recitation style tag: recorded for the radio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get reciterStyleRadio;

  /// Screen readers: the name of the progress bar.
  ///
  /// In en, this message translates to:
  /// **'Position in the surah'**
  String get scrubberLabel;

  /// Title of the window shown when Tilawa can't start.
  ///
  /// In en, this message translates to:
  /// **'Tilawa couldn\'t start'**
  String get startErrorTitle;

  /// Linux only; the install commands follow.
  ///
  /// In en, this message translates to:
  /// **'The audio library (libmpv) is missing. Install it, then start Tilawa again:'**
  String get startErrorMpv;

  /// Button that copies the error's text.
  ///
  /// In en, this message translates to:
  /// **'Copy error'**
  String get startErrorCopy;

  /// Button that closes the start error window.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get startErrorQuit;

  /// Title of the verse picker panel, with the surah's name.
  ///
  /// In en, this message translates to:
  /// **'{surah} · Verses'**
  String versesTitleNamed(String surah);

  /// Search box hint in the verse picker; Enter is the key name.
  ///
  /// In en, this message translates to:
  /// **'Verse number (1–{count}), then Enter'**
  String versesSearchHint(int count);

  /// Tooltip of the verse chip in the window bar; G is the shortcut key.
  ///
  /// In en, this message translates to:
  /// **'Go to verse (G)'**
  String get windowGoToVerse;

  /// Tooltip of the window bar button that leaves the mini view.
  ///
  /// In en, this message translates to:
  /// **'Full view'**
  String get windowFullView;

  /// Tooltip of the window bar button that enters the mini view.
  ///
  /// In en, this message translates to:
  /// **'Mini view'**
  String get windowMiniView;

  /// Tooltip of the window bar pin button while the window is kept on top.
  ///
  /// In en, this message translates to:
  /// **'Unpin from top'**
  String get windowUnpin;

  /// Tooltip of the window bar pin button while the window is not on top.
  ///
  /// In en, this message translates to:
  /// **'Keep on top'**
  String get windowKeepOnTop;

  /// Tooltip of the window bar button that opens Settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get windowSettings;

  /// Tooltip of the window bar button that hides the window to the system tray.
  ///
  /// In en, this message translates to:
  /// **'Hide to tray'**
  String get windowHideToTray;

  /// Tooltip of the verse marker button that copies the verse to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy verse'**
  String get copyVerse;

  /// Feedback message when a verse has been copied to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Verse copied'**
  String get verseCopied;

  /// Error title on the verse stage when the network is down.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach quran.com'**
  String get stageOfflineTitle;

  /// Error text on the verse stage when the network is down.
  ///
  /// In en, this message translates to:
  /// **'Check your connection, then try again.'**
  String get stageOfflineBody;

  /// Retry button on the verse stage error screens.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get stageTryAgain;

  /// Error title on the verse stage when the reciter has no recording of this surah.
  ///
  /// In en, this message translates to:
  /// **'Not recorded by this reciter'**
  String get stageMissingTitle;

  /// Error text on the verse stage when the reciter has no recording of this surah.
  ///
  /// In en, this message translates to:
  /// **'This surah isn\'t in their collection. Pick another voice.'**
  String get stageMissingBody;

  /// Button on the 'not recorded' error screen; opens the reciter picker.
  ///
  /// In en, this message translates to:
  /// **'Choose reciter'**
  String get stageChooseReciter;

  /// Error title on the verse stage when the server fails.
  ///
  /// In en, this message translates to:
  /// **'quran.com had a hiccup'**
  String get stageServerTitle;

  /// Error text on the verse stage when the server fails.
  ///
  /// In en, this message translates to:
  /// **'The recitation didn\'t load. Try again in a moment.'**
  String get stageServerBody;

  /// Line on the verse stage for a recording without timings.
  ///
  /// In en, this message translates to:
  /// **'Audio only: this recording has no verse timings.'**
  String get stageAudioOnly;

  /// Button on the audio-only screen that shows the verse text anyway.
  ///
  /// In en, this message translates to:
  /// **'Show text'**
  String get stageShowText;

  /// Button above the unsynced text that goes back to audio only.
  ///
  /// In en, this message translates to:
  /// **'Hide text'**
  String get stageHideText;

  /// Pill above verse text that is not synced to the audio; the arrows are the arrow keys.
  ///
  /// In en, this message translates to:
  /// **'Not synced · move with ← →'**
  String get stageNotSynced;

  /// Title of the memorisation (hifz) panel.
  ///
  /// In en, this message translates to:
  /// **'Memorise'**
  String get hifzTitle;

  /// Intro text in the memorise panel, with the surah's name and its verse count.
  ///
  /// In en, this message translates to:
  /// **'Hear a few verses again and again until they stay. {surah}, {count, plural, =1{1 verse} other{{count} verses}}.'**
  String hifzIntro(String surah, int count);

  /// Text in the memorise panel when the current recording cannot be split into verses.
  ///
  /// In en, this message translates to:
  /// **'This recording has no verse timings, so it can\'t be split into verses. Pick a word-by-word or verse-timed reciter to memorise with.'**
  String get hifzNoTimings;

  /// Memorise panel stepper label: first verse of the range.
  ///
  /// In en, this message translates to:
  /// **'From verse'**
  String get hifzFromVerse;

  /// Memorise panel stepper label: last verse of the range.
  ///
  /// In en, this message translates to:
  /// **'To verse'**
  String get hifzToVerse;

  /// Memorise panel stepper label: how many times each verse is played.
  ///
  /// In en, this message translates to:
  /// **'Hear each verse'**
  String get hifzHearEach;

  /// Memorise panel stepper label: how many passes over the range (∞ = endless).
  ///
  /// In en, this message translates to:
  /// **'Go through the range'**
  String get hifzGoThrough;

  /// Memorise panel heading above the pause options.
  ///
  /// In en, this message translates to:
  /// **'After each hearing'**
  String get hifzAfterEach;

  /// Memorise pause option: go straight on.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get hifzGapNone;

  /// Memorise pause option: a brief pause.
  ///
  /// In en, this message translates to:
  /// **'Short pause'**
  String get hifzGapShort;

  /// Memorise pause option: wait so the user can recite the verse back.
  ///
  /// In en, this message translates to:
  /// **'Pause to recite'**
  String get hifzGapRecite;

  /// Explanation under the pause options when 'Pause to recite' is chosen.
  ///
  /// In en, this message translates to:
  /// **'The player waits about as long as the verse, so you can recite it back. Press play to continue sooner.'**
  String get hifzReciteNote;

  /// Memorise panel button: stop the practice.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get hifzStop;

  /// Memorise panel button: start the practice again with new settings.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get hifzRestart;

  /// Memorise panel button: start the practice.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get hifzStart;

  /// Tooltip of the minus button on a stepper in the memorise panel.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get hifzLess;

  /// Tooltip of the plus button on a stepper in the memorise panel.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get hifzMore;

  /// Above the timeline while hovering it: the verse at the cursor. Worded, not '27:39', which read as a time next to the play times.
  ///
  /// In en, this message translates to:
  /// **'Verse {verse}'**
  String scrubberVerse(int verse);

  /// Status pill above the verse while the player waits for the user to recite.
  ///
  /// In en, this message translates to:
  /// **'Your turn: recite verse {verse}'**
  String hifzYourTurn(int verse);

  /// First part of the memorise status pill: the verse range being practised.
  ///
  /// In en, this message translates to:
  /// **'Memorising {from}–{to}'**
  String hifzRange(int from, int to);

  /// Memorise status pill part: which hearing of the current verse this is.
  ///
  /// In en, this message translates to:
  /// **'hearing {current}/{total}'**
  String hifzHearing(int current, int total);

  /// Memorise status pill part for endless passes: the pass number.
  ///
  /// In en, this message translates to:
  /// **'pass {pass}'**
  String hifzPass(int pass);

  /// Memorise status pill part: which pass over the range this is.
  ///
  /// In en, this message translates to:
  /// **'pass {pass}/{total}'**
  String hifzPassOf(int pass, int total);

  /// Tooltip of the close button in the memorise status pill.
  ///
  /// In en, this message translates to:
  /// **'Stop memorising'**
  String get hifzStopTooltip;

  /// Tooltip of the sleep timer button and tray menu title when no timer runs.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get sleepTooltip;

  /// Sleep timer choice: stop when the current surah ends.
  ///
  /// In en, this message translates to:
  /// **'End of this surah'**
  String get sleepEndOfSurah;

  /// Sleep timer choice: stop after this many minutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String sleepMinutes(int minutes);

  /// Sleep timer choice: cancel the running timer.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get sleepTurnOff;

  /// Shown beside the moon icon while the sleep timer waits for the surah to end.
  ///
  /// In en, this message translates to:
  /// **'surah'**
  String get sleepLeftSurah;

  /// Shown beside the moon icon when less than a minute is left on the sleep timer.
  ///
  /// In en, this message translates to:
  /// **'<1m'**
  String get sleepLeftUnderMinute;

  /// Shown beside the moon icon: minutes left on the sleep timer (m = minutes).
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String sleepLeftMinutes(int minutes);

  /// Tray menu item: start playback.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get trayPlay;

  /// Tray menu item: pause playback.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get trayPause;

  /// Tray menu title while a timed sleep timer runs.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer (on)'**
  String get traySleepOn;

  /// Tray menu title while the sleep timer waits for the surah to end.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer (end of surah)'**
  String get traySleepEndOfSurah;

  /// Tray menu item: show the main window (Tilawa is the app name).
  ///
  /// In en, this message translates to:
  /// **'Show Tilawa'**
  String get trayShow;

  /// Tray menu item: lock the floating lyrics so clicks pass through.
  ///
  /// In en, this message translates to:
  /// **'Lock floating lyrics'**
  String get trayLockOverlay;

  /// Tray menu item: lock the mini view so clicks pass through it.
  ///
  /// In en, this message translates to:
  /// **'Lock mini view'**
  String get trayLockMini;

  /// Tooltip of the lock icon that appears in the corner of the locked floating lyrics or mini view when the cursor rests there; clicking it unlocks.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlockView;

  /// Tray submenu title: choose the screen for the floating lyrics.
  ///
  /// In en, this message translates to:
  /// **'Floating lyrics on'**
  String get trayOverlayOn;

  /// Tray menu item (checkable): mini view.
  ///
  /// In en, this message translates to:
  /// **'Mini view'**
  String get trayMiniView;

  /// Tray menu item (checkable): keep the window above other windows.
  ///
  /// In en, this message translates to:
  /// **'Always on top'**
  String get trayAlwaysOnTop;

  /// Tray menu item: quit the app.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get trayQuit;

  /// Settings switch, Floating lyrics section: open the floating lyrics locked, so clicks pass through to the apps below.
  ///
  /// In en, this message translates to:
  /// **'Locked: clicks pass through'**
  String get settingsOverlayLocked;

  /// Settings switch, Floating lyrics section: when locked floating lyrics or mini view show their controls (with a closed lock to click) as the cursor rests on their corner. Off: nothing shows, unlock with the shortcut or the tray.
  ///
  /// In en, this message translates to:
  /// **'Unlock button on hover'**
  String get settingsUnlockOnHover;

  /// Label in the toolbar of the locked floating lyrics (shown when the cursor rests on its corner), in place of 'Drag to move'.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get overlayLocked;

  /// Hint in the floating lyrics toolbar.
  ///
  /// In en, this message translates to:
  /// **'Drag to move'**
  String get overlayDragToMove;

  /// Tooltip of the lock button on the floating lyrics; chord is the keyboard shortcut that unlocks.
  ///
  /// In en, this message translates to:
  /// **'Lock: clicks pass through ({chord} to unlock)'**
  String overlayLockWithKey(String chord);

  /// Tooltip of the lock button on the floating lyrics when no unlock shortcut is set.
  ///
  /// In en, this message translates to:
  /// **'Lock: clicks pass through (unlock from the tray)'**
  String get overlayLockFromTray;

  /// Tooltip of the close button on the floating lyrics.
  ///
  /// In en, this message translates to:
  /// **'Close floating lyrics'**
  String get overlayClose;

  /// Tooltip of the button that moves the floating lyrics to another monitor.
  ///
  /// In en, this message translates to:
  /// **'Move to the next screen'**
  String get overlayNextScreen;

  /// Title of the Settings panel.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings section title (shown in capitals in English).
  ///
  /// In en, this message translates to:
  /// **'Global shortcuts'**
  String get settingsSectionShortcuts;

  /// Settings button that restores the default shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get settingsReset;

  /// Explanation under the Global shortcuts title. Tilawa is the app name; Backspace is a key name.
  ///
  /// In en, this message translates to:
  /// **'Work system-wide, even with Tilawa hidden. Click one to change it; Backspace clears.'**
  String get settingsShortcutsHint;

  /// Settings section title (shown in capitals in English).
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get settingsSectionPlayback;

  /// Settings row label: playback speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get settingsSpeed;

  /// Settings row label: volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get settingsVolume;

  /// Settings switch: play the next surah when one ends.
  ///
  /// In en, this message translates to:
  /// **'Continue to the next surah'**
  String get settingsAutoAdvance;

  /// Settings section title (shown in capitals in English).
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsSectionTheme;

  /// Settings section title (shown in capitals in English).
  ///
  /// In en, this message translates to:
  /// **'Qur\'an font'**
  String get settingsSectionFont;

  /// Settings section title (shown in capitals in English).
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get settingsSectionDisplay;

  /// Settings slider label: text size (main view and floating lyrics).
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get settingsTextSize;

  /// Settings row label: the translation shown under the verse.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get settingsTranslation;

  /// Translation choice and value: no translation.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get settingsTranslationNone;

  /// Tooltip of the translation dropdown.
  ///
  /// In en, this message translates to:
  /// **'Meaning under the verse'**
  String get settingsTranslationTooltip;

  /// Settings switch: show the meaning of the spoken word.
  ///
  /// In en, this message translates to:
  /// **'Show word meanings'**
  String get settingsShowMeanings;

  /// Settings switch: keep the window above other windows.
  ///
  /// In en, this message translates to:
  /// **'Keep window on top'**
  String get settingsKeepOnTop;

  /// Settings switch: launch at Windows sign-in, hidden in the tray.
  ///
  /// In en, this message translates to:
  /// **'Start at sign-in (in the tray)'**
  String get settingsStartWithWindows;

  /// Settings switch, general section: while audio plays and the window (or the floating lyrics) is showing, the screen doesn't dim or sleep. Not while Tilawa is only in the tray.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on while reciting'**
  String get settingsKeepScreenOn;

  /// Settings section title (shown in capitals in English).
  ///
  /// In en, this message translates to:
  /// **'Floating lyrics'**
  String get settingsSectionOverlay;

  /// Settings button that shows the floating lyrics.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get settingsShow;

  /// Explanation under the Floating lyrics title. toggleKey and lockKey are either empty or the shortcut hints built from the two Key messages.
  ///
  /// In en, this message translates to:
  /// **'The verse alone, above every app{toggleKey}. Drag it anywhere, on any screen; lock it to let clicks through{lockKey}. These settings change only the floating lyrics.'**
  String settingsOverlayHint(String toggleKey, String lockKey);

  /// Appended to the floating lyrics explanation: the shortcut that toggles them.
  ///
  /// In en, this message translates to:
  /// **' · {chord}'**
  String settingsOverlayToggleKey(String chord);

  /// Appended to the floating lyrics explanation: the shortcut that locks or unlocks them.
  ///
  /// In en, this message translates to:
  /// **' · lock/unlock {chord}'**
  String settingsOverlayLockKey(String chord);

  /// Settings label above the floating lyrics text colour swatches.
  ///
  /// In en, this message translates to:
  /// **'Text colour'**
  String get settingsTextColour;

  /// Settings label above the floating lyrics background colour swatches.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get settingsBackground;

  /// Settings slider label: opacity of the floating lyrics background.
  ///
  /// In en, this message translates to:
  /// **'Background opacity'**
  String get settingsBackgroundOpacity;

  /// Credit lines at the bottom of Settings. The Quran Foundation asks for the first one; keep its name.
  ///
  /// In en, this message translates to:
  /// **'Quran data provided by Quran Foundation (quran.com)\nSome recitations and word timings: Tarteel'**
  String get settingsCredit;

  /// Shown in a shortcut field while recording a new shortcut.
  ///
  /// In en, this message translates to:
  /// **'Press keys…'**
  String get settingsPressKeys;

  /// Shown in a shortcut field after the modifier keys are held, waiting for the last key.
  ///
  /// In en, this message translates to:
  /// **'+ key'**
  String get settingsPlusKey;

  /// Shown in a shortcut field when no shortcut is assigned.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get settingsNotSet;

  /// Name of the dark colour theme.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get themeNight;

  /// Name of the light colour theme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Name of the printed-mushaf colour theme.
  ///
  /// In en, this message translates to:
  /// **'Mushaf'**
  String get themeMushaf;

  /// Description under the Tilawa Hafs font in the font picker: the King Fahd Complex's font, edited.
  ///
  /// In en, this message translates to:
  /// **'King Fahd Complex\'s Hafs, with mushaf marks fixed'**
  String get fontNoteKfgqpc2010;

  /// Description under the Amiri Quran font in the font picker.
  ///
  /// In en, this message translates to:
  /// **'Classic Naskh, open licence'**
  String get fontNoteAmiriQuran;

  /// Description under the Scheherazade New font in the font picker.
  ///
  /// In en, this message translates to:
  /// **'SIL, very complete Qur\'anic marks, open licence'**
  String get fontNoteScheherazadeNew;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get overlayColorWhite;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get overlayColorCream;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get overlayColorGold;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get overlayColorMint;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get overlayColorSky;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get overlayColorRose;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Ink'**
  String get overlayColorInk;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get overlayColorBlack;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get overlayColorNight;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get overlayColorSlate;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Navy'**
  String get overlayColorNavy;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get overlayColorForest;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Umber'**
  String get overlayColorUmber;

  /// Name of a floating lyrics text or background colour, shown as the swatch tooltip.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get overlayColorPaper;

  /// Monitor entry in the tray: number as Windows lists it, then its pixel size (2560×1440).
  ///
  /// In en, this message translates to:
  /// **'Screen {number} · {size}'**
  String trayScreen(int number, String size);

  /// A monitor entry for the main display.
  ///
  /// In en, this message translates to:
  /// **'{screen} (main)'**
  String trayScreenMain(String screen);

  /// Surah revealed in Makkah (shown under its name in the Arabic interface).
  ///
  /// In en, this message translates to:
  /// **'Meccan'**
  String get surahMakki;

  /// Surah revealed in Madinah.
  ///
  /// In en, this message translates to:
  /// **'Medinan'**
  String get surahMadani;

  /// Floating lyrics lock button tooltip on Linux, where locking stops moving but cannot let clicks through.
  ///
  /// In en, this message translates to:
  /// **'Lock in place'**
  String get overlayLockInPlace;

  /// A duration choice in the sleep timer panel, e.g. 15 min.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String sleepChipMinutes(int minutes);

  /// Update notice (banner under the verse, and tray). A newer release is on GitHub.
  ///
  /// In en, this message translates to:
  /// **'Tilawa {version} is available'**
  String updateAvailable(String version);

  /// Update notice button: download and install the new version (Windows, macOS) or open its download page (Linux).
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// Update notice button: hide the notice until the next check.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// Update notice button: never offer this version again; newer ones are still offered.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get updateSkip;

  /// Update notice link: opens the release's page with its notes.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateWhatsNew;

  /// Update notice while the installer downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String updateDownloading(int percent);

  /// Update notice or Settings, after a failed check or download.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach GitHub. Check the connection and try again.'**
  String get updateProblemOffline;

  /// Update notice: the release isn't signed by Tilawa's key, or the file's size or SHA-256 isn't the signed one; nothing ran.
  ///
  /// In en, this message translates to:
  /// **'The download didn\'t pass its signature check, so nothing was installed.'**
  String get updateProblemUnverified;

  /// Update notice: the setup started last time, but Tilawa still runs the old version (Windows may have blocked it).
  ///
  /// In en, this message translates to:
  /// **'The last update didn\'t install. Try again, or download it from the release page.'**
  String get updateProblemNotInstalled;

  /// Update notice or Settings, after any other failure.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again, or download it from the release page.'**
  String get updateProblemOther;

  /// Settings, after Check now: a newer release exists but no trusted key verifies it (a wrong key in this build, or a tampered release). Never offered as an update.
  ///
  /// In en, this message translates to:
  /// **'This copy found a newer release it can\'t verify. If this keeps happening, reinstall Tilawa from the releases page.'**
  String get updateProblemCantVerify;

  /// Settings → Updates link: opens Tilawa's list of releases on GitHub, whatever the last check found.
  ///
  /// In en, this message translates to:
  /// **'Releases page'**
  String get updateReleasesPage;

  /// Settings section title.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get settingsSectionUpdates;

  /// Settings switch: look for a new release on GitHub once a day.
  ///
  /// In en, this message translates to:
  /// **'Check for updates automatically'**
  String get settingsAutoCheckUpdates;

  /// Settings button: look for a new release right away.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get settingsCheckNow;

  /// Settings, while looking for a new release.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get updateChecking;

  /// Settings, after a check found nothing newer.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get updateUpToDate;

  /// Settings, Updates section: the running app's version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// Tray menu item when a newer release is available: brings up the window with the update notice.
  ///
  /// In en, this message translates to:
  /// **'Update to {version}…'**
  String trayUpdate(String version);

  /// Tooltip of the Settings button while an update is on offer (the button shows a dot).
  ///
  /// In en, this message translates to:
  /// **'Settings · an update is available'**
  String get windowSettingsUpdate;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
