import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/library/widgets/reciter_avatar.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/widgets/progress_scrubber.dart';
import 'package:tilawa/presentation/player/widgets/sleep_button.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/widgets/common/glass_icon_button.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';

/// The full view's footer, like a music player's: who is reciting (tap to
/// change), the timeline, then repeat · transport · speed. The reciter has
/// a whole line so long names are never cut.
class TransportBar extends ConsumerWidget {
  const TransportBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repeat = ref.watch(settingsProvider.select((s) => s.repeat));
    final rate = ref.watch(settingsProvider.select((s) => s.rate));
    final hifz = ref.watch(playerProvider.select((p) => p.hifz != null));
    final l = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _ReciterLine(),
        const Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpace.md,
            AppSpace.xs,
            AppSpace.md,
            0,
          ),
          child: ProgressScrubber(),
        ),
        Row(
          children: [
            // Both sides shrink rather than overflow in a narrow window.
            Expanded(
              child: _Side(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  GlassIconButton(
                    icon: repeat == LoopMode.verse
                        ? Icons.repeat_one_rounded
                        : Icons.repeat_rounded,
                    active: repeat != LoopMode.off,
                    tooltip: l.playerRepeatState(repeatLabel(l, repeat)),
                    iconSize: 20,
                    onTap: () => ref
                        .read(playerActionsProvider)
                        .run(PlayerAction.cycleRepeat),
                  ),
                  GlassIconButton(
                    icon: Icons.school_outlined,
                    active: hifz,
                    tooltip: l.playerMemoriseTooltip,
                    iconSize: 19,
                    onTap: () =>
                        ref.read(panelProvider.notifier).open(PlayerPanel.hifz),
                  ),
                ],
              ),
            ),
            const TransportButtons(),
            Expanded(
              child: _Side(
                alignment: AlignmentDirectional.centerEnd,
                children: [
                  const SleepButton(),
                  _SpeedChip(rate: rate),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({required this.alignment, required this.children});
  final AlignmentGeometry alignment;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Row(mainAxisSize: MainAxisSize.min, children: children),
  );
}

class _ReciterLine extends ConsumerWidget {
  const _ReciterLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l = context.l10n;
    final player = ref.read(playerProvider.notifier);
    final rid = ref.watch(playerProvider.select((s) => s.reciterId));
    final reciter = player.reciters.where((r) => r.id == rid).firstOrNull;
    // What the player is actually doing now, not just what the source offers.
    final sync =
        ref.watch(playerProvider.select((s) => s.recitation?.sync)) ??
        reciter?.sync;
    final note = [
      ?reciter?.style,
      if (sync != null && syncShort(l, sync).isNotEmpty) syncShort(l, sync),
    ].join(' · ');

    return Pressable(
      onTap: () => ref.read(panelProvider.notifier).open(PlayerPanel.reciters),
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: Row(
        children: [
          ReciterAvatar(name: reciter?.name ?? '?', size: 32),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        reciter?.name ?? l.playerChooseReciter,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(13, weight: FontWeight.w700),
                      ),
                    ),
                    if (reciter != null && reciter.arabicName.isNotEmpty) ...[
                      const SizedBox(width: AppSpace.sm),
                      Flexible(
                        child: Text(
                          reciter.arabicName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: TextDirection.rtl,
                          style: AppTypography.arabicUi(
                            12.5,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (note.isNotEmpty)
                  Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(10.5, color: colors.textTertiary),
                  ),
              ],
            ),
          ),
          Icon(Icons.unfold_more_rounded, size: 16, color: colors.textTertiary),
        ],
      ),
    );
  }
}

/// Playback speed; each tap steps to the next rate.
class _SpeedChip extends ConsumerWidget {
  const _SpeedChip({required this.rate});

