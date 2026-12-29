import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

/// A pill that appears briefly whenever the volume changes — from the
/// wheel, a global shortcut or settings — then gets out of the way.
class VolumeHud extends ConsumerStatefulWidget {
  const VolumeHud({super.key});

  @override
  ConsumerState<VolumeHud> createState() => _VolumeHudState();
}

class _VolumeHudState extends ConsumerState<VolumeHud> {
  bool _show = false;
  Timer? _hide;

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsProvider.select((s) => s.volume), (_, _) {
      setState(() => _show = true);
      _hide?.cancel();
      _hide = Timer(
        const Duration(milliseconds: 1100),
        () => mounted ? setState(() => _show = false) : null,
      );
    });
    final v = ref.watch(settingsProvider.select((s) => s.volume));
    final icon = v == 0
        ? Icons.volume_off_rounded
        : v < 50
        ? Icons.volume_down_rounded
        : Icons.volume_up_rounded;
    return IgnorePointer(
      child: Align(
        alignment: const Alignment(0, -0.55),
        child: AnimatedOpacity(
          opacity: _show ? 1 : 0,
          duration: AppMotion.medium,
          child: AnimatedScale(
            scale: _show ? 1 : 0.92,
            duration: AppMotion.medium,
            curve: AppMotion.emphasized,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: context.colors.tooltip,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: context.colors.stroke),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: context.colors.textPrimary),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 90,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: v / 100,
                        minHeight: 4,
                        backgroundColor: context.colors.glassStrong,
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(26),
                    child: Text(
                      '${v.round()}',
                      textAlign: TextAlign.end,
                      style: AppTypography.ui(11, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
