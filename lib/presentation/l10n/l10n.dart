import 'dart:ui' show PlatformDispatcher;

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:tilawa/presentation/l10n/gen/app_localizations.dart';

export 'package:tilawa/presentation/l10n/gen/app_localizations.dart';

/// Every translation the app needs: its own strings, then Material's,
/// Cupertino's and the widgets' (text direction), in the same languages.
///
/// Not the generated `AppLocalizations.localizationsDelegates`: in Flutter
/// 3.50, gen-l10n still lists flutter_localizations' Material and Cupertino
/// delegates. Since 3.47 the widgets come from material_ui and cupertino_ui,
/// which read their own localization types, so those delegates would leave
/// tooltips and text menus in English in the Arabic interface.
const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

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
