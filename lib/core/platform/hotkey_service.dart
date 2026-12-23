import 'dart:io';

import 'package:flutter/foundation.dart';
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
  int _suspensions = 0;
  Future<void> _work = Future.value();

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
    await _refresh();
  }

  /// Lets the shortcut editor hear chords that are currently bound, until
  /// as many [resume]s: going straight from one shortcut to the next starts
  /// the second before the first is over.
  Future<void> suspend() {
    _suspensions++;
    return _refresh();
  }

  Future<void> resume() {
    if (_suspensions > 0) _suspensions--;
    return _refresh();
  }

  /// One change at a time, each ending in what is wanted by then.
  Future<void> _refresh() => _work = _work.then((_) async {
    try {
      await (_suspensions > 0 ? hotKeyManager.unregisterAll() : _register());
    } on Object catch (e) {
      if (kDebugMode) debugPrint('[hotkeys] $e');
    }
  });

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
  /// has focus. A chord another app has already taken goes to that app
  /// everywhere, and hotkey_manager doesn't report it.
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
          // Refused by the system: in-window, then.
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
