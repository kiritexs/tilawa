/// The stored JSON shape of the user's settings (StorageKeys.settings).
/// Every field is optional on read so old or hand-edited blobs still load.
class SettingsDto {
  const SettingsDto(this.json);

  final Map<String, dynamic> json;

  T? _get<T>(String key) => json[key] is T ? json[key] as T : null;

  int? get reciterId => _get<int>('reciterId');
  int? get surah => _get<int>('surah');
  int? get verse => _get<int>('verse');
  double? get volume => _get<num>('volume')?.toDouble();
  double? get rate => _get<num>('rate')?.toDouble();
  String? get repeat => _get<String>('repeat');
  bool? get autoAdvance => _get<bool>('autoAdvance');
  bool? get alwaysOnTop => _get<bool>('alwaysOnTop');
  bool? get showMeaning => _get<bool>('showMeaning');
  double? get fontScale => _get<num>('fontScale')?.toDouble();
  bool? get mini => _get<bool>('mini');
  bool? get showUntimedText => _get<bool>('showUntimedText');
  String? get quranFont => _get<String>('quranFont');
  String? get theme => _get<String>('theme');
  String? get overlayScreen => _get<String>('overlayScreen');
  List<dynamic>? get overlayFrame => _get<List<dynamic>>('overlayFrame');
  bool? get overlayLocked => _get<bool>('overlayLocked');
  bool? get unlockOnHover => _get<bool>('unlockOnHover');
  double? get overlayTextScale => _get<num>('overlayTextScale')?.toDouble();
  int? get overlayTextColor => _get<int>('overlayTextColor');
  int? get overlayPlateColor => _get<int>('overlayPlateColor');
  int? get translationId => _get<int>('translationId');
  String? get language => _get<String>('language');
  bool? get launchAtStartup => _get<bool>('launchAtStartup');
  bool? get keepScreenOn => _get<bool>('keepScreenOn');
  bool? get autoCheckUpdates => _get<bool>('autoCheckUpdates');
  String? get skippedUpdate => _get<String>('skippedUpdate');
  int? get lastUpdateCheck => _get<int>('lastUpdateCheck');
  int? get hifzVerseRepeats => _get<int>('hifzVerseRepeats');
  int? get hifzRangeRepeats => _get<int>('hifzRangeRepeats');
  String? get hifzGap => _get<String>('hifzGap');
  double? get overlayPlateOpacity =>
      _get<num>('overlayPlateOpacity')?.toDouble();

  /// `{actionName: {"key": hidCode, "mods": ["control", ...]}}`. An action
  /// stored as `null` was unbound on purpose; a missing one gets its default.
  Map<String, dynamic>? get shortcuts =>
      _get<Map<String, dynamic>>('shortcuts');
}
