import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/platform/hotkey_service.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/domain/entities/shortcut.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/settings/widgets/shortcut_labels.dart';
import 'package:tilawa/presentation/widgets/common/keycap.dart';

/// Click, press a chord, done. Esc cancels, Backspace clears. While
/// recording, the global hotkeys are paused so the chord being replaced
/// doesn't fire.
class ShortcutField extends ConsumerStatefulWidget {
  const ShortcutField({super.key, required this.action});
  final PlayerAction action;

  @override
  ConsumerState<ShortcutField> createState() => _ShortcutFieldState();
}

class _ShortcutFieldState extends ConsumerState<ShortcutField> {
  final _focus = FocusNode();

  /// Held, not read when needed: `ref` no longer works in [dispose], and
  /// without its [HotkeyService.resume] every global hotkey stayed off.
  late final HotkeyService _hotkeys;
  bool _recording = false;
  Set<ShortcutModifier> _held = {};

  @override
  void initState() {
    super.initState();
    _hotkeys = ref.read(hotkeyServiceProvider);
    _focus.addListener(() {
      if (!mounted) return;
      if (!_focus.hasFocus && _recording) _stop();
      setState(() {}); // the keyboard's ring
    });
  }

  @override
  void dispose() {
    if (_recording) unawaited(_hotkeys.resume());
    _focus.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _recording = true;
      _held = {};
    });
    _focus.requestFocus();
    await _hotkeys.suspend();
  }

  void _stop() {
    setState(() => _recording = false);
    unawaited(_hotkeys.resume());
  }

  Set<ShortcutModifier> _modifiersNow() {
    final k = HardwareKeyboard.instance;
    return {
      if (k.isControlPressed) ShortcutModifier.control,
      if (k.isAltPressed) ShortcutModifier.alt,
      if (k.isShiftPressed) ShortcutModifier.shift,
      if (k.isMetaPressed) ShortcutModifier.meta,
    };
  }

  static final _modifierKeys = {
    LogicalKeyboardKey.controlLeft,
    LogicalKeyboardKey.controlRight,
    LogicalKeyboardKey.altLeft,
    LogicalKeyboardKey.altRight,
    LogicalKeyboardKey.shiftLeft,
    LogicalKeyboardKey.shiftRight,
    LogicalKeyboardKey.metaLeft,
    LogicalKeyboardKey.metaRight,
  };

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (!_recording) {
      final start =
          e is KeyDownEvent &&
          (e.logicalKey == LogicalKeyboardKey.enter ||
              e.logicalKey == LogicalKeyboardKey.numpadEnter ||
              e.logicalKey == LogicalKeyboardKey.space);
      if (!start) return KeyEventResult.ignored;
      _start();
      return KeyEventResult.handled;
    }
    setState(() => _held = _modifiersNow());
    if (e is! KeyDownEvent) return KeyEventResult.handled;
    if (_modifierKeys.contains(e.logicalKey)) return KeyEventResult.handled;

    final mods = _modifiersNow();
    if (mods.isEmpty) {
      if (e.logicalKey == LogicalKeyboardKey.escape) {
        _stop();
        return KeyEventResult.handled;
      }
      if (e.logicalKey == LogicalKeyboardKey.backspace ||
          e.logicalKey == LogicalKeyboardKey.delete) {
        ref.read(settingsProvider.notifier).setShortcut(widget.action, null);
        _stop();
        return KeyEventResult.handled;
      }
    }
    final hid = e.physicalKey.usbHidUsage;
    // A bare letter would hijack typing in every other app.
    if (mods.isEmpty && !standsAlone(hid)) return KeyEventResult.handled;
    ref
        .read(settingsProvider.notifier)
        .setShortcut(widget.action, Shortcut(hid, mods));
    _stop();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(
      settingsProvider.select((s) => s.shortcuts[widget.action]),
    );
    final l = context.l10n;
    final Widget content;
    if (_recording) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final m in _held) ...[
            Keycap(modifierLabel(m)),
            const SizedBox(width: 3),
          ],
          Text(
            _held.isEmpty ? l.settingsPressKeys : l.settingsPlusKey,
            style: AppTypography.ui(
              11.5,
              weight: FontWeight.w600,
              color: context.colors.accent,
            ),
          ),
        ],
      );
    } else if (current == null) {
      content = Text(
        l.settingsNotSet,
        style: AppTypography.ui(11.5, color: context.colors.textTertiary),
      );
    } else {
      final labels = chordLabels(current);
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Keycap(labels[i]),
          ],
        ],
      );
    }

    final ring =
        _focus.hasFocus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: Semantics(
        button: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: _recording ? _stop : _start,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              constraints: const BoxConstraints(minHeight: 30),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: _recording
                    ? context.colors.accent.withValues(alpha: 0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: _recording
                      ? context.colors.accent
                      : ring
                      ? context.colors.accent.withValues(alpha: 0.6)
                      : Colors.transparent,
                ),
              ),
              child: Center(widthFactor: 1, child: content),
            ),
          ),
        ),
      ),
    );
  }
}
