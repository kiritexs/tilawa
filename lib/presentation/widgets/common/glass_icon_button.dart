import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/presentation/widgets/common/tappable.dart';

/// A round, borderless icon button with a soft hover disc. [active] tints
/// it with [activeColor] for toggles (repeat, pin). [tooltip] is also its
/// name for screen readers.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.size = 34,
    this.iconSize = 18,
    this.active = false,
    this.activeColor,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final double size;
  final double iconSize;
  final bool active;
  final Color? activeColor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Tappable(
        onTap: onTap,
        label: tooltip,
        selected: active,
        builder: (_, look) => AnimatedScale(
          scale: look.down ? 0.88 : 1,
          duration: AppMotion.fast,
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: AppMotion.fast,
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: look.hover ? colors.glassStrong : Colors.transparent,
              border: Border.all(
                color: look.focus
                    ? colors.accent.withValues(alpha: 0.6)
                    : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Icon(
              icon,
              size: iconSize,
              color: active
                  ? (activeColor ?? colors.accent)
                  : (look.hover
                        ? colors.textPrimary
                        : (color ?? colors.textSecondary)),
            ),
          ),
        ),
      ),
    );
  }
}
