import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';

/// Initials on a gradient picked from the name, so each reciter keeps the
/// same face everywhere without shipping photos.
class ReciterAvatar extends StatelessWidget {
  const ReciterAvatar({super.key, required this.name, this.size = 36});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = name
        .split(RegExp(r'[\s-]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final initials = parts.isEmpty
        ? '?'
        : (parts.first[0] + (parts.length > 1 ? parts.last[0] : ''))
              .toUpperCase();
    final palette = SurahPalette
        .all[name.codeUnits.fold(0, (a, b) => a + b) % SurahPalette.all.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.mid, palette.deep],
        ),
        border: Border.all(color: palette.glow.withValues(alpha: 0.35)),
      ),
      // A picture of the name beside it: it stays its size, and isn't read.
      child: ExcludeSemantics(
        child: Text(
          initials,
          textScaler: TextScaler.noScaling,
          style: AppTypography.ui(
            size * 0.36,
            weight: FontWeight.w800,
            color: palette.glow,
          ),
        ),
      ),
    );
  }
}
