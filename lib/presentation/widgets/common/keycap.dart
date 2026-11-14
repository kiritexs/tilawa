import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';

/// One key of a shortcut, drawn like a physical keycap.
class Keycap extends StatelessWidget {
  const Keycap(this.label, {super.key, this.dim = false});

  final String label;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: dim ? context.colors.glass : context.colors.glassStrong,
        borderRadius: BorderRadius.circular(6),
        // A rounded border must be one colour on every side, or painting
        // asserts and the label never draws. The key's depth is a shadow.
        border: Border.all(color: context.colors.glassStrong),
        boxShadow: const [
          BoxShadow(color: Color(0x59000000), offset: Offset(0, 2)),
        ],
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTypography.ui(
          11,
          weight: FontWeight.w700,
          color: dim ? context.colors.textTertiary : context.colors.textPrimary,
        ),
      ),
    );
  }
}
