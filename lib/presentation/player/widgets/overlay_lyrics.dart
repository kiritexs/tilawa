import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_theme.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/player/widgets/unlock_corner.dart';
import 'package:tilawa/presentation/player/widgets/verse_stage.dart';
import 'package:tilawa/presentation/player/widgets/word_view.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/presentation/settings/widgets/shortcut_labels.dart';
import 'package:tilawa/presentation/widgets/common/glass_icon_button.dart';

/// The floating lyrics: only the verse, in the user's text colour on the
/// user's plate (Settings → Floating lyrics), never the app theme.
///
/// Unlocked: drag anywhere to move it, onto any screen; hovering shows a
/// toolbar (next screen, lock, close) and a resize corner. Locked: the
/// window ignores the mouse and clicks reach the apps below; unlock from
/// the tray.
class OverlayLyrics extends ConsumerStatefulWidget {
  const OverlayLyrics({super.key});

  @override
  ConsumerState<OverlayLyrics> createState() => _OverlayLyricsState();
}

class _OverlayLyricsState extends ConsumerState<OverlayLyrics> {
  bool _hover = false;

  /// The toolbar shows for a moment on opening, so it's clear the lyrics
  /// can be moved and locked.
  bool _intro = true;
  Timer? _introTimer;

  @override
  void initState() {
    super.initState();
    _introTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _intro = false);
    });
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = ref.watch(overlayProvider) == OverlayMode.unlocked;
    final st = ref.watch(
      settingsProvider.select(
        (s) => (
          s.overlayTextScale,
          s.overlayTextColor,
          s.overlayPlateColor,
          s.overlayPlateOpacity,
          s.unlockOnHover,
        ),
      ),
    );
    final text = Color(st.$2);
    final opacity = st.$4;
    final colors = OverlayStyle.palette(
      text: text,
      plate: Color(st.$3),
      opacity: opacity,
    );
    final outline = OverlayStyle.outline(text, opacity);
    final window = ref.read(windowServiceProvider);
    final showBar = unlocked && (_hover || _intro);

    return Theme(
      data: AppTheme.of(colors),
      child: WordOutline(
        shadows: outline,
        child: DefaultTextStyle.merge(
          style: TextStyle(shadows: outline),
          child: MouseRegion(
            cursor: unlocked ? SystemMouseCursors.move : MouseCursor.defer,
            onEnter: (_) => setState(() => _hover = true),
            onExit: (_) => setState(() => _hover = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: unlocked ? (_) => window.startDragging() : null,
              child: LayoutBuilder(
                builder: (context, box) => Padding(
                  padding: const EdgeInsets.all(6),
                  child: AnimatedContainer(
                    duration: AppMotion.medium,
                    decoration: BoxDecoration(
                      color: colors.panel,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(
                        color: unlocked && _hover
                            ? TilawaColors.night.accent.withValues(alpha: 0.8)
                            : opacity > 0.05
                            ? colors.stroke
                            : Colors.transparent,
                        width: unlocked && _hover ? 1.5 : 1,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: VerseStage(
                            showTranslation: false,
                            // Grows with the overlay's height, then the
                            // user's text size.
                            fontSize:
                                (box.maxHeight * 0.2).clamp(18.0, 46.0) * st.$1,
                          ),
                        ),
                        Positioned(
                          top: AppSpace.xs,
                          right: AppSpace.xs,
                          // Locked, the same toolbar, its lock closed, shows
                          // when the cursor rests on it.
                          child: unlocked
                              ? _Reveal(show: showBar, child: const _Toolbar())
                              : st.$5
                              ? const UnlockCorner(
                                  child: _Toolbar(locked: true),
                                )
                              : const SizedBox.shrink(),
                        ),
                        Positioned(
                          right: 2,
                          bottom: 2,
                          child: _Reveal(
                            show: showBar,
                            child: window.canResizeFromCorner
                                ? const _ResizeGrip()
                                : const SizedBox.shrink(),
                          ),
                        ),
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
      child: child,
    ),
  );
}

/// Next screen · lock · close, on its own dark pill so it reads over any
/// text colour and plate. [locked]: the way back from the locked lyrics
/// (see UnlockCorner), its lock closed.
class _Toolbar extends ConsumerWidget {
  const _Toolbar({this.locked = false});

  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overlay = ref.read(overlayProvider.notifier);
    final l = context.l10n;
    return Theme(
      data: AppTheme.of(TilawaColors.night),
      child: Builder(
        builder: (context) => DefaultTextStyle.merge(
          style: const TextStyle(shadows: []),
          child: Container(
            padding: const EdgeInsetsDirectional.only(start: 10, end: 2),
            decoration: BoxDecoration(
              color: context.colors.tooltip,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: context.colors.stroke),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  locked ? l.overlayLocked : l.overlayDragToMove,
                  style: AppTypography.ui(
                    11,
                    color: context.colors.textTertiary,
                  ),
                ),
                const SizedBox(width: 4),
                const _NextScreenButton(),
                GlassIconButton(
                  icon: locked ? Icons.lock_rounded : Icons.lock_open_rounded,
                  size: 28,
                  iconSize: 15,
                  active: locked,
                  tooltip: locked
                      ? l.unlockView
                      : !ref.read(windowServiceProvider).canClickThrough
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
                  onTap: overlay.toggleLock,
                ),
                GlassIconButton(
                  icon: Icons.close_rounded,
                  size: 28,
                  iconSize: 15,
                  tooltip: l.overlayClose,
                  onTap: overlay.close,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResizeGrip extends ConsumerWidget {
  const _ResizeGrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MouseRegion(
    cursor: SystemMouseCursors.resizeDownRight,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) => ref.read(windowServiceProvider).startResizing(),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(
          Icons.south_east_rounded,
          size: 16,
          color: TilawaColors.night.accent,
          shadows: const [Shadow(blurRadius: 4)],
        ),
      ),
    ),
  );
}

/// Sends the lyrics to the next monitor; hidden with a single screen.
class _NextScreenButton extends ConsumerStatefulWidget {
  const _NextScreenButton();

  @override
  ConsumerState<_NextScreenButton> createState() => _NextScreenButtonState();
}

class _NextScreenButtonState extends ConsumerState<_NextScreenButton> {
  late final Future<int> _count = ref
      .read(windowServiceProvider)
      .screens()
      .then((s) => s.length);

  Future<void> _next() async {
    final id = await ref.read(windowServiceProvider).nextScreenId();
    if (id != null && mounted) ref.read(overlayProvider.notifier).showOn(id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<int>(
    future: _count,
    builder: (_, snap) => (snap.data ?? 1) < 2
        ? const SizedBox.shrink()
        : GlassIconButton(
            icon: Icons.screen_share_rounded,
            size: 28,
            iconSize: 15,
            tooltip: context.l10n.overlayNextScreen,
            onTap: _next,
          ),
  );
}
