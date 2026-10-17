import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_theme.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/screens/player_screen.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

class TilawaApp extends ConsumerWidget {
  const TilawaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(settingsProvider.select((s) => s.theme));
    final language = ref.watch(settingsProvider.select((s) => s.language));
    final locale = resolveLocale(language);
    // Letter-spacing pulls Arabic letters apart; see AppTypography.rtl.
    AppTypography.rtl = locale.languageCode == 'ar';
    return MaterialApp(
      title: 'Tilawa',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.of(TilawaColors.byId(theme)),
      themeAnimationDuration: AppMotion.slow,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const PlayerScreen(),
    );
  }
}
