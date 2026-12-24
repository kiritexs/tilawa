import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:smtc_windows/smtc_windows.dart';
import 'package:tilawa/core/platform/media_controls_service.dart';

/// Windows: System Media Transport Controls (the volume flyout, the lock
/// screen, media keys). Native work is in Rust inside smtc_windows.
class SmtcBackend implements MediaBackend {
  SMTCWindows? _smtc;
  StreamSubscription<PressedButton>? _sub;

  @override
  Future<void> start(void Function(MediaButton) onButton) async {
    await SMTCWindows.initialize();
    final smtc = SMTCWindows(
      config: const SMTCConfig(
        playEnabled: true,
        pauseEnabled: true,
        nextEnabled: true,
        prevEnabled: true,
        stopEnabled: false,
        fastForwardEnabled: false,
        rewindEnabled: false,
      ),
      status: PlaybackStatus.paused,
    );
    _sub = smtc.buttonPressStream.listen((b) {
      final mapped = switch (b) {
        PressedButton.play => MediaButton.play,
        PressedButton.pause => MediaButton.pause,
        PressedButton.next => MediaButton.next,
        PressedButton.previous => MediaButton.previous,
        _ => null,
      };
      if (mapped != null) onButton(mapped);
    });
    _smtc = smtc;
  }

  /// One call after another: each goes to a Rust thread of its own, and two
  /// at once can land in either order. A quick pause and play could leave
  /// Windows showing "paused". One that never answers doesn't hold up the
  /// rest.
  Future<void> _work = Future.value();

  Future<void> _inOrder(Future<void>? Function(SMTCWindows) call) =>
      _work = _work.then((_) async {
        final smtc = _smtc;
        if (smtc == null) return;
        try {
          await call(smtc)?.timeout(const Duration(seconds: 5));
        } on Object catch (e) {
          if (kDebugMode) debugPrint('[media] $e');
        }
      });

  @override
  Future<void> nowPlaying({
    required String title,
    required String artist,
    required String album,
  }) => _inOrder(
    (smtc) => smtc.updateMetadata(
      MusicMetadata(
        title: title,
        artist: artist,
        album: album,
        albumArtist: artist,
      ),
    ),
  );

  @override
  Future<void> setPlaying(bool playing) => _inOrder(
    (smtc) => smtc.setPlaybackStatus(
      playing ? PlaybackStatus.playing : PlaybackStatus.paused,
    ),
  );

  @override
  Future<void> stop() async {
    await _sub?.cancel();
    await _smtc?.dispose();
  }
}
