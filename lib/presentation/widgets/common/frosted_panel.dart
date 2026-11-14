import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/widgets/common/glass_icon_button.dart';

/// The sheet every overlay panel (surahs, reciters, settings) sits on:
/// frosted glass over the living background, a title, a close button.
class FrostedPanel extends StatelessWidget {
  const FrostedPanel({
    super.key,
    required this.title,
    required this.onClose,
    required this.child,
    this.trailing,
  });

  final String title;
  final VoidCallback onClose;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpace.sm),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.panel,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: context.colors.stroke),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpace.lg + 2,
                    AppSpace.md,
                    AppSpace.sm,
                    AppSpace.xs,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: AppTypography.ui(17, weight: FontWeight.w700),
                        ),
                      ),
                      ?trailing,
                      GlassIconButton(
                        icon: Icons.close_rounded,
                        tooltip: context.l10n.panelClose,
                        onTap: onClose,
                      ),
                    ],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
