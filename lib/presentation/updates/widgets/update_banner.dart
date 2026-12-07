import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/updates/update_controller.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';

/// The quiet update notice under the verse: what's on offer, and the
/// user's choice (Update, Later, Skip this version). Nothing when there's
/// no update, and never in the mini view or the floating lyrics.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(updateProvider);
    return AnimatedSize(
      duration: AppMotion.medium,
      curve: AppMotion.emphasized,
      alignment: AlignmentDirectional.topCenter,
      child: u.notice
          ? _Card(state: u)
          : const SizedBox(width: double.infinity),
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({required this.state});
  final UpdateState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final colors = context.colors;
    final updates = ref.read(updateProvider.notifier);
    final release = state.release!;
    final downloading = state.stage == UpdateStage.downloading;
    final problem = switch (state.problem) {
      UpdateProblem.offline => l.updateProblemOffline,
      UpdateProblem.unverified => l.updateProblemUnverified,
      UpdateProblem.cantVerify => l.updateProblemCantVerify,
      UpdateProblem.notInstalled => l.updateProblemNotInstalled,
      UpdateProblem.other => l.updateProblemOther,
      null => null,
    };

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.sm,
        AppSpace.xs,
        AppSpace.sm,
        0,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.panel,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: colors.stroke),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.system_update_alt_rounded,
                    size: 18,
                    color: colors.accent,
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      downloading
                          ? l.updateDownloading(
                              ((state.progress ?? 0) * 100).round(),
                            )
                          : l.updateAvailable(release.version),
                      style: AppTypography.ui(13, weight: FontWeight.w700),
                    ),
                  ),
                  if (!downloading)
                    Pressable(
                      onTap: updates.openReleasePage,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: 4,
                      ),
                      child: Text(
                        l.updateWhatsNew,
                        style: AppTypography.ui(12, color: colors.accent),
                      ),
                    ),
                ],
              ),
              if (downloading)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.sm),
                  child: LinearProgressIndicator(
                    value: state.progress,
                    minHeight: 3,
                    color: colors.accent,
                    backgroundColor: colors.stroke,
                  ),
                ),
              if (problem != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.xs),
                  child: Text(
                    problem,
                    style: AppTypography.ui(12, color: colors.textSecondary),
                  ),
                ),
              if (!downloading)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.xs),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: AppSpace.xs,
                    runSpacing: AppSpace.xs,
                    children: [
                      _Button(l.updateSkip, onTap: updates.skip),
                      _Button(l.updateLater, onTap: updates.later),
                      _Button(
                        l.updateNow,
                        onTap: updates.update,
                        primary: true,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button(this.label, {required this.onTap, this.primary = false});
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    selected: primary,
    radius: AppRadius.pill,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: 6),
    child: Text(
      label,
      style: AppTypography.ui(
        12.5,
        weight: primary ? FontWeight.w700 : FontWeight.w500,
        color: primary ? context.colors.accent : context.colors.textSecondary,
      ),
    ),
  );
}
