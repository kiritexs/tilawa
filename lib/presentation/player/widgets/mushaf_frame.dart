import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';

/// On the Mushaf theme, the verse sits inside a printed page border: a
/// gilded double rule with an eight-pointed star at each corner. Other
/// themes get the child untouched.
class MushafFrame extends StatelessWidget {
  const MushafFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (!colors.mushafFrame) return child;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      child: CustomPaint(
        foregroundPainter: _FramePainter(colors.accent),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.sm),
          child: child,
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.gold);
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = (Offset.zero & size).deflate(1);
    final inner = outer.deflate(5);
    final thick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = gold.withValues(alpha: 0.75);
    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = gold.withValues(alpha: 0.5);
    const r = Radius.circular(6);
    canvas.drawRRect(RRect.fromRectAndRadius(outer, r), thick);
    canvas.drawRRect(RRect.fromRectAndRadius(inner, r), thin);

    final fill = Paint()..color = gold.withValues(alpha: 0.9);
    for (final c in [
      inner.topLeft,
      inner.topRight,
      inner.bottomLeft,
      inner.bottomRight,
    ]) {
      _star(canvas, c, 7, fill);
    }
    // A small lozenge at the middle of the top and bottom rules.
    for (final c in [inner.topCenter, inner.bottomCenter]) {
      _star(canvas, c, 4.5, fill);
    }
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8 - math.pi / 2;
      final rr = i.isEven ? r : r * 0.5;
      final p = c + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.gold != gold;
}