  final double rate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = playbackRates.indexOf(rate);
    final next = playbackRates[(i + 1) % playbackRates.length];
    return Tooltip(
      message: context.l10n.playerSpeedTooltip(rateLabel(next)),
      child: Pressable(
        onTap: () => ref.read(playerProvider.notifier).setRate(next),
        radius: AppRadius.pill,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          rateLabel(rate),
          style: AppTypography.ui(
            12,
            weight: FontWeight.w700,
            color: rate == 1.0
                ? context.colors.textSecondary
                : context.colors.accent,
          ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );
  }
}

/// Previous · play/pause · next. Shared by the full and mini views.
class TransportButtons extends ConsumerWidget {
  const TransportButtons({super.key, this.scale = 1});

  final double scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(playerProvider.select((p) => (p.playing, p.busy)));
    final actions = ref.read(playerActionsProvider);
    // Media controls keep their order in right-to-left languages too.
    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      children: [
        GlassIconButton(
          icon: Icons.skip_previous_rounded,
          size: 40 * scale,
          iconSize: 26 * scale,
          color: context.colors.textPrimary,
          tooltip: context.l10n.playerActionPrevVerse,
          onTap: () => actions.run(PlayerAction.prevVerse),
        ),
        SizedBox(width: 10 * scale),
        _PlayButton(
          playing: s.$1,
          busy: s.$2,
          size: 50 * scale,
          onTap: () => actions.run(PlayerAction.playPause),
        ),
        SizedBox(width: 10 * scale),
        GlassIconButton(
          icon: Icons.skip_next_rounded,
          size: 40 * scale,
          iconSize: 26 * scale,
          color: context.colors.textPrimary,
          tooltip: context.l10n.playerActionNextVerse,
          onTap: () => actions.run(PlayerAction.nextVerse),
        ),
      ],
    );
  }
}

class _PlayButton extends StatefulWidget {
  const _PlayButton({
    required this.playing,
    required this.busy,
    required this.size,
    required this.onTap,
  });

  final bool playing;
  final bool busy;
  final double size;
  final VoidCallback onTap;

  @override
  State<_PlayButton> createState() => _PlayButtonState();
}

class _PlayButtonState extends State<_PlayButton> {
  bool _down = false;
  bool _hover = false;

  /// The ring shows only when the wait outlasts [_ringDelay], so a quick
  /// buffer doesn't flash it.
  static const _ringDelay = Duration(milliseconds: 250);
  Timer? _ringTimer;
  bool _ring = false;

  @override
  void initState() {
    super.initState();
    _syncRing();
  }

  @override
  void didUpdateWidget(_PlayButton old) {
    super.didUpdateWidget(old);
    if (old.busy != widget.busy) _syncRing();
  }

  @override
  void dispose() {
    _ringTimer?.cancel();
    super.dispose();
  }

  void _syncRing() {
    _ringTimer?.cancel();
    if (!widget.busy) {
      if (_ring) setState(() => _ring = false);
      return;
    }
    _ringTimer = Timer(_ringDelay, () {
      if (mounted) setState(() => _ring = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.9 : (_hover ? 1.05 : 1),
          duration: AppMotion.fast,
          curve: Curves.easeOut,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.colors.playFill,
                  boxShadow: [
                    BoxShadow(
                      color: context.colors.playFill.withValues(
                        alpha: _hover ? 0.28 : 0.14,
                      ),
                      blurRadius: 22,
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: AppMotion.fast,
                  transitionBuilder: (c, a) => ScaleTransition(
                    scale: a,
                    child: FadeTransition(opacity: a, child: c),
                  ),
                  // The icon stays tappable while it waits: pause cancels.
                  child: AnimatedOpacity(
                    key: ValueKey(widget.playing),
                    opacity: _ring ? 0.55 : 1,
                    duration: AppMotion.fast,
                    child: Icon(
                      widget.playing
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: size * 0.56,
                      color: context.colors.playIcon,
                    ),
                  ),
                ),
              ),
              // Waiting for sound: the surah loading, the network catching
              // up, or a recording pressed play on that hasn't started.
              IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _ring ? 1 : 0,
                  duration: AppMotion.fast,
                  child: SizedBox(
                    width: size + 10,
                    height: size + 10,
                    child: _ring
                        ? CircularProgressIndicator(
                            strokeWidth: size * 0.05,
                            strokeCap: StrokeCap.round,
                            color: context.colors.playFill,
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
