import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/presentation/widgets/common/tappable.dart';

/// A hoverable, clickable row surface used by list items and chips.
class Pressable extends StatelessWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.label,
    this.selected = false,
    this.highlighted = false,
    this.radius = AppRadius.md,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpace.md,
      vertical: AppSpace.sm,
    ),
  });

  final Widget child;
  final VoidCallback? onTap;

  /// What screen readers call it, when it holds no text (a colour dot).
  final String? label;
  final bool selected;

  /// The row the arrow keys are on; looks the same as keyboard focus.
  final bool highlighted;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tappable(
      onTap: onTap,
      label: label,
      selected: selected,
      builder: (_, look) {
        final marked = highlighted || look.focus;
        return AnimatedContainer(
          duration: AppMotion.fast,
          padding: padding,
          decoration: BoxDecoration(
            color: selected
                ? colors.glassStrong
                : (marked || look.hover ? colors.glass : Colors.transparent),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: marked
                  ? colors.accent.withValues(alpha: 0.6)
                  : (selected ? colors.stroke : Colors.transparent),
              width: marked ? 1.5 : 1.0,
            ),
          ),
          child: child,
        );
      },
    );
  }
}
