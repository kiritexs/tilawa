import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/updates/update_controller.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';

/// Settings → Updates: the running version, what the last check found,
/// and "Check now" (or "Update" when a release is on offer; the banner is
/// behind the Settings panel).
class UpdateStatusRow extends ConsumerWidget {
  const UpdateStatusRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final colors = context.colors;
    final u = ref.watch(updateProvider);
    final version = ref.watch(appVersionProvider).value;
    final updates = ref.read(updateProvider.notifier);
    final busy =
        u.stage == UpdateStage.checking || u.stage == UpdateStage.downloading;

    final status = switch (u.stage) {
      UpdateStage.checking => l.updateChecking,
      UpdateStage.upToDate => l.updateUpToDate,
      UpdateStage.downloading => l.updateDownloading(
        ((u.progress ?? 0) * 100).round(),
      ),
      UpdateStage.failed => switch (u.problem) {
        UpdateProblem.offline => l.updateProblemOffline,
        UpdateProblem.unverified => l.updateProblemUnverified,
        UpdateProblem.cantVerify => l.updateProblemCantVerify,
        UpdateProblem.notInstalled => l.updateProblemNotInstalled,
        _ => l.updateProblemOther,
      },
      _ when u.release != null => l.updateAvailable(u.release!.version),
      _ => null,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  version == null ? '' : l.settingsVersion(version),
                  style: AppTypography.ui(13),
                ),
                if (status != null)
                  Text(
                    status,
                    style: AppTypography.ui(11.5, color: colors.textTertiary),
                  ),
                // Always there, whatever the last check found.
                Pressable(
                  onTap: updates.openReleasesPage,
                  radius: AppRadius.sm,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    l.updateReleasesPage,
                    style: AppTypography.ui(11.5, color: colors.accent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Pressable(
            onTap: busy
                ? null
                : (u.release != null
                      ? updates.update
                      : () => updates.check(manual: true)),
            selected: u.release != null,
            radius: AppRadius.pill,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: 6,
            ),
            child: Text(
              u.release != null ? l.updateNow : l.settingsCheckNow,
              style: AppTypography.ui(
                12.5,
                weight: FontWeight.w600,
                color: busy ? colors.textTertiary : colors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
