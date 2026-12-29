import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/settings/widgets/font_picker.dart';
import 'package:tilawa/presentation/settings/widgets/theme_picker.dart';
import 'package:tilawa/presentation/settings/widgets/translation_picker.dart';
import 'package:tilawa/domain/entities/shortcut.dart';
import 'package:tilawa/presentation/settings/widgets/overlay_settings.dart';
import 'package:tilawa/presentation/settings/widgets/shortcut_labels.dart';
import 'package:tilawa/presentation/settings/widgets/shortcut_field.dart';
import 'package:tilawa/presentation/widgets/common/frosted_panel.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';
import 'package:tilawa/presentation/updates/widgets/update_status_row.dart';

class SettingsPanel extends ConsumerWidget {
  const SettingsPanel({super.key, required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final settings = ref.read(settingsProvider.notifier);
    final player = ref.read(playerProvider.notifier);
    final l = context.l10n;

    return FrostedPanel(
      title: l.settingsTitle,
      onClose: onClose,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.lg,
          AppSpace.xs,
          AppSpace.lg,
          AppSpace.xl,
        ),
        children: [
          _Section(
            l.settingsSectionShortcuts,
            trailing: _TextButton(
              l.settingsReset,
              onTap: settings.resetShortcuts,
            ),
          ),
          Text(
            l.settingsShortcutsHint,
            style: AppTypography.ui(11.5, color: context.colors.textTertiary),
          ),
          const SizedBox(height: AppSpace.sm),
          for (final a in PlayerAction.values)
            _Row(
              label: actionLabel(l, a),
              oneControl: true,
              child: ShortcutField(action: a),
            ),

          _Section(l.settingsSectionPlayback),
          _Row(
            label: l.settingsSpeed,
            child: _Fit(
              maxWidth: 240,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final r in playbackRates)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: Pressable(
                        selected: s.rate == r,
                        radius: AppRadius.pill,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        onTap: () => player.setRate(r),
                        child: Text(
                          rateLabel(r),
                          style: AppTypography.ui(
                            11.5,
                            weight: FontWeight.w700,
                            color: s.rate == r
                                ? context.colors.textPrimary
                                : context.colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          _SliderRow(
            label: l.settingsVolume,
            value: s.volume,
            min: 0,
            max: 100,
            display: '${s.volume.round()}',
            onChanged: player.setVolume,
          ),
          _SwitchRow(
            label: l.settingsAutoAdvance,
            value: s.autoAdvance,
            onChanged: (v) =>
                settings.update((x) => x.copyWith(autoAdvance: v)),
          ),

          _Section(l.settingsSectionTheme),
          const ThemePicker(),
          _Section(l.settingsSectionFont),
          const FontPicker(),
          _Section(l.settingsSectionDisplay),
          _Row(
            label: l.settingsLanguage,
            // Shrinks rather than overflows in the narrowest window.
            child: _Fit(
              maxWidth: 240,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (code, name) in [
                    ('', l.languageSystem),
                    ...interfaceLanguages,
                  ])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: Pressable(
                        selected: s.language == code,
                        radius: AppRadius.sm,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        onTap: () =>
                            settings.update((x) => x.copyWith(language: code)),
                        child: Text(
                          name,
                          style: AppTypography.ui(
                            11.5,
                            weight: FontWeight.w600,
                            color: s.language == code
                                ? context.colors.accent
                                : context.colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          _SliderRow(
            label: l.settingsTextSize,
            value: s.fontScale,
            min: 0.75,
            max: 1.5,
            display: '${(s.fontScale * 100).round()}%',
            onChanged: (v) => settings.update((x) => x.copyWith(fontScale: v)),
          ),
          _Row(label: l.settingsTranslation, child: const TranslationPicker()),
          _SwitchRow(
            label: l.settingsShowMeanings,
            value: s.showMeaning,
            onChanged: (v) =>
                settings.update((x) => x.copyWith(showMeaning: v)),
          ),
          _SwitchRow(
            label: l.settingsKeepOnTop,
            value: s.alwaysOnTop,
            onChanged: (_) => settings.toggleAlwaysOnTop(),
          ),
          _SwitchRow(
            label: l.settingsStartWithWindows,
            value: s.launchAtStartup,
            onChanged: (v) =>
                settings.update((x) => x.copyWith(launchAtStartup: v)),
          ),
          _SwitchRow(
            label: l.settingsKeepScreenOn,
            value: s.keepScreenOn,
            onChanged: (v) =>
                settings.update((x) => x.copyWith(keepScreenOn: v)),
          ),

          _Section(
            l.settingsSectionOverlay,
            trailing: _TextButton(
              l.settingsShow,
              onTap: ref.read(overlayProvider.notifier).toggle,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: Text(
              l.settingsOverlayHint(
                _keyHint(
                  s.shortcuts,
                  PlayerAction.toggleOverlay,
                  l.settingsOverlayToggleKey,
                ),
                _keyHint(
                  s.shortcuts,
                  PlayerAction.toggleOverlayLock,
                  l.settingsOverlayLockKey,
                ),
              ),
              style: AppTypography.ui(11, color: context.colors.textTertiary),
            ),
          ),
          OverlayPreview(
            face: QuranFace.byId(s.quranFont),
            text: Color(s.overlayTextColor),
            plate: Color(s.overlayPlateColor),
            opacity: s.overlayPlateOpacity,
            textScale: s.overlayTextScale,
          ),
          const SizedBox(height: AppSpace.xs),
          _SliderRow(
            label: l.settingsTextSize,
            value: s.overlayTextScale,
            min: 0.6,
            max: 2.0,
            display: '${(s.overlayTextScale * 100).round()}%',
            onChanged: (v) =>
                settings.update((x) => x.copyWith(overlayTextScale: v)),
          ),
          SwatchPicker(
            label: l.settingsTextColour,
            options: OverlayStyle.textColors,
            value: s.overlayTextColor,
            onChanged: (v) =>
                settings.update((x) => x.copyWith(overlayTextColor: v)),
          ),
          SwatchPicker(
            label: l.settingsBackground,
            options: OverlayStyle.plateColors,
            value: s.overlayPlateColor,
            onChanged: (v) =>
                settings.update((x) => x.copyWith(overlayPlateColor: v)),
          ),
          _SliderRow(
            label: l.settingsBackgroundOpacity,
            value: s.overlayPlateOpacity,
            min: 0,
            max: 1,
            display: '${(s.overlayPlateOpacity * 100).round()}%',
            onChanged: (v) =>
                settings.update((x) => x.copyWith(overlayPlateOpacity: v)),
          ),
          // How the lyrics open: Settings shares the lyrics' window, so it
          // can't be open while they are (the shortcut and tray unlock).
          _SwitchRow(
            label: ref.read(windowServiceProvider).canClickThrough
                ? l.settingsOverlayLocked
                : l.overlayLockInPlace,
            value: s.overlayLocked,
            onChanged: (v) =>
                settings.update((x) => x.copyWith(overlayLocked: v)),
          ),
          _SwitchRow(
            label: l.settingsUnlockOnHover,
            value: s.unlockOnHover,
            onChanged: (v) =>
                settings.update((x) => x.copyWith(unlockOnHover: v)),
          ),

          _Section(l.settingsSectionUpdates),
          _SwitchRow(
            label: l.settingsAutoCheckUpdates,
            value: s.autoCheckUpdates,
            onChanged: (v) =>
                settings.update((x) => x.copyWith(autoCheckUpdates: v)),
          ),
          const UpdateStatusRow(),
          const SizedBox(height: AppSpace.xl),
          Center(
            child: Text(
              l.settingsCredit,
              textAlign: TextAlign.center,
              style: AppTypography.ui(10.5, color: context.colors.textTertiary),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, {this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.lg, bottom: AppSpace.xs),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title.toUpperCase(),
            style: AppTypography.overline(context.colors.textTertiary),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// The hint for the chord bound to [a] (built by [hint]), or nothing when
/// it's unbound.
String _keyHint(
  Map<PlayerAction, Shortcut> shortcuts,
  PlayerAction a,
  String Function(String chord) hint,
) => switch (boundChord(shortcuts, a)) {
  final c? => hint(c),
  null => '',
};

class _Fit extends StatelessWidget {
  const _Fit({required this.maxWidth, required this.child});
  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: FittedBox(fit: BoxFit.scaleDown, child: child),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.child,
    this.oneControl = false,
  });
  final String label;
  final Widget child;

  /// [child] is a single control: screen readers call it by [label].
  final bool oneControl;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 38),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.ui(13, color: context.colors.textPrimary),
            ),
          ),
          child,
        ],
      ),
    );
    return oneControl ? MergeSemantics(child: row) : row;
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => _Row(
    label: label,
    oneControl: true,
    child: Transform.scale(
      scale: 0.72,
      child: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: context.colors.background,
        activeTrackColor: context.colors.accent,
        inactiveThumbColor: context.colors.textSecondary,
        inactiveTrackColor: context.colors.glass,
        trackOutlineColor: WidgetStateProperty.all(context.colors.stroke),
      ),
    ),
  );
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.display,
    required this.onChanged,
  });

  final String label;
  final double value, min, max;
  final String display;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => _Row(
    label: label,
    oneControl: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 150,
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            semanticFormatterCallback: (_) => display,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: MediaQuery.textScalerOf(context).scale(38),
          child: ExcludeSemantics(
            child: Text(
              display,
              textAlign: TextAlign.end,
              style: AppTypography.ui(
                11.5,
                weight: FontWeight.w600,
                color: context.colors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _TextButton extends StatelessWidget {
  const _TextButton(this.label, {required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    radius: AppRadius.sm,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    child: Text(
      label,
      style: AppTypography.ui(
        11.5,
        weight: FontWeight.w700,
        color: context.colors.accent,
      ),
    ),
  );
}
