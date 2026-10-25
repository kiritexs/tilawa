import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/presentation/library/widgets/reciter_picker_panel.dart';
import 'package:tilawa/presentation/library/widgets/surah_picker_panel.dart';
import 'package:tilawa/presentation/library/widgets/verse_picker_panel.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/widgets/aurora_background.dart';
import 'package:tilawa/presentation/player/widgets/playback_time.dart';
import 'package:tilawa/presentation/player/widgets/hifz_panel.dart';
import 'package:tilawa/presentation/player/widgets/mushaf_frame.dart';
import 'package:tilawa/presentation/player/widgets/overlay_lyrics.dart';
import 'package:tilawa/presentation/player/widgets/progress_scrubber.dart';
import 'package:tilawa/presentation/player/widgets/transport_bar.dart';
import 'package:tilawa/presentation/player/widgets/verse_stage.dart';
import 'package:tilawa/presentation/player/widgets/volume_hud.dart';
import 'package:tilawa/presentation/player/widgets/window_bar.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/settings/widgets/settings_panel.dart';

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mini = ref.watch(settingsProvider.select((s) => s.mini));
    final panel = ref.watch(panelProvider);
    final overlay = ref.watch(overlayProvider) != OverlayMode.off;
    final actions = ref.read(playerActionsProvider);
    void run(PlayerAction a) => actions.run(a);

    final colors = context.colors;
    // On Linux the window is see-through and frameless, so the app draws
    // its own rounded edge. Windows rounds and frames windows itself.
    final drawEdge = defaultTargetPlatform == TargetPlatform.linux;
    final radius = BorderRadius.circular(drawEdge ? 16 : 0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: overlay
          ? const PlaybackTime(key: ValueKey('overlay'), child: OverlayLyrics())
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
                        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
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
                    child: Focus(
                      autofocus: true,
                      child: Listener(
                        onPointerSignal: (e) {
                          if (e is PointerScrollEvent &&
                              panel == PlayerPanel.none) {
                            ref
                                .read(playerProvider.notifier)
                                .nudgeVolume(e.scrollDelta.dy < 0 ? 4 : -4);
                          }
                        },
                        child: Stack(
                          children: [
                            const Positioned.fill(child: AuroraBackground()),
                            Positioned.fill(
                              child: LayoutBuilder(
                                builder: (context, box) {
                                  final isMini = mini || box.maxHeight < 260;
                                  return AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 240),
                                    switchInCurve: const Cubic(0.16, 1, 0.3, 1),
                                    switchOutCurve: Curves.easeInCubic,
                                    layoutBuilder: (cur, prev) => Stack(
                                      fit: StackFit.expand,
                                      children: [...prev, ?cur],
                                    ),
                                    transitionBuilder: (child, animation) {
                                      final toMini =
                                          child.key == const ValueKey('mini');
                                      final curvedLayout = CurvedAnimation(
                                        parent: animation,
                                        curve: const Cubic(0.16, 1, 0.3, 1),
                                        reverseCurve: Curves.easeInCubic,
                                      );
                                      return ClipRect(
                                        child: FadeTransition(
                                          opacity: curvedLayout,
                                          child: SlideTransition(
                                            position: Tween<Offset>(
                                              begin: Offset(
                                                0,
                                                toMini ? -0.03 : 0.03,
                                              ),
                                              end: Offset.zero,
                                            ).animate(curvedLayout),
                                            child: ScaleTransition(
                                              scale: Tween<double>(
                                                begin: 0.98,
                                                end: 1.0,
                                              ).animate(curvedLayout),
                                              child: child,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                    child: isMini
                                        ? const _MiniLayout(
                                            key: ValueKey('mini'),
                                          )
                                        : const _FullLayout(
                                            key: ValueKey('full'),
                                          ),
                                  );
                                },
                              ),
                            ),
                            const Positioned.fill(child: VolumeHud()),
                            Positioned.fill(child: _PanelHost(panel: panel)),
                          ],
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
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: 0,
            maxHeight: math.max(box.maxHeight, 420.0),
            minWidth: box.maxWidth,
            maxWidth: box.maxWidth,
            child: Column(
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
            ),
          ),
        );
      },
    );
  }
}

/// Just the verse. Controls surface only while the cursor is over it.
class _MiniLayout extends ConsumerStatefulWidget {
  const _MiniLayout({super.key});

  @override
  ConsumerState<_MiniLayout> createState() => _MiniLayoutState();
}

class _MiniLayoutState extends ConsumerState<_MiniLayout> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final scale = ref.watch(settingsProvider.select((s) => s.fontScale));
    final window = ref.read(windowServiceProvider);
    return ClipRect(
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onPanStart: (_) => window.startDragging(),
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedOpacity(
                  opacity: _hover ? 0.35 : 1,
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
                child: _Reveal(
                  show: _hover,
                  child: const WindowBar(compact: true),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 2,
                child: _Reveal(
                  show: _hover,
                  child: const Center(child: TransportButtons(scale: 0.78)),
                ),
              ),
              Positioned(
                left: AppSpace.lg,
                right: AppSpace.lg,
                bottom: -6,
                child: AnimatedOpacity(
                  opacity: _hover ? 1 : 0.55,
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

class _Reveal extends StatelessWidget {
  const _Reveal({required this.show, required this.child});
  final bool show;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !show,
    child: AnimatedOpacity(
      opacity: show ? 1 : 0,
      duration: AppMotion.medium,
      child: AnimatedSlide(
        offset: show ? Offset.zero : const Offset(0, 0.15),
        duration: AppMotion.medium,
        curve: AppMotion.emphasized,
        child: child,
      ),
    ),
  );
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
