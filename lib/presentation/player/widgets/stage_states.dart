import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/player_state.dart';
import 'package:tilawa/presentation/player/widgets/word_view.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';

/// The verse stage's other faces: the opening basmala, loading, problems,
/// and the sync status line.
class BasmalaCard extends ConsumerStatefulWidget {
  const BasmalaCard({
    super.key,
    required this.fontSize,
    required this.glow,
    required this.face,
  });
  final double fontSize;
  final Color glow;
  final QuranFace face;

  @override
  ConsumerState<BasmalaCard> createState() => _BasmalaCardState();
}

class _BasmalaCardState extends ConsumerState<BasmalaCard>
    with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  /// Breathes with the recitation; still while paused, when a frame a
  /// 60th of a second would be drawn for nobody listening.
  void _breathe(bool on) {
    if (on == _breath.isAnimating) return;
    on ? _breath.repeat(reverse: true) : _breath.stop();
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _breathe(
      ref.watch(playerProvider.select((p) => p.playing)) &&
          !MediaQuery.disableAnimationsOf(context),
    );
    return Center(
      child: AnimatedBuilder(
        animation: _breath,
        builder: (_, _) => Text(
          switch (widget.face.encoding) {
            QuranEncoding.unicode => 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
            QuranEncoding.kingFahd => 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
          },
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: AppTypography.quran(widget.fontSize * 1.04, widget.face)
              .copyWith(
                shadows: [
                  Shadow(
                    color: widget.glow.withValues(
                      alpha:
                          0.25 +
                          0.4 * Curves.easeInOut.transform(_breath.value),
                    ),
                    blurRadius: widget.fontSize * 0.8,
                  ),
                  ...WordOutline.of(context),
                ],
              ),
        ),
      ),
    );
  }
}

class StageLoading extends StatelessWidget {
  const StageLoading({super.key, this.name});
  final String? name;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: AppMotion.slow,
        builder: (_, v, child) => Opacity(opacity: v, child: child),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (name != null)
              Text(
                name!,
                textDirection: TextDirection.rtl,
                style: AppTypography.arabicUi(
                  30,
                  weight: FontWeight.w600,
                ).copyWith(color: context.colors.textSecondary),
              ),
            const SizedBox(height: AppSpace.md),
            SizedBox(
              width: 72,
              child: LinearProgressIndicator(
                minHeight: 2,
                backgroundColor: context.colors.glass,
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A message in the verse's place, with one thing to do about it. In the
/// mini view and the floating lyrics there is room for the [short] of it
/// and the button; with larger text the rest scrolls.
class _StageMessage extends StatelessWidget {
  const _StageMessage({
    required this.full,
    required this.short,
    required this.action,
  });

  final List<Widget> full;
  final Widget short;
  final Widget action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final small = box.maxHeight < 250;
      return Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpace.xl,
            vertical: small ? AppSpace.sm : AppSpace.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (small) short else ...full,
              SizedBox(height: small ? AppSpace.sm : AppSpace.lg),
              action,
            ],
          ),
        ),
      );
    },
  );
}

class StageProblem extends StatelessWidget {
  const StageProblem({super.key, required this.problem, required this.onRetry});
  final PlayerProblem problem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (icon, title, body, action) = switch (problem) {
      PlayerProblem.offline => (
        Icons.wifi_off_rounded,
        l.stageOfflineTitle,
        l.stageOfflineBody,
        l.stageTryAgain,
      ),
      PlayerProblem.missing => (
        Icons.music_off_rounded,
        l.stageMissingTitle,
        l.stageMissingBody,
        l.stageChooseReciter,
      ),
      PlayerProblem.server => (
        Icons.cloud_off_rounded,
        l.stageServerTitle,
        l.stageServerBody,
        l.stageTryAgain,
      ),
    };
    final heading = Text(
      title,
      textAlign: TextAlign.center,
      style: AppTypography.ui(15, weight: FontWeight.w700),
    );
    return _StageMessage(
      full: [
        Icon(icon, color: context.colors.textTertiary, size: 28),
        const SizedBox(height: AppSpace.md),
        heading,
        const SizedBox(height: AppSpace.xs),
        Text(
          body,
          textAlign: TextAlign.center,
          style: AppTypography.ui(12.5, color: context.colors.textSecondary),
        ),
      ],
      short: heading,
      action: Pressable(
        onTap: onRetry,
        selected: true,
        radius: AppRadius.pill,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Text(
          action,
          style: AppTypography.ui(12.5, weight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// For a recording without verse timings: nothing pretends to follow the
/// voice. The surah and reciter, a line saying why, and a way to show the
/// text anyway.
class AudioOnlyView extends ConsumerWidget {
  const AudioOnlyView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(
      playerProvider.select((s) => (s.surahInfo, s.reciterId, s.playing)),
    );
    final reciter = ref
        .read(playerProvider.notifier)
        .reciters
        .where((r) => r.id == p.$2)
        .firstOrNull;
    final surah = p.$1 == null
        ? const SizedBox.shrink()
        : Text(
            p.$1!.nameArabic,
            textDirection: TextDirection.rtl,
            style: AppTypography.arabicUi(30, weight: FontWeight.w600),
          );
    return _StageMessage(
      full: [
        AnimatedOpacity(
          opacity: p.$3 ? 1 : 0.55,
          duration: AppMotion.slow,
          child: Icon(
            Icons.graphic_eq_rounded,
            size: 30,
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpace.md),
        surah,
        if (reciter != null) ...[
          const SizedBox(height: AppSpace.xs),
          Text(
            reciter.arabicName,
            textDirection: TextDirection.rtl,
            style: AppTypography.arabicUi(14)
                .copyWith(color: context.colors.textSecondary),
          ),
        ],
        const SizedBox(height: AppSpace.md),
        Text(
          context.l10n.stageAudioOnly,
          textAlign: TextAlign.center,
          style: AppTypography.ui(12, color: context.colors.textTertiary),
        ),
      ],
      short: surah,
      action: Pressable(
        onTap: ref.read(settingsProvider.notifier).toggleUntimedText,
        selected: true,
        radius: AppRadius.pill,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_rounded,
              size: 15,
              color: context.colors.textPrimary,
            ),
            const SizedBox(width: 8),
            Text(
              context.l10n.stageShowText,
              style: AppTypography.ui(12.5, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Above the text of a recording without timings: says it isn't synced,
/// and offers to go back to audio only.
class UntimedTextBar extends ConsumerWidget {
  const UntimedTextBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final untimed = ref.watch(
      playerProvider.select((s) => s.followingManually),
    );
    return AnimatedSize(
      duration: AppMotion.medium,
      curve: AppMotion.emphasized,
      child: !untimed
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: AppSpace.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Tooltip(
                      message: syncHelp(context.l10n, SyncQuality.none),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.glass,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: context.colors.stroke),
                        ),
                        child: Text(
                          context.l10n.stageNotSynced,
                          style: AppTypography.ui(
                            11,
                            weight: FontWeight.w600,
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Pressable(
                    onTap: ref
                        .read(settingsProvider.notifier)
                        .toggleUntimedText,
                    radius: AppRadius.pill,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Text(
                      context.l10n.stageHideText,
                      style: AppTypography.ui(
                        11,
                        weight: FontWeight.w700,
                        color: context.colors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
