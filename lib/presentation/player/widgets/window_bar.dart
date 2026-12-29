import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/settings/widgets/shortcut_labels.dart';
import 'package:tilawa/presentation/widgets/common/glass_icon_button.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';
import 'package:tilawa/presentation/updates/update_controller.dart';

/// Drag handle + where you are (tap to pick a surah) + window buttons.
class WindowBar extends ConsumerWidget {
  const WindowBar({super.key, this.compact = false});

  /// The mini view's bar: one line, smaller.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(
      playerProvider.select((s) => (s.surahInfo, s.surah, s.verseNumber)),
    );
    final s = ref.watch(
      settingsProvider.select((s) => (s.mini, s.alwaysOnTop)),
    );
    final settings = ref.read(settingsProvider.notifier);
    final window = ref.read(windowServiceProvider);
    final info = p.$1;

    final colors = context.colors;
    final l = context.l10n;
    final chevron = Icon(
      Icons.expand_more_rounded,
      size: 16,
      color: colors.textTertiary,
    );
    final englishName = Text(
      info?.nameSimple ?? 'Tilawa',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.ui(
        compact ? 11.5 : 12.5,
        weight: FontWeight.w600,
        color: colors.textSecondary,
      ),
    );

    final where = Pressable(
      onTap: () => ref.read(panelProvider.notifier).open(PlayerPanel.surahs),
      radius: AppRadius.sm,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: info == null || compact
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: englishName),
                const SizedBox(width: 2),
                chevron,
              ],
            )
          // Full view: the names on one line, the meaning under them.
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        info.nameArabic,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: AppTypography.arabicUi(
                          17,
                          weight: FontWeight.w600,
                          color: colors.textPrimary,
                        ).copyWith(height: 1.25),
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Flexible(child: englishName),
                    const SizedBox(width: 2),
                    chevron,
                  ],
                ),
                Text(
                  '${surahSubtitle(l, info)} · ${l.versesCount(info.versesCount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(10.5, color: colors.textTertiary),
                ),
              ],
            ),
    );

    final verseChip = Tooltip(
      message: l.windowGoToVerse,
      excludeFromSemantics: true,
      child: Pressable(
        label: l.windowGoToVerse,
        onTap: () => ref.read(panelProvider.notifier).open(PlayerPanel.verses),
        radius: AppRadius.pill,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          '${p.$2}:${p.$3}',
          style: AppTypography.ui(
            compact ? 11.5 : 12.5,
            weight: FontWeight.w700,
            color: context.colors.textPrimary,
          ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: (_) => window.startDragging(),
      child: SizedBox(
        // Two lines of text in the full view: as tall as they are.
        height: compact
            ? math.max(34, MediaQuery.textScalerOf(context).scale(20))
            : 22 + MediaQuery.textScalerOf(context).scale(32),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpace.sm,
            end: AppSpace.xs,
          ),
          child: Row(
            children: [
              // Expanded, not Flexible + Spacer: a Spacer would claim half
              // the free width and cut the surah's name short.
              Expanded(
                child: Row(
                  children: [
                    Flexible(child: where),
                    if (info != null) verseChip,
                  ],
                ),
              ),
              GlassIconButton(
                icon: s.$1
                    ? Icons.open_in_full_rounded
                    : Icons.close_fullscreen_rounded,
                iconSize: 15,
                size: 30,
                tooltip: s.$1 ? l.windowFullView : l.windowMiniView,
                onTap: settings.toggleMini,
              ),
              GlassIconButton(
                icon: s.$2 ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                iconSize: 15,
                size: 30,
                active: s.$2,
                tooltip: s.$2 ? l.windowUnpin : l.windowKeepOnTop,
                onTap: settings.toggleAlwaysOnTop,
              ),
              if (!compact)
                _SettingsButton(
                  update: ref.watch(updateProvider.select((u) => u.notice)),
                  onTap: () => ref
                      .read(panelProvider.notifier)
                      .open(PlayerPanel.settings),
                ),
              // The mini view's lock: clicks pass through it until it's
              // unlocked from its corner (UnlockCorner), the tray or a key.
              if (compact)
                GlassIconButton(
                  icon: Icons.lock_open_rounded,
                  iconSize: 15,
                  size: 30,
                  tooltip: !window.canClickThrough
                      ? l.overlayLockInPlace
                      : switch (boundChord(
                          ref.watch(
                            settingsProvider.select((s) => s.shortcuts),
                          ),
                          PlayerAction.toggleOverlayLock,
                        )) {
                          final c? => l.overlayLockWithKey(c),
                          null => l.overlayLockFromTray,
                        },
                  onTap: ref.read(miniLockProvider.notifier).toggle,
                ),
              GlassIconButton(
                icon: Icons.close_rounded,
                iconSize: 15,
                size: 30,
                tooltip: l.windowHideToTray,
                onTap: window.hide,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Settings, with a dot while an update is on offer (and a tooltip that
/// says so, so the dot isn't the only sign).
class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.update, required this.onTap});
  final bool update;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GlassIconButton(
          icon: Icons.tune_rounded,
          iconSize: 16,
          size: 30,
          tooltip: update ? l.windowSettingsUpdate : l.windowSettings,
          onTap: onTap,
        ),
        if (update)
          PositionedDirectional(
            top: 4,
            end: 4,
            child: IgnorePointer(
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: context.colors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
