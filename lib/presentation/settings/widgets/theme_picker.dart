import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';

/// The colour themes as small previews of themselves: each card is
/// painted in its own palette, whatever the current theme is.
class ThemePicker extends ConsumerWidget {
  const ThemePicker({super.key});

  static String _label(AppLocalizations l, String id) => switch (id) {
    'night' => l.themeNight,
    'light' => l.themeLight,
    'mushaf' => l.themeMushaf,
    _ => id,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(settingsProvider.select((s) => s.theme));
    final l = context.l10n;
    return Row(
      children: [
        for (final (i, t) in TilawaColors.all.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpace.xs),
          Expanded(
            child: Pressable(
              selected: t.id == current,
              onTap: () => ref
                  .read(settingsProvider.notifier)
                  .update((s) => s.copyWith(theme: t.id)),
              child: Column(
                children: [
                  _Swatch(t),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    _label(l, t.id),
                    style: AppTypography.ui(
                      11.5,
                      weight: FontWeight.w700,
                      color: t.id == current
                          ? context.colors.accent
                          : context.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.t);
  final TilawaColors t;

  @override
  Widget build(BuildContext context) {
    final glow = t.glowFor(SurahPalette.forSurah(1));
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: t.background,
        gradient: t.auroraStrength > 0
            ? RadialGradient(
                center: const Alignment(-0.6, -0.8),
                radius: 1.3,
                colors: [
                  Color.lerp(
                    t.background,
                    SurahPalette.forSurah(1).mid,
                    0.5 * t.auroraStrength,
                  )!,
                  t.background,
                ],
              )
            : null,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: t.mushafFrame ? t.accent.withValues(alpha: 0.6) : t.stroke,
          width: t.mushafFrame ? 1.5 : 1,
        ),
      ),
      alignment: Alignment.center,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'بِسۡمِ ',
              style: TextStyle(color: t.wordPast),
            ),
            TextSpan(
              text: 'ٱللَّهِ ',
              style: TextStyle(
                color: t.wordActive,
                shadows: [
                  Shadow(color: glow.withValues(alpha: 0.6), blurRadius: 8),
                ],
              ),
            ),
            TextSpan(
              text: 'ٱلرَّحۡمَٰنِ',
              style: TextStyle(color: t.wordUpcoming),
            ),
          ],
        ),
        textDirection: TextDirection.rtl,
        // Spelled for the default face (King Fahd encoding).
        style: AppTypography.quran(15),
      ),
    );
  }
}
