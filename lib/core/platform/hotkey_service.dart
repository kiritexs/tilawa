import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';

/// A chord as the platform sees it: HID key code plus modifier names.
/// Kept free of domain types so core stays below the domain.
typedef KeyChord = ({int keyId, Set<String> modifiers});

/// System-wide hotkeys. Registration is all-or-nothing: [apply] replaces
/// every chord, so there is one place that knows what is registered.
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

  Future<void> _register() async {
    await hotKeyManager.unregisterAll();
    for (final e in _chords.entries) {
      final hk = HotKey(
        key: PhysicalKeyboardKey(e.value.keyId),
        modifiers: [for (final m in e.value.modifiers) ?_mods[m]],
        scope: HotKeyScope.system,
      );
      try {
        await hotKeyManager.register(
          hk,
          keyDownHandler: (_) => _onPressed?.call(e.key),
        );
      } catch (_) {
        // Another app owns the chord; the rest still register.
      }
    }
  }
}
