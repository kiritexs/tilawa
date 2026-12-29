import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/rules/sleep_timer.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/player/providers/sleep_controller.dart';
import 'package:tilawa/presentation/widgets/common/keyboard_home.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';

/// The sleep timer: a moon that shows the minutes left (or "surah") while
/// a timer runs, and opens a small panel of choices right above itself.
class SleepButton extends ConsumerStatefulWidget {
  const SleepButton({super.key});

  static const minutes = [15, 30, 45, 60, 90];

  @override
  ConsumerState<SleepButton> createState() => _SleepButtonState();
}

class _SleepButtonState extends ConsumerState<SleepButton> {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  final _group = Object();

  void _close() {
    if (_portal.isShowing) setState(_portal.hide);
  }

  @override
  Widget build(BuildContext context) {
    // A panel opened by its key comes up under these choices.
    ref.listen(panelProvider, (_, _) => _close());
    final timer = ref.watch(sleepProvider);
    final colors = context.colors;
    final active = timer != null;
    // The moon sits at the footer's end: the panel grows from that corner.
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final corner = rtl ? Alignment.topLeft : Alignment.topRight;

    return TapRegion(
      groupId: _group,
      onTapOutside: (_) => _close(),
      child: CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: (_) => CompositedTransformFollower(
            link: _link,
            targetAnchor: corner,
            followerAnchor: rtl ? Alignment.bottomLeft : Alignment.bottomRight,
            offset: const Offset(0, -6),
            child: Align(
              alignment: rtl ? Alignment.bottomLeft : Alignment.bottomRight,
              child: TapRegion(
                groupId: _group,
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.escape): _close,
                  },
                  child: FocusOnOpen(child: _SleepPanel(onDone: _close)),
                ),
              ),
            ),
          ),
          child: Tooltip(
            message: context.l10n.sleepTooltip,
            excludeFromSemantics: true,
            child: Pressable(
              label: context.l10n.sleepTooltip,
              onTap: () => setState(_portal.toggle),
              selected: _portal.isShowing,
              radius: AppRadius.pill,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    active ? Icons.bedtime_rounded : Icons.bedtime_outlined,
                    size: 18,
                    color: active ? colors.accent : colors.textSecondary,
                  ),
                  if (active) ...[
                    const SizedBox(width: 4),
                    _Left(timer: timer),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The choices: end of this surah, a few durations, and "turn off" while
/// a timer runs. Picking one closes the panel.
class _SleepPanel extends ConsumerWidget {
  const _SleepPanel({required this.onDone});
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(sleepProvider);
    final sleep = ref.read(sleepProvider.notifier);
    final colors = context.colors;
    final l = context.l10n;

    void pick(VoidCallback action) {
      action();
      onDone();
    }

    Widget chip(
      String label,
      bool selected,
      VoidCallback onTap, {
      double side = 10,
    }) => Pressable(
      onTap: () => pick(onTap),
      selected: selected,
      radius: AppRadius.sm,
      padding: EdgeInsets.symmetric(horizontal: side, vertical: 8),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTypography.ui(
          12,
          weight: FontWeight.w600,
          color: selected ? colors.accent : colors.textPrimary,
        ),
      ),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.fast,
      curve: AppMotion.emphasized,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 6 * (1 - v)),
          child: child,
        ),
      ),
      child: Material(
        color: colors.tooltip,
        elevation: 8,
        shadowColor: Colors.black54,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: colors.stroke),
        ),
        child: SizedBox(
          width: 236,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 2, 4, AppSpace.sm),
                  child: Row(
                    children: [
                      Icon(
                        Icons.bedtime_rounded,
                        size: 15,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l.sleepTooltip,
                          style: AppTypography.ui(
                            12.5,
                            weight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      if (timer != null) _Left(timer: timer),
                    ],
                  ),
                ),
                chip(
                  l.sleepEndOfSurah,
                  timer is SleepAfterSurah,
                  sleep.afterSurah,
                ),
                const SizedBox(height: 4),
                // Three in a row; fewer, and none cut off, in larger text.
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final m in SleepButton.minutes)
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 70),
                        child: chip(
                          l.sleepChipMinutes(m),
                          false,
                          () => sleep.inMinutes(m),
                          side: 4, // three Arabic ones fit
                        ),
                      ),
                  ],
                ),
                if (timer != null) ...[
                  const SizedBox(height: 4),
                  Pressable(
                    onTap: () => pick(sleep.cancel),
                    radius: AppRadius.sm,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      l.sleepTurnOff,
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(
                        12,
                        weight: FontWeight.w600,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "23m", refreshed while it's on screen.
class _Left extends StatelessWidget {
  const _Left({required this.timer});
  final SleepTimer timer;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.ui(
      11.5,
      weight: FontWeight.w700,
      color: context.colors.accent,
    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final t = timer;
    final l = context.l10n;
    if (t is! SleepAt) return Text(l.sleepLeftSurah, style: style);
    return StreamBuilder<void>(
      stream: Stream.periodic(const Duration(seconds: 15)),
      builder: (_, _) {
        final left = t.left(DateTime.now());
        final m = (left.inSeconds / 60).ceil();
        return Text(
          m <= 1 ? l.sleepLeftUnderMinute : l.sleepLeftMinutes(m),
          style: style,
        );
      },
    );
  }
}
