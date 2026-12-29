import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/library/widgets/reciter_picker_panel.dart';
import 'package:tilawa/presentation/library/widgets/surah_picker_panel.dart';
import 'package:tilawa/presentation/library/widgets/verse_picker_panel.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/window_mode.dart';
import 'package:tilawa/presentation/player/widgets/aurora_background.dart';
import 'package:tilawa/presentation/player/widgets/playback_time.dart';
import 'package:tilawa/presentation/player/widgets/hifz_panel.dart';
import 'package:tilawa/presentation/player/widgets/mode_transition.dart';
import 'package:tilawa/presentation/player/widgets/mushaf_frame.dart';
import 'package:tilawa/presentation/player/widgets/overlay_lyrics.dart';
import 'package:tilawa/presentation/player/widgets/progress_scrubber.dart';
import 'package:tilawa/presentation/player/widgets/transport_bar.dart';
import 'package:tilawa/presentation/player/widgets/unlock_corner.dart';
import 'package:tilawa/presentation/player/widgets/verse_stage.dart';
import 'package:tilawa/presentation/player/widgets/volume_hud.dart';
import 'package:tilawa/presentation/player/widgets/window_bar.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/settings/widgets/settings_panel.dart';
import 'package:tilawa/presentation/widgets/common/glass_icon_button.dart';
import 'package:tilawa/presentation/widgets/common/keyboard_home.dart';
import 'package:tilawa/presentation/widgets/common/resize_grips.dart';
import 'package:tilawa/presentation/widgets/common/reveal.dart';
import 'package:tilawa/presentation/updates/widgets/update_banner.dart';

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // What the window shows: switched mid-fade by ModeTransition, so the
    // layout always matches the window's size.
    final mode = ref.watch(presentedModeProvider);
    final mini = mode == WindowMode.mini;
    final overlay = mode == WindowMode.overlay;
    final panel = ref.watch(panelProvider);
    // An open panel covers the stage. Its frosted glass blurs what is
    // behind it on every frame drawn, so nothing behind it moves while it
    // is open: no frames while the panel itself is still (2026-11-18,
    // documents/performance.md). Hovering and scrolling it still draw.
    final covered = panel != PlayerPanel.none;
    final actions = ref.read(playerActionsProvider);
    void run(PlayerAction a) => actions.run(a);

    final colors = context.colors;
    // On Linux the window is see-through and frameless, so the app draws
    // its own rounded edge. Windows rounds and frames windows itself.
    final drawEdge = defaultTargetPlatform == TargetPlatform.linux;
    final radius = BorderRadius.circular(drawEdge ? 16 : 0);

    return ModeVeil(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: overlay
            ? const PlaybackTime(
                key: ValueKey('overlay'),
                child: OverlayLyrics(),
              )
            : ClipRRect(
                key: const ValueKey('normal'),
                borderRadius: radius,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: drawEdge
                        ? Border.all(color: colors.stroke, width: 1)
                        : null,
                  ),
                  child: PlaybackTime(
                    running: !covered,
                    child: CallbackShortcuts(
                      bindings: {
                        if (panel == PlayerPanel.none) ...{
                          const SingleActivator(LogicalKeyboardKey.space): () =>
                              run(PlayerAction.playPause),
                          const SingleActivator(
                            LogicalKeyboardKey.arrowRight,
                          ): () =>
                              run(PlayerAction.nextVerse),
                          const SingleActivator(
                            LogicalKeyboardKey.arrowLeft,
                          ): () =>
                              run(PlayerAction.prevVerse),
                          const SingleActivator(
                            LogicalKeyboardKey.arrowUp,
                          ): () =>
                              run(PlayerAction.volumeUp),
                          const SingleActivator(
                            LogicalKeyboardKey.arrowDown,
                          ): () =>
                              run(PlayerAction.volumeDown),
                          const SingleActivator(LogicalKeyboardKey.keyM): () =>
                              run(PlayerAction.toggleMini),
                          const SingleActivator(LogicalKeyboardKey.keyL): () =>
                              run(PlayerAction.toggleOverlay),
                          const SingleActivator(LogicalKeyboardKey.keyR): () =>
                              run(PlayerAction.cycleRepeat),
                          const SingleActivator(LogicalKeyboardKey.keyG): () =>
                              ref
                                  .read(panelProvider.notifier)
                                  .open(PlayerPanel.verses),
                          const SingleActivator(LogicalKeyboardKey.keyS): () =>
                              ref
                                  .read(panelProvider.notifier)
                                  .open(PlayerPanel.surahs),
                          const SingleActivator(LogicalKeyboardKey.keyF): () =>
                              ref
                                  .read(panelProvider.notifier)
                                  .open(PlayerPanel.reciters),
                          const SingleActivator(LogicalKeyboardKey.keyH): () =>
                              ref
                                  .read(panelProvider.notifier)
                                  .open(PlayerPanel.hifz),
                          const SingleActivator(LogicalKeyboardKey.keyW): () =>
                              ref
                                  .read(settingsProvider.notifier)
                                  .update(
                                    (s) =>
                                        s.copyWith(showMeaning: !s.showMeaning),
                                  ),
                        },
                        const SingleActivator(LogicalKeyboardKey.escape): () =>
                            panel != PlayerPanel.none
                            ? ref.read(panelProvider.notifier).close()
                            : ref.read(windowServiceProvider).hide(),
                      },
                      child: KeyboardHome(
                        child: Listener(
                          // The wheel is the volume, unless what is under
                          // the cursor scrolls (a long translation): it
                          // registers first, and the first one wins.
                          onPointerSignal: (e) {
                            if (e is! PointerScrollEvent ||
                                e.scrollDelta.dy == 0 ||
                                panel != PlayerPanel.none) {
                              return;
                            }
                            GestureBinding.instance.pointerSignalResolver
                                .register(
                                  e,
                                  (_) => ref
                                      .read(playerProvider.notifier)
                                      .nudgeVolume(
                                        e.scrollDelta.dy < 0 ? 4 : -4,
                                      ),
                                );
                          },
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: TickerMode(
                                  enabled: !covered,
                                  child: const AuroraBackground(),
                                ),
                              ),
                              Positioned.fill(
                                child: ExcludeSemantics(
                                  excluding: covered,
                                  child: ExcludeFocus(
                                    excluding: covered,
                                    child: TickerMode(
                                      enabled: !covered,
                                      child: LayoutBuilder(
                                        builder: (context, box) {
                                          final isMini =
                                              mini || box.maxHeight < 260;
                                          // Also when a too-small window still
                                          // says "full" (the size fallback).
                                          return isMini
                                              ? const _MiniLayout(
                                                  key: ValueKey('mini'),
                                                )
                                              : const _FullLayout(
                                                  key: ValueKey('full'),
                                                );
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const Positioned.fill(child: VolumeHud()),
                              Positioned.fill(child: _PanelHost(panel: panel)),
                              const Positioned.fill(child: ResizeGrips()),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _FullLayout extends ConsumerWidget {
  const _FullLayout({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scale = ref.watch(settingsProvider.select((s) => s.fontScale));
    return LayoutBuilder(
      builder: (context, box) {
        return Column(
          children: [
            const WindowBar(),
            Expanded(
              child: MushafFrame(
                child: VerseStage(
                  // Grows a little with the window, then the user's scale.
                  fontSize: (box.maxWidth / 13).clamp(26.0, 40.0) * scale,
                ),
              ),
            ),
            // Only when a newer release is on offer; the user chooses. Large
            // text in the smallest window scrolls.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: box.maxHeight * 0.3),
              child: const SingleChildScrollView(child: UpdateBanner()),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.sm,
                AppSpace.xs,
                AppSpace.sm,
                AppSpace.md,
              ),
              child: TransportBar(),
            ),
          ],
        );
      },
    );
  }
}

/// Just the verse. Controls surface only while the cursor is over it, or
/// the keyboard on one of them.
class _MiniLayout extends ConsumerStatefulWidget {
  const _MiniLayout({super.key});

  @override
  ConsumerState<_MiniLayout> createState() => _MiniLayoutState();
}

class _MiniLayoutState extends ConsumerState<_MiniLayout> {
  bool _wanted = false;

  @override
  Widget build(BuildContext context) {
    final scale = ref.watch(settingsProvider.select((s) => s.fontScale));
    final window = ref.read(windowServiceProvider);
    // Locked, clicks pass through: no controls, no dragging. A locked
    // window gets no mouse-out, so a hover from before locking is dropped.
    final locked = ref.watch(miniLockProvider);
    final hoverUnlock = ref.watch(
      settingsProvider.select((s) => s.unlockOnHover),
    );
    final show = _wanted && !locked;
    return ClipRect(
      child: RevealArea(
        onChanged: (v) => setState(() => _wanted = v),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onPanStart: locked ? null : (_) => window.startDragging(),
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedOpacity(
                  opacity: show ? 0.35 : 1,
                  duration: AppMotion.medium,
                  child: VerseStage(
                    fontSize: 25 * scale,
                    showTranslation: false,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: Reveal(
                  show: show,
                  locked: locked,
                  slide: const Offset(0, 0.15),
                  child: const WindowBar(compact: true),
                ),
              ),
              // Locked: the top bar's lock button, closed, in its place
              // (before the close button), when the cursor rests there.
              if (locked && hoverUnlock)
                PositionedDirectional(
                  top: 2,
                  end: AppSpace.xs + 30,
                  child: UnlockCorner(
                    child: GlassIconButton(
                      icon: Icons.lock_rounded,
                      iconSize: 15,
                      size: 30,
                      active: true,
                      tooltip: context.l10n.unlockView,
                      onTap: ref.read(miniLockProvider.notifier).unlock,
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 2,
                child: Reveal(
                  show: show,
                  locked: locked,
                  slide: const Offset(0, 0.15),
                  child: const Center(child: TransportButtons(scale: 0.78)),
                ),
              ),
              Positioned(
                left: AppSpace.lg,
                right: AppSpace.lg,
                bottom: -6,
                child: AnimatedOpacity(
                  opacity: show ? 1 : 0.55,
                  duration: AppMotion.medium,
                  child: const ProgressScrubber(showTimes: false),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PanelHost extends ConsumerWidget {
  const _PanelHost({required this.panel});
  final PlayerPanel panel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final close = ref.read(panelProvider.notifier).close;
    final Widget? child = switch (panel) {
      PlayerPanel.none => null,
      PlayerPanel.surahs => SurahPickerPanel(onClose: close),
      PlayerPanel.verses => VersePickerPanel(onClose: close),
      PlayerPanel.reciters => ReciterPickerPanel(onClose: close),
      PlayerPanel.settings => SettingsPanel(onClose: close),
      PlayerPanel.hifz => HifzPanel(onClose: close),
    };
    return IgnorePointer(
      ignoring: child == null,
      child: AnimatedSwitcher(
        duration: AppMotion.medium,
        switchInCurve: AppMotion.emphasized,
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: a.drive(
              Tween(begin: const Offset(0, 0.04), end: Offset.zero),
            ),
            child: c,
          ),
        ),
        child: child == null
            ? const SizedBox.expand(key: ValueKey('none'))
            : KeyedSubtree(key: ValueKey(panel), child: child),
      ),
    );
  }
}
