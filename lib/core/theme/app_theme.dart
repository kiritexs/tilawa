import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';

abstract final class AppTheme {
  /// Material theme for one of [TilawaColors]' palettes; the palette itself
  /// rides along as a theme extension (`context.colors`).
  static ThemeData of(TilawaColors c) {
    final dark = c.brightness == Brightness.dark;
    final scheme = (dark ? const ColorScheme.dark() : const ColorScheme.light())
        .copyWith(
          primary: c.accent,
          surface: c.background,
          onSurface: c.textPrimary,
        );
    final base = ThemeData(
      brightness: c.brightness,
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: [c],
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 600),
        decoration: BoxDecoration(
          color: c.tooltip,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: c.stroke),
        ),
        textStyle: AppTypography.ui(11, color: c.textPrimary),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: WidgetStateProperty.all(4),
        radius: const Radius.circular(4),
        thumbColor: WidgetStateProperty.all(c.glassStrong),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 3,
        activeTrackColor: c.textPrimary,
        inactiveTrackColor: c.glassStrong,
        thumbColor: c.textPrimary,
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      textSelectionTheme: TextSelectionThemeData(cursorColor: c.accent),
    );
    return base.copyWith(
      textTheme: GoogleFonts.manropeTextTheme(base.textTheme).apply(
        bodyColor: c.textPrimary,
        displayColor: c.textPrimary,
        // Manrope has no Arabic letters (AppTypography.ui).
        fontFamilyFallback: [GoogleFonts.notoKufiArabic().fontFamily!],
      ),
    );
  }
}
