import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/platform/window_service.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';

/// Thin strips along the window's edges and corners that resize it, as a
/// layer over the window's content (the middle lets clicks through). On
/// Linux the window has no system frame (Tilawa draws its own title bar),
/// so without them it could only be resized with the compositor's
/// shortcut. Elsewhere the system frame does this, and it draws nothing.
class ResizeGrips extends ConsumerWidget {
  const ResizeGrips({super.key});

  /// Thickness of the grab area, inside the window.
  static const _edge = 5.0;
  static const _corner = 12.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (defaultTargetPlatform != TargetPlatform.linux) {
      return const SizedBox.shrink();
    }
    final window = ref.read(windowServiceProvider);

    Widget grip(WindowEdge edge, MouseCursor cursor) => MouseRegion(
      cursor: cursor,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => window.startResizing(edge),
      ),
    );

    const ns = SystemMouseCursors.resizeUpDown;
    const ew = SystemMouseCursors.resizeLeftRight;
    const nwse = SystemMouseCursors.resizeUpLeftDownRight;
    const nesw = SystemMouseCursors.resizeUpRightDownLeft;
    return Stack(
      children: [
        // Sides first, corners on top where they meet.
        Positioned(
          top: 0,
          left: _corner,
          right: _corner,
          height: _edge,
          child: grip(WindowEdge.top, ns),
        ),
        Positioned(
          bottom: 0,
          left: _corner,
          right: _corner,
          height: _edge,
          child: grip(WindowEdge.bottom, ns),
        ),
        Positioned(
          left: 0,
          top: _corner,
          bottom: _corner,
          width: _edge,
          child: grip(WindowEdge.left, ew),
        ),
        Positioned(
          right: 0,
          top: _corner,
          bottom: _corner,
          width: _edge,
          child: grip(WindowEdge.right, ew),
        ),
        Positioned(
          top: 0,
          left: 0,
          width: _corner,
          height: _corner,
          child: grip(WindowEdge.topLeft, nwse),
        ),
        Positioned(
          top: 0,
          right: 0,
          width: _corner,
          height: _corner,
          child: grip(WindowEdge.topRight, nesw),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          width: _corner,
          height: _corner,
          child: grip(WindowEdge.bottomLeft, nesw),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          width: _corner,
          height: _corner,
          child: grip(WindowEdge.bottomRight, nwse),
        ),
      ],
    );
  }
}
