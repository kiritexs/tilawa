import 'dart:io';

import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';

/// A chord as the platform sees it: HID key code plus modifier names.
/// Kept free of domain types so core stays below the domain.
typedef KeyChord = ({int keyId, Set<String> modifiers});

/// System-wide hotkeys, or in-window ones where the system won't grant
/// them. Registration is all-or-nothing: [apply] replaces every chord, so
/// there is one place that knows what is registered.
class HotkeyService {
  Map<Object, KeyChord> _chords = const {};
  void Function(Object id)? _onPressed;
  bool _suspended = false;

  static const _mods = {
    'control': HotKeyModifier.control,
    'alt': HotKeyModifier.alt,
    'shift': HotKeyModifier.shift,
    'meta': HotKeyModifier.meta,
  };

  Future<void> apply(
    Map<Object, KeyChord> chords,
    void Function(Object id) onPressed,
  ) async {
    _chords = chords;
    _onPressed = onPressed;
    if (!_suspended) await _register();
  }

  /// Lets the shortcut editor hear chords that are currently bound.
  Future<void> suspend() async {
    _suspended = true;
    await hotKeyManager.unregisterAll();
  }

  Future<void> resume() async {
    _suspended = false;
    await _register();
  }

  Future<void> dispose() => hotKeyManager.unregisterAll();

  /// A native Wayland window can't grab keys system-wide (keybinder is
  /// X11 only). Under XWayland (GDK_BACKEND=x11…, set by the Linux runner
  /// when an X display exists) it can.
  static bool get _systemKeysUnavailable =>
      Platform.isLinux &&
      !(Platform.environment['GDK_BACKEND'] ?? '').startsWith('x11') &&
      (Platform.environment['WAYLAND_DISPLAY'] ?? '').isNotEmpty;

  /// Keys hotkey_manager can't grab on Linux: it looks the key up in
  /// Flutter's GTK table, whose first match for Space is keypad Space and
  /// for Tab is Shift+Tab's keysym, so the grab waits for a key no layout
  /// sends (and reports success). These stay in-window there.
  static final _noLinuxGrab = {
    PhysicalKeyboardKey.space.usbHidUsage,
    PhysicalKeyboardKey.tab.usbHidUsage,
  };

  /// Each chord once: system-wide where possible, else only while Tilawa
  /// has focus (also when another app already owns the chord).
  Future<void> _register() async {
    await hotKeyManager.unregisterAll();
    final systemOk = !_systemKeysUnavailable;
    for (final e in _chords.entries) {
      HotKey scoped(HotKeyScope scope) => HotKey(
        key: PhysicalKeyboardKey(e.value.keyId),
        modifiers: [for (final m in e.value.modifiers) ?_mods[m]],
        scope: scope,
      );
      void handler(HotKey _) => _onPressed?.call(e.key);
      final grabbable =
          !(Platform.isLinux && _noLinuxGrab.contains(e.value.keyId));
      if (systemOk && grabbable) {
        try {
          await hotKeyManager.register(
            scoped(HotKeyScope.system),
            keyDownHandler: handler,
          );
          continue;
        } catch (_) {
          // Another app owns the chord: fall back to in-window.
        }
      }
      try {
        await hotKeyManager.register(
          scoped(HotKeyScope.inapp),
          keyDownHandler: handler,
        );
      } catch (_) {}
    }
  }
}
