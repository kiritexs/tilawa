import 'dart:async';

import 'package:flutter/scheduler.dart';

/// Calls [onFrame] on screen refreshes, at most [fps] times a second.
///
/// A [Ticker] runs at the screen's rate, and every tick redraws the whole
/// window: 120 times a second on a 120 Hz screen. On an integrated GPU
/// (Intel UHD 630) that put the floating lyrics alone at 44% of the GPU
/// (2026-10-30). Slow motion (the aurora's drift) looks the same at less.
///
/// Only for motion that may stutter: it waits on timers, and Windows slows
/// the timers of an app that isn't in front (2 frames a second measured).
/// The word sweep runs on a [Ticker] for that reason.
class PacedFrames {
  PacedFrames(this.onFrame);

  /// Gets the frame's time stamp, as a [Ticker] callback does.
  final void Function(Duration timeStamp) onFrame;

  int _fps = 60;
  bool _running = false;
  int? _frame;
  Timer? _wait;

  bool get isActive => _running;

  /// Starts, or changes the rate while running.
  void start({int fps = 60}) {
    _fps = fps;
    if (_running) return;
    _running = true;
    _request();
  }

  void stop() {
    _running = false;
    _wait?.cancel();
    _wait = null;
    final id = _frame;
    if (id != null) SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    _frame = null;
  }

  /// How long after a frame the next one is asked for: a frame period
  /// minus 6.7 ms. The next frame then lands on the refresh one period
  /// later on 60 and 120 Hz screens (and close to it at 144 Hz), with room
  /// for Dart's timers firing 1–3 ms late on Windows.
  Duration get _gap => Duration(microseconds: (1000000 / _fps).round() - 6700);

  void _onFrame(Duration timeStamp) {
    _frame = null;
    if (!_running) return;
    onFrame(timeStamp);
    _wait = Timer(_gap, _request);
  }

  void _request() {
    _wait = null;
    if (_running && _frame == null) {
      _frame = SchedulerBinding.instance.scheduleFrameCallback(_onFrame);
    }
  }
}
