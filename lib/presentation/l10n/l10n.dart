import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:tilawa/presentation/l10n/gen/app_localizations.dart';

export 'package:tilawa/presentation/l10n/gen/app_localizations.dart';

extension L10nX on BuildContext {
  /// The interface strings in the user's language.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// The interface languages, each named in itself.
const interfaceLanguages = <(String, String)>[
  ('en', 'English'),
  ('ar', 'العربية'),
];

/// The locale for the stored language setting: [code], or Windows'
/// language when empty, falling back to English for anything unsupported.
Locale resolveLocale(String code) {
  final want = code.isNotEmpty
      ? code
      : PlatformDispatcher.instance.locale.languageCode;
  return AppLocalizations.supportedLocales.firstWhere(
    (l) => l.languageCode == want,
    orElse: () => const Locale('en'),
  );
}

/// Strings for places without a widget tree (the tray menu).
AppLocalizations l10nFor(String code) =>
    lookupAppLocalizations(resolveLocale(code));
