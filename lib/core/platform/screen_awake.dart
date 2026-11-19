import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:win32/win32.dart';

/// Keeps the screen from sleeping while asked to, through each system's
/// own switch: `SetThreadExecutionState` on Windows, a power assertion
/// (IOKit) on macOS through the window channel, the desktop's
/// `org.freedesktop.ScreenSaver` inhibitor on Linux.
///
/// Not the wakelock_plus package: every version of it clashes with a
/// dependency Tilawa already has (win32 6 against launch_at_startup's
/// win32 5 from 1.6.1 on, dbus 0.7 against the MPRIS backend's 0.8
/// before 1.8).
class ScreenAwake {
  ScreenAwake({@visibleForTesting Future<void> Function(bool on)? backend})
    : _backend = backend ?? _forPlatform();

  final Future<void> Function(bool on) _backend;
  bool _on = false;

  /// The last request to the system. Each waits for the one before: on
  /// Linux, letting go needs the cookie that keeping on returns.
  Future<void> _last = Future.value();

  /// Whether the screen is being kept on.
  bool get isOn => _on;

  /// Tilawa's rule: while reciting with the window showing (the floating
  /// lyrics count; the tray doesn't), unless turned off in Settings.
  static bool wanted({
    required bool enabled,
    required bool playing,
    required bool visible,
  }) => enabled && playing && visible;

  /// Keeps the screen on, or lets it sleep again. Repeating the current
  /// state does nothing; a system that refuses leaves the screen as is.
  Future<void> set(bool on) {
    if (on == _on) return _last;
    _on = on;
    return _last = _last.then((_) async {
      try {
        await _backend(on);
      } on Object catch (e) {
        if (kDebugMode) debugPrint('[awake] $e');
      }
    });
  }

  static Future<void> Function(bool) _forPlatform() {
    if (Platform.isWindows) return _windows;
    if (Platform.isMacOS) return _macOS;
    if (Platform.isLinux) return _LinuxInhibitor().set;
    return (_) async {};
  }

  /// The flags hold for the calling thread until changed: Dart's main
  /// isolate, which runs on the window's thread for the app's lifetime.
  static Future<void> _windows(bool on) async {
    SetThreadExecutionState(
      on ? ES_CONTINUOUS | ES_DISPLAY_REQUIRED : ES_CONTINUOUS,
    );
  }

  static const _mac = MethodChannel('tilawa/window');

  static Future<void> _macOS(bool on) => _mac.invokeMethod('keepAwake', on);
}

/// `org.freedesktop.ScreenSaver`: Inhibit returns a cookie, UnInhibit
/// takes it back.
class _LinuxInhibitor {
  DBusClient? _client;
  int? _cookie;

  static final _path = DBusObjectPath('/org/freedesktop/ScreenSaver');
  static const _name = 'org.freedesktop.ScreenSaver';

  Future<void> set(bool on) async {
    final client = _client ??= DBusClient.session();
    if (on) {
      final reply = await client.callMethod(
        destination: _name,
        path: _path,
        interface: _name,
        name: 'Inhibit',
        values: const [DBusString('Tilawa'), DBusString('Reciting')],
        replySignature: DBusSignature('u'),
      );
      _cookie = reply.returnValues.first.asUint32();
    } else {
      final cookie = _cookie;
      _cookie = null;
      if (cookie == null) return;
      await client.callMethod(
        destination: _name,
        path: _path,
        interface: _name,
        name: 'UnInhibit',
        values: [DBusUint32(cookie)],
        replySignature: DBusSignature(''),
      );
    }
  }
}
