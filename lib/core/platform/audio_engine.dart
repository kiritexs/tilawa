import 'dart:async';
import 'dart:io';

import 'package:media_kit/media_kit.dart';

/// What the player controller needs from an audio backend. An interface
/// because the controller is tested against a fake.
abstract interface class AudioEngine {
  Stream<Duration> get position;
  Stream<bool> get playing;
  Stream<bool> get buffering;
  Stream<bool> get completed;
  Stream<Duration> get duration;
  Stream<String> get errors;

  Duration get currentPosition;
  bool get isPlaying;

  /// [evenBitrate]: the file has one bitrate throughout, so [start] and
  /// every [seek] can go straight to their place in it.
  Future<void> open(String url, {Duration start, bool play, bool evenBitrate});
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration to);

  /// 0..100.
  Future<void> setVolume(double volume);
  Future<void> setRate(double rate);
  Future<void> dispose();
}

/// libmpv via media_kit: streams over HTTP with range requests. Most of the
/// recordings carry no index, and then it reads all of the file up to the
/// moment asked for (16 s for 55 minutes in, 2026-12-24), unless it may
/// calculate the place, which is wrong by seconds where the bitrate varies.
class MediaKitAudioEngine implements AudioEngine {
  MediaKitAudioEngine()
    : _p = Player(configuration: const PlayerConfiguration(title: 'Tilawa')) {
    // PulseAudio/PipeWire name the stream after mpv's client name, "mpv"
    // by default, which is what KDE's volume applet would list.
    final native = _p.platform;
    if (Platform.isLinux && native is NativePlayer) {
      unawaited(native.setProperty('audio-client-name', 'Tilawa'));
    }
  }

  /// Call once before constructing an engine.
  static void ensureInitialized() => MediaKit.ensureInitialized();

  final Player _p;

  @override
  Stream<Duration> get position => _p.stream.position;
  @override
  Stream<bool> get playing => _p.stream.playing;
  @override
  Stream<bool> get buffering => _p.stream.buffering;
  @override
  Stream<bool> get completed => _p.stream.completed;
  @override
  Stream<Duration> get duration => _p.stream.duration;
  @override
  Stream<String> get errors => _p.stream.error;
  @override
  Duration get currentPosition => _p.state.position;
  @override
  bool get isPlaying => _p.state.playing;

  @override
  Future<void> open(
    String url, {
    Duration start = Duration.zero,
    bool play = false,
    bool evenBitrate = false,
  }) async {
    final native = _p.platform;
    if (native is NativePlayer) {
      await native.command([
        'change-list',
        'demuxer-lavf-o',
        if (evenBitrate) ...[
          'add',
          'fflags=+fastseek',
        ] else ...[
          'remove',
          'fflags',
        ],
      ]);
    }
    await _p.open(Media(url, start: start), play: play);
  }

  @override
  Future<void> play() => _p.play();
  @override
  Future<void> pause() => _p.pause();
  @override
  Future<void> seek(Duration to) => _p.seek(to);
  @override
  Future<void> setVolume(double volume) => _p.setVolume(volume);
  @override
  Future<void> setRate(double rate) => _p.setRate(rate);
  @override
  Future<void> dispose() => _p.dispose();
}
