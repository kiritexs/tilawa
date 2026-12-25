// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get languageSystem => 'مثل لغة النظام';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String versesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آية',
      many: '$count آية',
      few: '$count آيات',
      two: 'آيتان',
      one: 'آية واحدة',
      zero: 'لا آيات',
    );
    return '$_temp0';
  }

  @override
  String get panelClose => 'إغلاق (Esc)';

  @override
  String get playerActionPlayPause => 'تشغيل / إيقاف مؤقت';

  @override
  String get playerActionNextVerse => 'الآية التالية';

  @override
  String get playerActionPrevVerse => 'الآية السابقة';

  @override
  String get playerActionNextSurah => 'السورة التالية';

  @override
  String get playerActionPrevSurah => 'السورة السابقة';

  @override
  String get playerActionCycleRepeat => 'وضع التكرار';

  @override
  String get playerActionVolumeUp => 'رفع الصوت';

  @override
  String get playerActionVolumeDown => 'خفض الصوت';

  @override
  String get playerActionToggleWindow => 'إظهار / إخفاء النافذة';

  @override
  String get playerActionToggleMini => 'العرض المصغّر / الكامل';

  @override
  String get playerActionToggleOverlay => 'الآيات العائمة';

  @override
  String get playerActionToggleOverlayLock =>
      'قفل / فتح الآيات العائمة أو العرض المصغّر';

  @override
  String get playerRepeatOff => 'بدون';

  @override
  String get playerRepeatVerse => 'الآية';

  @override
  String get playerRepeatSurah => 'السورة';

  @override
  String playerRepeatState(String mode) {
    return 'التكرار: $mode';
  }

  @override
  String get playerChooseReciter => 'اختر قارئًا';

  @override
  String get playerMemoriseTooltip => 'الحفظ (تكرار مقطع من الآيات)';

  @override
  String playerSpeedTooltip(String next) {
    return 'السرعة · انقر لتصبح $next';
  }

  @override
  String get reciterSyncWords => 'كلمة بكلمة';

  @override
  String get reciterSyncVerses => 'توقيت بالآية';

  @override
  String get reciterSyncNone => 'صوت فقط';

  @override
  String get reciterSyncVersesShort => 'توقيت تقريبي للكلمات';

  @override
  String get reciterSyncNoneShort => 'صوت فقط';

  @override
  String get reciterSyncWordsHelp =>
      'يوفّر quran.com أو Tarteel توقيت كل كلمة بدقة لهذه التسجيلات.';

  @override
  String get reciterSyncVersesHelp =>
      'تتبدّل الآيات في وقتها بدقة، أما داخل الآية فتُوزَّع الكلمات بحسب توقيت قرّاء آخرين.';

  @override
  String get reciterSyncNoneHelp =>
      'لا تتوفّر توقيتات للآيات في هذه التسجيلات، لذا لا يتزامن النص مع الصوت. أظهره بالزر وتنقّل بالسهمين ← →.';

  @override
  String get recitersTitle => 'القرّاء';

  @override
  String recitersSearchHint(int count) {
    return 'ابحث بين $count من القرّاء · Search';
  }

  @override
  String recitersNoMatch(String query) {
    return 'لا يوجد قارئ يطابق «$query»';
  }

  @override
  String get surahsTitle => 'السور';

  @override
  String get surahsSearchHint => 'الاسم أو المعنى أو الرقم — أو 2:255';

  @override
  String surahsGoTo(String surah, int verse) {
    return 'الانتقال إلى $surah، الآية $verse';
  }

  @override
  String get surahsFewerVerses => 'عدد آيات هذه السورة أقل';

  @override
  String surahsNoMatch(String query) {
    return 'لا توجد سورة تطابق «$query»';
  }

  @override
  String get versesTitle => 'الآيات';

  @override
  String get surahsLoadFailed => 'تعذّر تحميل قائمة السور';

  @override
  String get reciterStyleMurattal => 'مرتّل';

  @override
  String get reciterStyleMujawwad => 'مجوّد';

  @override
  String get reciterStyleMuallim => 'معلّم';

  @override
  String get reciterStyleRadio => 'إذاعة';

  @override
  String get scrubberLabel => 'الموضع في السورة';

  @override
  String get startErrorTitle => 'تعذّر تشغيل تلاوة';

  @override
  String get startErrorMpv =>
      'مكتبة الصوت (libmpv) غير موجودة. ثبّتها ثم شغّل تلاوة من جديد:';

  @override
  String get startErrorCopy => 'نسخ الخطأ';

  @override
  String get startErrorQuit => 'إنهاء';

  @override
  String versesTitleNamed(String surah) {
    return '$surah · الآيات';
  }

  @override
  String versesSearchHint(int count) {
    return 'رقم الآية (1–$count) ثم Enter';
  }

  @override
  String get windowGoToVerse => 'الانتقال إلى آية (G)';

  @override
  String get windowFullView => 'العرض الكامل';

  @override
  String get windowMiniView => 'العرض المصغّر';

  @override
  String get windowUnpin => 'إلغاء التثبيت في المقدمة';

  @override
  String get windowKeepOnTop => 'إبقاء في المقدمة';

  @override
  String get windowSettings => 'الإعدادات';

  @override
  String get windowHideToTray => 'إخفاء إلى علبة النظام';

  @override
  String get copyVerse => 'نسخ الآية';

  @override
  String get verseCopied => 'تم نسخ الآية';

  @override
  String get stageOfflineTitle => 'تعذّر الاتصال بـ quran.com';

  @override
  String get stageOfflineBody => 'تحقّق من اتصالك بالإنترنت ثم حاول مجددًا.';

  @override
  String get stageTryAgain => 'حاول مجددًا';

  @override
  String get stageMissingTitle => 'لم يسجّلها هذا القارئ';

  @override
  String get stageMissingBody =>
      'هذه السورة غير موجودة في تسجيلاته. اختر قارئًا آخر.';

  @override
  String get stageChooseReciter => 'اختيار القارئ';

  @override
  String get stageServerTitle => 'حدثت مشكلة في quran.com';

  @override
  String get stageServerBody => 'تعذّر تحميل التلاوة. حاول مجددًا بعد قليل.';

  @override
  String get stageAudioOnly =>
      'صوت فقط: لا تتوفر توقيتات للآيات في هذا التسجيل.';

  @override
  String get stageShowText => 'إظهار النص';

  @override
  String get stageHideText => 'إخفاء النص';

  @override
  String get stageNotSynced => 'غير متزامن · تنقّل بالسهمين ← →';

  @override
  String get hifzTitle => 'الحفظ';

  @override
  String hifzIntro(String surah, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آية',
      many: '$count آية',
      few: '$count آيات',
      two: 'آيتان',
      one: 'آية واحدة',
      zero: 'لا آيات',
    );
    return 'استمع إلى بضع آيات مرارًا حتى تثبت. $surah، $_temp0.';
  }

  @override
  String get hifzNoTimings =>
      'لا تتوفر توقيتات للآيات في هذا التسجيل، فلا يمكن تقسيمه إلى آيات. اختر قارئًا بتوقيت كلمة بكلمة أو بالآية لتحفظ معه.';

  @override
  String get hifzFromVerse => 'من الآية';

  @override
  String get hifzToVerse => 'إلى الآية';

  @override
  String get hifzHearEach => 'سماع كل آية';

  @override
  String get hifzGoThrough => 'عدد مرات تكرار المقطع';

  @override
  String get hifzAfterEach => 'بعد كل استماع';

  @override
  String get hifzGapNone => 'متابعة';

  @override
  String get hifzGapShort => 'وقفة قصيرة';

  @override
  String get hifzGapRecite => 'وقفة للتسميع';

  @override
  String get hifzReciteNote =>
      'ينتظر المشغّل مدةً تقارب مدة الآية لتسمّعها بنفسك. اضغط تشغيل للمتابعة أسرع.';

  @override
  String get hifzStop => 'إيقاف';

  @override
  String get hifzRestart => 'إعادة البدء';

  @override
  String get hifzStart => 'ابدأ';

  @override
  String get hifzLess => 'أقل';

  @override
  String get hifzMore => 'أكثر';

  @override
  String scrubberVerse(int verse) {
    return 'الآية $verse';
  }

  @override
  String hifzYourTurn(int verse) {
    return 'دورك: سمّع الآية $verse';
  }

  @override
  String hifzRange(int from, int to) {
    return 'حفظ الآيات $from–$to';
  }

  @override
  String hifzHearing(int current, int total) {
    return 'استماع $current/$total';
  }

  @override
  String hifzPass(int pass) {
    return 'دورة $pass';
  }

  @override
  String hifzPassOf(int pass, int total) {
    return 'دورة $pass/$total';
  }

  @override
  String get hifzStopTooltip => 'إيقاف الحفظ';

  @override
  String get sleepTooltip => 'مؤقت النوم';

  @override
  String get sleepEndOfSurah => 'نهاية هذه السورة';

  @override
  String sleepMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة',
      many: '$minutes دقيقة',
      few: '$minutes دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get sleepTurnOff => 'إيقاف المؤقت';

  @override
  String get sleepLeftSurah => 'السورة';

  @override
  String get sleepLeftUnderMinute => '<1 د';

  @override
  String sleepLeftMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String get trayPlay => 'تشغيل';

  @override
  String get trayPause => 'إيقاف مؤقت';

  @override
  String get traySleepOn => 'مؤقت النوم (يعمل)';

  @override
  String get traySleepEndOfSurah => 'مؤقت النوم (نهاية السورة)';

  @override
  String get trayShow => 'إظهار تلاوة';

  @override
  String get trayLockOverlay => 'قفل الآيات العائمة';

  @override
  String get trayLockMini => 'قفل العرض المصغّر';

  @override
  String get unlockView => 'فتح القفل';

  @override
  String get trayOverlayOn => 'شاشة الآيات العائمة';

  @override
  String get trayMiniView => 'العرض المصغّر';

  @override
  String get trayAlwaysOnTop => 'دائمًا في المقدمة';

  @override
  String get trayQuit => 'إنهاء';

  @override
  String get settingsOverlayLocked => 'مقفلة: تمرير النقرات عبرها';

  @override
  String get settingsUnlockOnHover => 'زر فتح القفل عند المرور';

  @override
  String get overlayLocked => 'مقفلة';

  @override
  String get overlayDragToMove => 'اسحب للتحريك';

  @override
  String overlayLockWithKey(String chord) {
    return 'قفل: تمرير النقرات عبر النافذة ($chord لفتحها)';
  }

  @override
  String get overlayLockFromTray =>
      'قفل: تمرير النقرات عبر النافذة (افتحها من علبة النظام)';

  @override
  String get overlayClose => 'إغلاق الآيات العائمة';

  @override
  String get overlayNextScreen => 'نقل إلى الشاشة التالية';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsSectionShortcuts => 'الاختصارات العامة';

  @override
  String get settingsReset => 'إعادة ضبط';

  @override
  String get settingsShortcutsHint =>
      'تعمل في أي مكان على الجهاز حتى عند إخفاء تلاوة. انقر على اختصار لتغييره، ومفتاح Backspace يمسحه.';

  @override
  String get settingsSectionPlayback => 'التشغيل';

  @override
  String get settingsSpeed => 'السرعة';

  @override
  String get settingsVolume => 'مستوى الصوت';

  @override
  String get settingsAutoAdvance => 'الانتقال إلى السورة التالية تلقائيًا';

  @override
  String get settingsSectionTheme => 'السمة';

  @override
  String get settingsSectionFont => 'خط القرآن';

  @override
  String get settingsSectionDisplay => 'العرض';

  @override
  String get settingsTextSize => 'حجم الخط';

  @override
  String get settingsTranslation => 'الترجمة';

  @override
  String get settingsTranslationNone => 'بدون';

  @override
  String get settingsTranslationTooltip => 'المعنى أسفل الآية';

  @override
  String get settingsShowMeanings => 'إظهار معاني الكلمات';

  @override
  String get settingsKeepOnTop => 'إبقاء النافذة في المقدمة';

  @override
  String get settingsStartWithWindows =>
      'التشغيل عند تسجيل الدخول (في علبة النظام)';

  @override
  String get settingsKeepScreenOn => 'إبقاء الشاشة مضاءة أثناء التلاوة';

  @override
  String get settingsSectionOverlay => 'الآيات العائمة';

  @override
  String get settingsShow => 'إظهار';

  @override
  String settingsOverlayHint(String toggleKey, String lockKey) {
    return 'الآية وحدها فوق كل التطبيقات$toggleKey. اسحبها إلى أي مكان وعلى أي شاشة، وأقفلها لتمرير النقرات عبرها$lockKey. هذه الإعدادات تخص الآيات العائمة فقط.';
  }

  @override
  String settingsOverlayToggleKey(String chord) {
    return ' · $chord';
  }

  @override
  String settingsOverlayLockKey(String chord) {
    return ' · قفل/فتح $chord';
  }

  @override
  String get settingsTextColour => 'لون النص';

  @override
  String get settingsBackground => 'الخلفية';

  @override
  String get settingsBackgroundOpacity => 'عتامة الخلفية';

  @override
  String get settingsCredit =>
      'بيانات القرآن مقدَّمة من مؤسسة القرآن (Quran Foundation)\nبعض التلاوات وتوقيت الكلمات: Tarteel';

  @override
  String get settingsPressKeys => 'اضغط المفاتيح…';

  @override
  String get settingsPlusKey => '+ مفتاح';

  @override
  String get settingsNotSet => 'غير معيّن';

  @override
  String get themeNight => 'ليلي';

  @override
  String get themeLight => 'نهاري';

  @override
  String get themeMushaf => 'مصحف';

  @override
  String get fontNoteKfgqpc2010 =>
      'خط حفص لمجمع الملك فهد، مع تصحيح علامات المصحف';

  @override
  String get fontNoteAmiriQuran => 'نسخ تقليدي برخصة مفتوحة';

  @override
  String get fontNoteScheherazadeNew =>
      'SIL، علامات قرآنية شاملة جدًا، برخصة مفتوحة';

  @override
  String get overlayColorWhite => 'أبيض';

  @override
  String get overlayColorCream => 'كريمي';

  @override
  String get overlayColorGold => 'ذهبي';

  @override
  String get overlayColorMint => 'نعناعي';

  @override
  String get overlayColorSky => 'سماوي';

  @override
  String get overlayColorRose => 'وردي';

  @override
  String get overlayColorInk => 'حبري';

  @override
  String get overlayColorBlack => 'أسود';

  @override
  String get overlayColorNight => 'ليلي';

  @override
  String get overlayColorSlate => 'رمادي داكن';

  @override
  String get overlayColorNavy => 'كحلي';

  @override
  String get overlayColorForest => 'أخضر غابي';

  @override
  String get overlayColorUmber => 'بني ترابي';

  @override
  String get overlayColorPaper => 'ورقي';

  @override
  String trayScreen(int number, String size) {
    return 'شاشة $number · $size';
  }

  @override
  String trayScreenMain(String screen) {
    return '$screen (الرئيسية)';
  }

  @override
  String get surahMakki => 'مكية';

  @override
  String get surahMadani => 'مدنية';

  @override
  String get overlayLockInPlace => 'تثبيت في مكانها';

  @override
  String sleepChipMinutes(int minutes) {
    return '$minutes دقيقة';
  }

  @override
  String updateAvailable(String version) {
    return 'تتوفر تلاوة $version';
  }

  @override
  String get updateNow => 'تحديث';

  @override
  String get updateLater => 'لاحقًا';

  @override
  String get updateSkip => 'تخطي هذا الإصدار';

  @override
  String get updateWhatsNew => 'ما الجديد';

  @override
  String updateDownloading(int percent) {
    return 'جارٍ التنزيل… $percent٪';
  }

  @override
  String get updateProblemOffline =>
      'تعذّر الوصول إلى GitHub. تحقّق من الاتصال وحاول مجددًا.';

  @override
  String get updateProblemUnverified =>
      'لم يجتز الملف المنزَّل فحص التوقيع، فلم يُثبَّت شيء.';

  @override
  String get updateProblemNotInstalled =>
      'لم يُثبَّت التحديث الأخير. حاول مجددًا، أو نزّله من صفحة الإصدار.';

  @override
  String get updateProblemOther =>
      'حدث خطأ. حاول مجددًا، أو نزّله من صفحة الإصدار.';

  @override
  String get updateProblemCantVerify =>
      'وجدت هذه النسخة إصدارًا أحدث لا تستطيع التحقق منه. إن تكرر ذلك، فأعد تثبيت تلاوة من صفحة الإصدارات.';

  @override
  String get updateReleasesPage => 'صفحة الإصدارات';

  @override
  String get settingsSectionUpdates => 'التحديثات';

  @override
  String get settingsAutoCheckUpdates => 'التحقق من التحديثات تلقائيًا';

  @override
  String get settingsCheckNow => 'تحقّق الآن';

  @override
  String get updateChecking => 'جارٍ التحقق…';

  @override
  String get updateUpToDate => 'محدَّث';

  @override
  String settingsVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String trayUpdate(String version) {
    return 'التحديث إلى $version…';
  }

  @override
  String get windowSettingsUpdate => 'الإعدادات · يتوفر تحديث';
}
