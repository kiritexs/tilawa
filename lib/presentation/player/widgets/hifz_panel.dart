import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/rules/hifz.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/widgets/common/frosted_panel.dart';
import 'package:tilawa/presentation/widgets/common/glass_icon_button.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';

/// Set up a memorisation practice in the current surah: which verses, how
/// many times each, how many passes, and whether to pause for reciting
/// back. Starting it closes the panel; the stage then shows progress.
class HifzPanel extends ConsumerStatefulWidget {
  const HifzPanel({super.key, required this.onClose});
  final VoidCallback onClose;

  @override
  ConsumerState<HifzPanel> createState() => _HifzPanelState();
}

class _HifzPanelState extends ConsumerState<HifzPanel> {
  late int _from, _to, _each, _passes;
  late HifzGap _gap;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    final plan = ref.read(playerProvider).hifz;
    _startHere();
    _each = plan?.verseRepeats ?? s.hifzVerseRepeats;
    _passes = plan?.rangeRepeats ?? s.hifzRangeRepeats;
    _gap = plan?.gap ?? s.hifzGap;
  }

  /// The range in practice, or five verses from the current one.
  void _startHere() {
    final p = ref.read(playerProvider);
    final count = p.surahInfo?.versesCount ?? p.verses?.length;
    final from = p.hifz?.fromVerse ?? p.verseNumber;
    _from = count == null ? from : from.clamp(1, count);
    _to =
        p.hifz?.toVerse ??
        (count == null ? _from + 4 : (_from + 4).clamp(1, count));
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(
      playerProvider.select(
        (s) => (s.surahInfo, s.surah, s.hifz != null, s.verses?.length),
      ),
    );
    // Another surah (it can move on by itself), or its verses are known
    // now: the range chosen before means nothing here.
    ref.listen(
      playerProvider.select((s) => (s.surah, s.surahInfo != null)),
      (_, _) => setState(_startHere),
    );
    final player = ref.read(playerProvider.notifier);
    final count = p.$1?.versesCount ?? p.$4 ?? 1;
    final can = ref.watch(playerProvider.select((s) => s.canPractise));
    final colors = context.colors;
    final l = context.l10n;

    return FrostedPanel(
      title: l.hifzTitle,
      onClose: widget.onClose,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.lg,
          AppSpace.xs,
          AppSpace.lg,
          AppSpace.lg,
        ),
        children: [
          Text(
            can
                ? l.hifzIntro(
                    p.$1 == null ? '${p.$2}' : surahName(l, p.$1!),
                    count,
                  )
                : l.hifzNoTimings,
            style: AppTypography.ui(12, color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpace.md),
          _Stepper(
            label: l.hifzFromVerse,
            value: _from,
            min: 1,
            max: count,
            onChanged: (v) => setState(() {
              _from = v;
              if (_to < v) _to = v;
            }),
          ),
          _Stepper(
            label: l.hifzToVerse,
            value: _to,
            min: 1,
            max: count,
            onChanged: (v) => setState(() {
              _to = v;
              if (_from > v) _from = v;
            }),
          ),
          _Stepper(
            label: l.hifzHearEach,
            value: _each,
            min: 1,
            max: 20,
            show: (v) => '$v×',
            onChanged: (v) => setState(() => _each = v),
          ),
          _Stepper(
            label: l.hifzGoThrough,
            value: _passes,
            min: 0,
            max: 20,
            show: (v) => v == 0 ? '∞' : '$v×',
            onChanged: (v) => setState(() => _passes = v),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            l.hifzAfterEach,
            style: AppTypography.ui(13, color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpace.xs),
          Row(
            children: [
              for (final (g, label) in [
                (HifzGap.none, l.hifzGapNone),
                (HifzGap.short, l.hifzGapShort),
                (HifzGap.recite, l.hifzGapRecite),
              ]) ...[
                Expanded(
                  child: Pressable(
                    selected: _gap == g,
                    radius: AppRadius.sm,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    onTap: () => setState(() => _gap = g),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTypography.ui(
                        11.5,
                        weight: FontWeight.w600,
                        color: _gap == g ? colors.accent : colors.textSecondary,
                      ),
                    ),
                  ),
                ),
                if (g != HifzGap.recite) const SizedBox(width: 4),
              ],
            ],
          ),
          if (_gap == HifzGap.recite)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.xs),
              child: Text(
                l.hifzReciteNote,
                style: AppTypography.ui(11, color: colors.textTertiary),
              ),
            ),
          const SizedBox(height: AppSpace.lg),
          Row(
            children: [
              if (p.$3)
                Expanded(
                  child: _Action(
                    label: l.hifzStop,
                    onTap: () {
                      player.stopHifz();
                      widget.onClose();
                    },
                  ),
                ),
              if (p.$3) const SizedBox(width: AppSpace.sm),
              Expanded(
                child: _Action(
                  label: p.$3 ? l.hifzRestart : l.hifzStart,
                  primary: true,
                  onTap: !can
                      ? null
                      : () {
                          player.startHifz(
                            HifzPlan(
                              surah: p.$2,
                              fromVerse: _from,
                              toVerse: _to,
                              verseRepeats: _each,
                              rangeRepeats: _passes,
                              gap: _gap,
                            ),
                          );
                          widget.onClose();
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.show,
  });

  final String label;
  final int value, min, max;
  final ValueChanged<int> onChanged;
  final String Function(int)? show;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.ui(13, color: colors.textPrimary),
            ),
          ),
          GlassIconButton(
            icon: Icons.remove_rounded,
            size: 28,
            iconSize: 16,
            tooltip: context.l10n.hifzLess,
            onTap: value > min ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(44),
            child: Text(
              show?.call(value) ?? '$value',
              textAlign: TextAlign.center,
              style: AppTypography.ui(
                14,
                weight: FontWeight.w700,
                color: colors.textPrimary,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          GlassIconButton(
            icon: Icons.add_rounded,
            size: 28,
            iconSize: 16,
            tooltip: context.l10n.hifzMore,
            onTap: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onTap != null;
    return Pressable(
      onTap: onTap,
      selected: primary && enabled,
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTypography.ui(
          13,
          weight: FontWeight.w700,
          color: !enabled
              ? colors.textTertiary
              : primary
              ? colors.accent
              : colors.textSecondary,
        ),
      ),
    );
  }
}

/// While practising: where you are, shown above the verse, with a stop.
class HifzStatusBar extends ConsumerWidget {
  const HifzStatusBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(
      playerProvider.select((s) => (s.hifz, s.hifzAt, s.hifzWaiting)),
    );
    final plan = h.$1, at = h.$2;
    final colors = context.colors;
    final l = context.l10n;
    return AnimatedSize(
      duration: AppMotion.medium,
      curve: AppMotion.emphasized,
      child: plan == null || at == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: AppSpace.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: h.$3
                            ? colors.accent.withValues(alpha: 0.16)
                            : colors.glass,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: h.$3
                              ? colors.accent.withValues(alpha: 0.5)
                              : colors.stroke,
                        ),
                      ),
                      child: Text(
                        h.$3
                            ? l.hifzYourTurn(at.verse)
                            : [
                                l.hifzRange(plan.fromVerse, plan.toVerse),
                                if (plan.verseRepeats > 1)
                                  l.hifzHearing(at.hearing, plan.verseRepeats),
                                if (plan.rangeRepeats != 1)
                                  plan.rangeRepeats == 0
                                      ? l.hifzPass(at.pass)
                                      : l.hifzPassOf(
                                          at.pass,
                                          plan.rangeRepeats,
                                        ),
                              ].join(' · '),
                        style: AppTypography.ui(
                          11,
                          weight: FontWeight.w600,
                          color: h.$3 ? colors.accent : colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  GlassIconButton(
                    icon: Icons.close_rounded,
                    size: 24,
                    iconSize: 14,
                    tooltip: l.hifzStopTooltip,
                    onTap: ref.read(playerProvider.notifier).stopHifz,
                  ),
                ],
              ),
            ),
    );
  }
}
