import 'package:flutter/services.dart';
import 'package:tilawa/core/platform/media_controls_service.dart';

/// macOS: Now Playing (Control Center, the menu-bar media widget, the
/// keyboard's media keys, AirPods). The native side is the `NowPlaying`
/// class in `macos/Runner/MainFlutterWindow.swift`, on this channel.
class MacNowPlaying implements MediaBackend {
  static const _channel = MethodChannel('tilawa/now_playing');

  @override
  Future<void> start(void Function(MediaButton) onButton) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'button') return;
      final button = switch (call.arguments) {
        'play' => MediaButton.play,
        'pause' => MediaButton.pause,
        'toggle' => MediaButton.toggle,
        'next' => MediaButton.next,
        'previous' => MediaButton.previous,
        _ => null,
      };
      if (button != null) onButton(button);
    });
    await _channel.invokeMethod<void>('start');
  }

  @override
  Future<void> nowPlaying({
    required String title,
    required String artist,
    required String album,
  }) => _channel.invokeMethod<void>('nowPlaying', {
    'title': title,
    'artist': artist,
    'album': album,
  });

  @override
  Future<void> setPlaying(bool playing) =>
      _channel.invokeMethod<void>('setPlaying', playing);

  @override
  Future<void> stop() async {
    _channel.setMethodCallHandler(null);
    await _channel.invokeMethod<void>('stop');
  }
}
