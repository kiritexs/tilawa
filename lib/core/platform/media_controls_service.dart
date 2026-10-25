import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:tilawa/core/platform/media/macos_now_playing.dart';
import 'package:tilawa/core/platform/media/mpris_backend.dart';
import 'package:tilawa/core/platform/media/smtc_backend.dart';

/// A media button pressed outside the app: a keyboard media key, the
/// system's media controls, the lock screen, a headset.
enum MediaButton {
  play,
  pause,
  toggle,
  next,
  previous,

  /// Bring the app's window up (Linux media applets offer it).
  raise,
}

/// One operating system's "now playing" integration.
abstract interface class MediaBackend {
  /// Starts it; [onButton] receives presses. Throws if unavailable.
  Future<void> start(void Function(MediaButton) onButton);
  Future<void> nowPlaying({
    required String title,
    required String artist,
    required String album,
  });
  Future<void> setPlaying(bool playing);
  Future<void> stop();
}

/// The system's media controls, on every desktop: Windows' volume flyout
/// and lock screen (SMTC), macOS's Now Playing (Control Center, the media
/// keys), Linux's MPRIS (the desktop's media applet, media keys,
/// `playerctl`). Knows nothing about the player; `DesktopWiring` connects
/// it. If the system's side fails to start, Tilawa runs without it.
class MediaControlsService {
  MediaBackend? _backend;
  final _buttons = StreamController<MediaButton>.broadcast();

  Stream<MediaButton> get buttons => _buttons.stream;

  Future<void> init() async {
    final backend = Platform.isWindows
        ? SmtcBackend()
        : Platform.isMacOS
        ? MacNowPlaying()
        : Platform.isLinux
        ? MprisBackend()
        : null;
    if (backend == null) return;
    try {
      await backend.start(_buttons.add);
      _backend = backend;
    } catch (e) {
      // No media controls; everything else still works. Say why in debug
      // runs (`flutter run`), where it can be read.
      if (kDebugMode) debugPrint('[media] ${backend.runtimeType} failed: $e');
    }
  }

  /// "Al-Mulk 67:5" by "Fatih Seferagic", in "Tilawa".
  Future<void> nowPlaying({
    required String title,
    required String artist,
    required String album,
  }) => _guard(
    () => _backend?.nowPlaying(title: title, artist: artist, album: album),
  );

  Future<void> setPlaying(bool playing) =>
      _guard(() => _backend?.setPlaying(playing));

  Future<void> dispose() async {
    await _guard(() => _backend?.stop());
    await _buttons.close();
  }

  static Future<void> _guard(Future<void>? Function() call) async {
    try {
      await call();
    } catch (_) {}
  }
}
