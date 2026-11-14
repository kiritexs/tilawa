import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';

/// A hoverable, clickable row surface used by list items and chips.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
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
  final bool selected;
  final bool highlighted;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.selected
        ? context.colors.glassStrong
        : (widget.highlighted || _hover
              ? context.colors.glass
              : Colors.transparent);
    return MouseRegion(
      cursor: widget.onTap == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: widget.padding,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(
              color: widget.highlighted
                  ? context.colors.accent.withValues(alpha: 0.6)
                  : (widget.selected
                        ? context.colors.stroke
                        : Colors.transparent),
              width: widget.highlighted ? 1.5 : 1.0,
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
