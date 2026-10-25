import 'dart:io';

import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';

/// A chord as the platform sees it: HID key code plus modifier names.
/// Kept free of domain types so core stays below the domain.
typedef KeyChord = ({int keyId, Set<String> modifiers});

/// System-wide and in-app hotkeys. Registration is all-or-nothing: [apply]
/// replaces every chord, so there is one place that knows what is registered.
class HotkeyService {
  Map<Object, KeyChord> _chords = const {};
  void Function(Object id)? _onPressed;
  bool _suspended = false;
  DateTime _lastTrigger = DateTime.fromMillisecondsSinceEpoch(0);
  Object? _lastTriggerId;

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

  void _dispatch(Object id) {
    final now = DateTime.now();
    if (_lastTriggerId == id &&
        now.difference(_lastTrigger).inMilliseconds < 150) {
      return;
    }
    _lastTriggerId = id;
    _lastTrigger = now;
    _onPressed?.call(id);
  }

  Future<void> _register() async {
    await hotKeyManager.unregisterAll();
    final isWayland = Platform.isLinux &&
        Platform.environment['GDK_BACKEND'] != 'x11' &&
        (Platform.environment['WAYLAND_DISPLAY'] != null ||
            Platform.environment['XDG_SESSION_TYPE'] == 'wayland');

    for (final e in _chords.entries) {
      final key = PhysicalKeyboardKey(e.value.keyId);
      final modifiers = [for (final m in e.value.modifiers) ?_mods[m]];

      // In-app hotkeys: always registered so shortcuts work whenever Tilawa
      // has focus (critical on Linux/Wayland where system key grabs are restricted).
      try {
        await hotKeyManager.register(
          HotKey(
            key: key,
            modifiers: modifiers,
            scope: HotKeyScope.inapp,
          ),
          keyDownHandler: (_) => _dispatch(e.key),
        );
      } catch (_) {}

      // System-wide global hotkeys: libkeybinder-3.0 fails with warnings on
      // Wayland compositors by design. We skip it on Wayland (global media
      // control on Linux is handled via MPRIS D-Bus instead).
      if (!isWayland) {
        try {
          await hotKeyManager.register(
            HotKey(
              key: key,
              modifiers: modifiers,
              scope: HotKeyScope.system,
            ),
            keyDownHandler: (_) => _dispatch(e.key),
          );
        } catch (_) {
          // Another app owns the chord or platform does not support global grab.
        }
      }
    }
  }
}
